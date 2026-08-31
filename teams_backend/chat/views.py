import os

from django.shortcuts import get_object_or_404
from django.contrib.auth import get_user_model
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db import transaction
from django.db.models import Max
from rest_framework import generics, status
from rest_framework.exceptions import PermissionDenied, ValidationError
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from chat.broadcast import (
    broadcast_new_message,
    broadcast_message_update,
    broadcast_message_delete,
    broadcast_reaction_change,
)
from chat.models import Conversation, ConversationMember, Message, MessageReaction
from chat.serializers import (
    ConversationCreateSerializer,
    ConversationSerializer,
    MessageCreateSerializer,
    MessageSerializer,
)
from resources.models import validate_upload_extension

User = get_user_model()

_IMAGE_EXTENSIONS = {'.png', '.jpg', '.jpeg', '.gif', '.webp'}


def _user_conversations(user):
    conv_ids = ConversationMember.objects.filter(user=user).values_list(
        'conversation_id', flat=True,
    )
    return Conversation.objects.filter(id__in=conv_ids).prefetch_related(
        'members__user',
    )


def _find_direct_conversation(user_a, user_b):
    conv_ids_a = set(
        ConversationMember.objects.filter(user=user_a).values_list(
            'conversation_id', flat=True,
        )
    )
    conv_ids_b = set(
        ConversationMember.objects.filter(user=user_b).values_list(
            'conversation_id', flat=True,
        )
    )
    shared = conv_ids_a & conv_ids_b
    if not shared:
        return None
    return Conversation.objects.filter(
        id__in=shared,
        type=Conversation.Type.DIRECT,
    ).first()


def _message_type_for_file(filename):
    ext = os.path.splitext(filename)[1].lower()
    if ext in _IMAGE_EXTENSIONS:
        return Message.MessageType.IMAGE
    return Message.MessageType.FILE


