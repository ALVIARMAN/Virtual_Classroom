from django.conf import settings
from django.db import models

from common.models import TimestampedModel


class Notification(TimestampedModel):
    class NotificationType(models.TextChoices):
        NEW_ASSIGNMENT = 'NEW_ASSIGNMENT', 'New Assignment'
        SUBMISSION_RECEIVED = 'SUBMISSION_RECEIVED', 'Submission Received'
        GRADE_PUBLISHED = 'GRADE_PUBLISHED', 'Grade Published'
        NEW_ANNOUNCEMENT = 'NEW_ANNOUNCEMENT', 'New Announcement'
        NEW_COMMENT = 'NEW_COMMENT', 'New Comment'
        NEW_MESSAGE = 'NEW_MESSAGE', 'New Message'
        ENROLLMENT_REQUEST = 'ENROLLMENT_REQUEST', 'Enrollment Request'
        INVITATION = 'INVITATION', 'Invitation'

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='notifications',
    )
    title = models.CharField(max_length=255)
    body = models.TextField()
    type = models.CharField(max_length=30, choices=NotificationType.choices)
    relative_link = models.CharField(max_length=500, blank=True, default='')
    is_read = models.BooleanField(default=False)

    class Meta:
        indexes = [
            models.Index(fields=['user', '-created_at']),
            models.Index(fields=['user', 'is_read']),
        ]


class FCMDevice(models.Model):
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='fcm_devices',
    )
    registration_id = models.CharField(max_length=500, unique=True)
    device_id = models.CharField(max_length=255, blank=True, null=True)
    device_type = models.CharField(
        max_length=20,
        choices=[('android', 'Android'), ('ios', 'iOS'), ('web', 'Web')],
        default='android'
    )
    active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        indexes = [
            models.Index(fields=['user', 'active']),
            models.Index(fields=['registration_id']),
        ]
