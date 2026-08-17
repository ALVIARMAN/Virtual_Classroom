from rest_framework import serializers

from accounts.serializers import UserSerializer
from chat.models import Conversation, Message


class MessageSerializer(serializers.ModelSerializer):
    sender_name = serializers.CharField(source='sender.full_name', read_only=True)
    sender_avatar_url = serializers.SerializerMethodField()
    file_url = serializers.SerializerMethodField()
    reactions = serializers.SerializerMethodField()

    class Meta:
        model = Message
        fields = (
            'id',
            'conversation',
            'sender',
            'sender_name',
            'sender_avatar_url',
            'content',
            'type',
            'file_name',
            'file_url',
            'is_edited',
            'is_deleted',
            'reactions',
            'created_at',
        )
        read_only_fields = (
            'id', 'conversation', 'sender', 'created_at', 
            'file_name', 'file_url', 'is_edited', 'is_deleted', 'reactions',
            'sender_avatar_url'
        )

    def get_sender_avatar_url(self, obj):
        if obj.sender.avatar:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(obj.sender.avatar.url)
            return obj.sender.avatar.url
        return obj.sender.avatar_url

    def get_file_url(self, obj):
        if obj.is_deleted:
            return ''
        url = obj.attachment_url
        if not url:
            return ''
        request = self.context.get('request')
        if request and url.startswith('/'):
            return request.build_absolute_uri(url)
        return url

    def get_reactions(self, obj):
        # Aggregate reactions
        from django.db.models import Count
        reactions = obj.reactions.values('emoji').annotate(count=Count('user'))
        
        # Check if current user has reacted
        request = self.context.get('request')
        user_reactions = []
        if request and request.user.is_authenticated:
            user_reactions = list(obj.reactions.filter(user=request.user).values_list('emoji', flat=True))
            
        return {
            'summary': {r['emoji']: r['count'] for r in reactions},
            'user_reactions': user_reactions
        }

    def to_representation(self, instance):
        data = super().to_representation(instance)
        if instance.is_deleted:
            data['content'] = 'This message was deleted.'
            data['file_name'] = ''
            data['file_url'] = ''
        return data


class MessageCreateSerializer(serializers.Serializer):
    content = serializers.CharField(required=False, allow_blank=True, default='')
    type = serializers.ChoiceField(
        choices=Message.MessageType.choices,
        required=False,
        default=Message.MessageType.TEXT,
    )

    def validate(self, attrs):
        content = attrs.get('content', '').strip()
        attrs['content'] = content
        return attrs


class ConversationSerializer(serializers.ModelSerializer):
    last_message = serializers.SerializerMethodField()
    unread_count = serializers.SerializerMethodField()
    participants = serializers.SerializerMethodField()
    display_name = serializers.SerializerMethodField()
    avatar_url = serializers.SerializerMethodField()

    class Meta:
        model = Conversation
        fields = (
            'id',
            'type',
            'name',
            'classroom',
            'organization',
            'participants',
            'display_name',
            'avatar_url',
            'last_message',
            'unread_count',
            'created_at',
        )

    def get_last_message(self, obj):
        msg = obj.messages.order_by('-created_at').first()
        if msg:
            return MessageSerializer(msg, context=self.context).data
        return None

    def get_unread_count(self, obj):
        user = self.context['request'].user
        membership = obj.members.filter(user=user).first()
        if not membership or not membership.last_read_message_id:
            return obj.messages.count()
        return obj.messages.filter(id__gt=membership.last_read_message_id).count()

    def get_participants(self, obj):
        users = [member.user for member in obj.members.all()]
        return UserSerializer(users, many=True).data

    def get_display_name(self, obj):
        user = self.context['request'].user
        if obj.type == Conversation.Type.DIRECT:
            other = obj.members.exclude(user=user).select_related('user').first()
            if other:
                return other.user.full_name or other.user.email
        if obj.name:
            return obj.name
        return 'Group chat'

    def get_avatar_url(self, obj):
        user = self.context['request'].user
        if obj.type == Conversation.Type.DIRECT:
            other = obj.members.exclude(user=user).select_related('user').first()
            if other and other.user:
                if other.user.avatar:
                    request = self.context.get('request')
                    if request:
                        return request.build_absolute_uri(other.user.avatar.url)
                    return other.user.avatar.url
                return other.user.avatar_url or ''
        return ''


class ConversationCreateSerializer(serializers.Serializer):
    type = serializers.ChoiceField(choices=Conversation.Type.choices)
    name = serializers.CharField(required=False, allow_blank=True, default='')
    participant_ids = serializers.ListField(
        child=serializers.IntegerField(),
        required=False,
        default=list,
    )
