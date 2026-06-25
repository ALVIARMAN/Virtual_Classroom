from asgiref.sync import async_to_sync
from channels.layers import get_channel_layer

from chat.models import ConversationMember
from chat.serializers import MessageSerializer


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
        async_to_sync(channel_layer.group_send)(
            f'user_{uid}',
            {'type': 'stream.event', 'payload': payload},
        )
