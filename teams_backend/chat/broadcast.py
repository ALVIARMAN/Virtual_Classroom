from asgiref.sync import async_to_sync
from channels.layers import get_channel_layer
from django.core.cache import cache

from chat.models import ConversationMember
from chat.serializers import MessageSerializer
from notifications.utils import send_fcm_notification


def broadcast_new_message(message, request=None):
    channel_layer = get_channel_layer()
    if channel_layer is None:
        return

    context = {'request': request} if request else {}
    payload = {
        'event': 'new_message',
        'conversation_id': message.conversation_id,
        'message': MessageSerializer(message, context=context).data,
    }
    member_ids = ConversationMember.objects.filter(
        conversation_id=message.conversation_id,
    ).values_list('user_id', flat=True)

    for uid in member_ids:
        # 1. Send via WebSocket
        async_to_sync(channel_layer.group_send)(
            f'user_{uid}',
            {'type': 'stream.event', 'payload': payload},
        )

        # 2. Send via FCM if offline (and not the sender)
        if uid != message.sender_id:
            is_online = cache.get(f'presence:{uid}') == 'ONLINE'
            if not is_online:
                from django.contrib.auth import get_user_model
                User = get_user_model()
                user = User.objects.filter(id=uid).first()
                if user:
                    send_fcm_notification(
                        user,
                        title=f"New message from {message.sender.full_name}",
                        body=message.content[:100] if message.type == 'TEXT' else f"Sent an {message.type.lower()}",
                        data=payload
                    )


def broadcast_message_update(message, request=None):
    channel_layer = get_channel_layer()
    if channel_layer is None:
        return

    payload = {
        'event': 'message_updated',
        'conversation_id': message.conversation_id,
        'message': MessageSerializer(message, context={'request': request} if request else {}).data,
    }
    _send_to_members(message.conversation_id, payload, channel_layer)


def broadcast_message_delete(message):
    channel_layer = get_channel_layer()
    if channel_layer is None:
        return

    payload = {
        'event': 'message_deleted',
        'conversation_id': message.conversation_id,
        'message_id': message.id,
    }
    _send_to_members(message.conversation_id, payload, channel_layer)


def broadcast_reaction_change(message, request=None):
    channel_layer = get_channel_layer()
    if channel_layer is None:
        return

    payload = {
        'event': 'reaction_changed',
        'conversation_id': message.conversation_id,
        'message_id': message.id,
        'reactions': MessageSerializer(message, context={'request': request} if request else {}).data['reactions'],
    }
    _send_to_members(message.conversation_id, payload, channel_layer)


def _send_to_members(conversation_id, payload, channel_layer):
    member_ids = ConversationMember.objects.filter(
        conversation_id=conversation_id,
    ).values_list('user_id', flat=True)

    for uid in member_ids:
        async_to_sync(channel_layer.group_send)(
            f'user_{uid}',
            {'type': 'stream.event', 'payload': payload},
        )