class ConversationListCreateView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        qs = _user_conversations(request.user).annotate(
            last_msg_at=Max('messages__created_at'),
        ).order_by('-last_msg_at', '-created_at')
        serializer = ConversationSerializer(
            qs, many=True, context={'request': request},
        )
        return Response(serializer.data)

    @transaction.atomic
    def post(self, request):
        serializer = ConversationCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        conv_type = data['type']
        participant_ids = set(data.get('participant_ids', []))

        if conv_type == Conversation.Type.DIRECT:
            if len(participant_ids) != 1:
                return Response(
                    {'detail': 'Direct chat requires exactly one other participant.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )
            other = User.objects.filter(pk=participant_ids.pop()).first()
            if other is None:
                return Response(
                    {'detail': 'User not found.'},
                    status=status.HTTP_404_NOT_FOUND,
                )
            existing = _find_direct_conversation(request.user, other)
            if existing:
                return Response(
                    ConversationSerializer(
                        existing, context={'request': request},
                    ).data,
                )
            conversation = Conversation.objects.create(type=conv_type)
            ConversationMember.objects.create(conversation=conversation, user=request.user)
            ConversationMember.objects.create(conversation=conversation, user=other)
        else:
            conversation = Conversation.objects.create(
                type=conv_type,
                name=data.get('name', ''),
                organization=request.user.organization,
            )
            ConversationMember.objects.create(conversation=conversation, user=request.user)
            for uid in participant_ids:
                user = User.objects.filter(pk=uid).first()
                if user:
                    ConversationMember.objects.get_or_create(
                        conversation=conversation,
                        user=user,
                    )

        return Response(
            ConversationSerializer(conversation, context={'request': request}).data,
            status=status.HTTP_201_CREATED,
        )


class ConversationDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def patch(self, request, pk):
        conversation = get_object_or_404(Conversation, pk=pk)
        
        # Check if user is a member
        if not ConversationMember.objects.filter(conversation=conversation, user=request.user).exists():
            raise PermissionDenied("You are not a member of this conversation.")
            
        if conversation.type != Conversation.Type.GROUP:
            return Response(
                {'detail': 'Only group chats can be renamed.'},
                status=status.HTTP_400_BAD_REQUEST
            )

        name = request.data.get('name', '').strip()
        if not name:
            return Response({'detail': 'Name is required.'}, status=status.HTTP_400_BAD_REQUEST)

        conversation.name = name
        conversation.save()

        return Response(ConversationSerializer(conversation, context={'request': request}).data)

    def delete(self, request, pk):
        conversation = get_object_or_404(Conversation, pk=pk)
        
        # Check if user is a member
        # In a real app, maybe only the creator/admin can delete, but for now any member can delete the group
        if not ConversationMember.objects.filter(conversation=conversation, user=request.user).exists():
            raise PermissionDenied("You are not a member of this conversation.")

        conversation.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class ConversationMemberView(APIView):
    permission_classes = [IsAuthenticated]

    @transaction.atomic
    def post(self, request, pk):
        conversation = get_object_or_404(Conversation, pk=pk)
        
        if not ConversationMember.objects.filter(conversation=conversation, user=request.user).exists():
            raise PermissionDenied("You are not a member of this conversation.")

        participant_ids = request.data.get('participant_ids', [])
        if not isinstance(participant_ids, list):
            return Response({'detail': 'participant_ids must be a list.'}, status=status.HTTP_400_BAD_REQUEST)

        for uid in participant_ids:
            user = User.objects.filter(pk=uid).first()
            if user:
                ConversationMember.objects.get_or_create(
                    conversation=conversation,
                    user=user,
                )
        
        return Response(
            ConversationSerializer(conversation, context={'request': request}).data,
            status=status.HTTP_200_OK
        )

    def delete(self, request, pk, user_pk=None):
        conversation = get_object_or_404(Conversation, pk=pk)
        
        # Check if user is a member
        if not ConversationMember.objects.filter(conversation=conversation, user=request.user).exists():
            raise PermissionDenied("You are not a member of this conversation.")

        # If user_pk is provided, remove that specific user. 
        # Otherwise, the user is leaving (remove request.user).
        target_user_id = user_pk if user_pk else request.user.id
        
        member = ConversationMember.objects.filter(conversation=conversation, user_id=target_user_id).first()
        if member:
            member.delete()
            
            # If no members left in group, maybe delete group? 
            # Or just leave it. For now, just delete membership.
            if conversation.type == Conversation.Type.GROUP and not conversation.members.exists():
                conversation.delete()

        return Response(status=status.HTTP_204_NO_CONTENT)


class ConversationMessageListCreateView(generics.ListCreateAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = MessageSerializer

    def get_queryset(self):
        conv = self._get_conversation()
        return Message.objects.filter(conversation=conv).select_related('sender')

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return MessageCreateSerializer
        return MessageSerializer

    def create(self, request, *args, **kwargs):
        conv = self._get_conversation()
        serializer = MessageCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        uploaded = request.FILES.get('file')

        if uploaded:
            try:
                validate_upload_extension(uploaded.name)
            except DjangoValidationError as exc:
                raise ValidationError({'file': exc.messages}) from exc
            msg_type = _message_type_for_file(uploaded.name)
            message = Message.objects.create(
                conversation=conv,
                sender=request.user,
                content=data.get('content') or uploaded.name,
                type=msg_type,
                file=uploaded,
                file_name=uploaded.name,
            )
        else:
            content = data.get('content', '').strip()
            if not content:
                raise ValidationError({'content': 'Message cannot be empty.'})
            message = Message.objects.create(
                conversation=conv,
                sender=request.user,
                content=content,
                type=data.get('type', Message.MessageType.TEXT),
            )

        message = Message.objects.select_related('sender').get(pk=message.pk)
        broadcast_new_message(message, request=request)
        return Response(
            MessageSerializer(message, context={'request': request}).data,
            status=status.HTTP_201_CREATED,
        )

    def _get_conversation(self):
        conv_id = self.kwargs['pk']
        if not ConversationMember.objects.filter(
            conversation_id=conv_id,
            user=self.request.user,
        ).exists():
            from rest_framework.exceptions import NotFound
            raise NotFound()
        return Conversation.objects.get(pk=conv_id)


class MessageUpdateDeleteView(APIView):
    permission_classes = [IsAuthenticated]

    def patch(self, request, pk):
        message = get_object_or_404(Message, pk=pk)
        if message.sender != request.user:
            raise PermissionDenied("You can only edit your own messages.")
        if message.is_deleted:
            return Response({'detail': 'Cannot edit a deleted message.'}, status=status.HTTP_400_BAD_REQUEST)

        content = request.data.get('content', '').strip()
        if not content:
            return Response({'detail': 'Content is required.'}, status=status.HTTP_400_BAD_REQUEST)

        message.content = content
        message.is_edited = True
        message.save()

        broadcast_message_update(message, request=request)
        return Response(MessageSerializer(message, context={'request': request}).data)

    def delete(self, request, pk):
        message = get_object_or_404(Message, pk=pk)
        if message.sender != request.user:
            raise PermissionDenied("You can only delete your own messages.")

        message.is_deleted = True
        message.save()

        broadcast_message_delete(message)
        return Response(status=status.HTTP_204_NO_CONTENT)


class MessageReactionToggleView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        message = get_object_or_404(Message, pk=pk)
        emoji = request.data.get('emoji', '').strip()
        if not emoji:
            return Response({'detail': 'Emoji is required.'}, status=status.HTTP_400_BAD_REQUEST)

        # Check if user can access the conversation
        if not ConversationMember.objects.filter(conversation=message.conversation, user=request.user).exists():
            raise PermissionDenied()

        reaction = MessageReaction.objects.filter(message=message, user=request.user, emoji=emoji).first()
        if reaction:
            reaction.delete()
        else:
            MessageReaction.objects.create(message=message, user=request.user, emoji=emoji)

        broadcast_reaction_change(message, request=request)
        return Response(MessageSerializer(message, context={'request': request}).data)
