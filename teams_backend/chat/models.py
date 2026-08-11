from django.conf import settings
from django.db import models

from common.models import TimestampedModel


class Conversation(TimestampedModel):
    class Type(models.TextChoices):
        DIRECT = 'DIRECT', 'Direct'
        GROUP = 'GROUP', 'Group'
        CLASSROOM = 'CLASSROOM', 'Classroom'

    organization = models.ForeignKey(
        'organizations.Organization',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='conversations',
    )
    classroom = models.ForeignKey(
        'classrooms.Classroom',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='conversations',
    )
    type = models.CharField(max_length=20, choices=Type.choices)
    name = models.CharField(max_length=150, blank=True, default='')

    class Meta:
        indexes = [
            models.Index(fields=['organization']),
        ]


class ConversationMember(models.Model):
    conversation = models.ForeignKey(
        Conversation,
        on_delete=models.CASCADE,
        related_name='members',
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='conversation_memberships',
    )
    joined_at = models.DateTimeField(auto_now_add=True)
    last_read_message = models.ForeignKey(
        'chat.Message',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='+',
    )

    class Meta:
        unique_together = ('conversation', 'user')


def message_upload_path(instance, filename):
    return f'chat/conversation_{instance.conversation_id}/{filename}'


class Message(TimestampedModel):
    class MessageType(models.TextChoices):
        TEXT = 'TEXT', 'Text'
        IMAGE = 'IMAGE', 'Image'
        FILE = 'FILE', 'File'

    conversation = models.ForeignKey(
        Conversation,
        on_delete=models.CASCADE,
        related_name='messages',
    )
    sender = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='sent_messages',
    )
    content = models.TextField(blank=True, default='')
    type = models.CharField(
        max_length=20,
        choices=MessageType.choices,
        default=MessageType.TEXT,
    )
    file = models.FileField(upload_to=message_upload_path, null=True, blank=True)
    file_name = models.CharField(max_length=255, blank=True, default='')
    file_url = models.URLField(max_length=500, blank=True, default='')
    is_edited = models.BooleanField(default=False)
    is_deleted = models.BooleanField(default=False)

    @property
    def attachment_url(self):
        if self.file:
            return self.file.url
        return self.file_url or ''

    class Meta:
        indexes = [
            models.Index(fields=['conversation', '-created_at']),
        ]


class MessageReaction(models.Model):
    message = models.ForeignKey(
        Message,
        on_delete=models.CASCADE,
        related_name='reactions',
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='message_reactions',
    )
    emoji = models.CharField(max_length=20)  # Stores the emoji character
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('message', 'user', 'emoji')
