import json

from asgiref.sync import sync_to_async
from channels.db import database_sync_to_async
from channels.generic.websocket import AsyncWebsocketConsumer
from django.core.cache import cache

from chat.broadcast import broadcast_new_message
from chat.models import ConversationMember, Message
from notifications.utils import send_fcm_notification


class StreamConsumer(AsyncWebsocketConsumer):
    async def connect(self):
        user = self.scope.get('user')
        if user is None or not user.is_authenticated:
            await self.close()
            return
        self.user = user
        self.user_group = f'user_{user.id}'
        await self.channel_layer.group_add(self.user_group, self.channel_name)
        await self.accept()
        await self._set_presence('ONLINE')
        await self.send(text_data=json.dumps({
            'event': 'presence_change',
            'user_id': user.id,
            'status': 'ONLINE',
        }))

    async def disconnect(self, close_code):
        if hasattr(self, 'user_group'):
            await self.channel_layer.group_discard(self.user_group, self.channel_name)
        if hasattr(self, 'user'):
            await self._set_presence('OFFLINE')
            await self.channel_layer.group_send(
                self.user_group,
                {
                    'type': 'presence.event',
                    'user_id': self.user.id,
                    'status': 'OFFLINE',
                },
            )

    async def receive(self, text_data=None, bytes_data=None):
        if not text_data:
            return
        try:
            data = json.loads(text_data)
        except json.JSONDecodeError:
            return

        action = data.get('action')
        if action == 'heartbeat':
            await self._set_presence('ONLINE')
            await self.send(text_data=json.dumps({'event': 'heartbeat_ack'}))
        elif action == 'send_message':
            await self._handle_send_message(data)
        elif action == 'typing_indicator':
            await self._handle_typing(data)
        elif action == 'mark_read':
            await self._handle_mark_read(data)
        elif action == 'call_invite':
            await self._handle_call_invite(data)
        elif action == 'call_response':
            await self._handle_call_response(data)

    async def _handle_send_message(self, data):
        conversation_id = data.get('conversation_id')
        content = (data.get('content') or '').strip()
        if not content:
            return

        message = await self._create_message(conversation_id, content)
        if message is None:
            return

        await self._broadcast_message(message)

    async def _handle_typing(self, data):
        conversation_id = data.get('conversation_id')
        is_typing = data.get('is_typing', False)
        payload = {
            'event': 'user_typing',
            'conversation_id': conversation_id,
            'user_id': self.user.id,
            'is_typing': is_typing,
        }
        member_ids = await self._conversation_member_ids(conversation_id)
        for uid in member_ids:
            if uid != self.user.id:
                await self.channel_layer.group_send(
                    f'user_{uid}',
                    {'type': 'stream.event', 'payload': payload},
                )

    async def _handle_mark_read(self, data):
        conversation_id = data.get('conversation_id')
        message_id = data.get('message_id')
        await self._update_last_read(conversation_id, message_id)

    async def _handle_call_invite(self, data):
        conversation_id = data.get('conversation_id')
        meeting_id = data.get('meeting_id')
        video = data.get('video', True)
        payload = {
            'event': 'call_invite',
            'conversation_id': conversation_id,
            'meeting_id': meeting_id,
            'video': video,
            'caller_id': self.user.id,
            'caller_name': f"{self.user.first_name} {self.user.last_name}",
        }
        member_ids = await self._conversation_member_ids(conversation_id)
        for uid in member_ids:
            if uid != self.user.id:
                # 1. Send via WebSocket
                await self.channel_layer.group_send(
                    f'user_{uid}',
                    {'type': 'stream.event', 'payload': payload},
                )
                
                # 2. Send via FCM (High Priority)
                await self._send_call_fcm(uid, payload)

    @database_sync_to_async
    def _send_call_fcm(self, user_id, payload):
        from django.contrib.auth import get_user_model
        from notifications.utils import send_fcm_notification
        User = get_user_model()
        user = User.objects.filter(id=user_id).first()
        if user:
            send_fcm_notification(
                user,
                title="Incoming Call",
                body=f"{payload['caller_name']} is calling you...",
                data=payload,
                high_priority=True
            )

    async def _handle_call_response(self, data):
        conversation_id = data.get('conversation_id')
        meeting_id = data.get('meeting_id')
        accepted = data.get('accepted', False)
        payload = {
            'event': 'call_response',
            'conversation_id': conversation_id,
            'meeting_id': meeting_id,
            'user_id': self.user.id,
            'accepted': accepted,
        }
        member_ids = await self._conversation_member_ids(conversation_id)
        for uid in member_ids:
            if uid != self.user.id:
                await self.channel_layer.group_send(
                    f'user_{uid}',
                    {'type': 'stream.event', 'payload': payload},
                )

    async def stream_event(self, event):
        await self.send(text_data=json.dumps(event['payload']))

    async def presence_event(self, event):
        await self.send(text_data=json.dumps({
            'event': 'presence_change',
            'user_id': event['user_id'],
            'status': event['status'],
        }))

    async def notification_event(self, event):
        await self.send(text_data=json.dumps({
            'event': 'notification',
            'notification': event['notification'],
        }))

    @database_sync_to_async
    def _create_message(self, conversation_id, content):
        if not ConversationMember.objects.filter(
            conversation_id=conversation_id,
            user=self.user,
        ).exists():
            return None
        msg = Message.objects.create(
            conversation_id=conversation_id,
            sender=self.user,
            content=content,
            type=Message.MessageType.TEXT,
        )
        return msg

    @database_sync_to_async
    def _broadcast_message(self, message):
        broadcast_new_message(message)

    @database_sync_to_async
    def _conversation_member_ids(self, conversation_id):
        return list(
            ConversationMember.objects.filter(
                conversation_id=conversation_id,
            ).values_list('user_id', flat=True)
        )

    @database_sync_to_async
    def _update_last_read(self, conversation_id, message_id):
        ConversationMember.objects.filter(
            conversation_id=conversation_id,
            user=self.user,
        ).update(last_read_message_id=message_id)

    @sync_to_async
    def _set_presence(self, status):
        cache.set(f'presence:{self.user.id}', status, timeout=60)
