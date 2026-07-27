from django.conf import settings
from django.db import models

from common.models import TimestampedModel


class Event(TimestampedModel):
    class EventType(models.TextChoices):
        CLASS_MEETING = 'CLASS_MEETING', 'Class Meeting'
        ORG_EVENT = 'ORG_EVENT', 'Organization Event'
        CUSTOM = 'CUSTOM', 'Custom'

    title = models.CharField(max_length=255)
    description = models.TextField(blank=True, default='')
    start_at = models.DateTimeField()
    end_at = models.DateTimeField()
    event_type = models.CharField(max_length=20, choices=EventType.choices)
    classroom = models.ForeignKey(
        'classrooms.Classroom',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='events',
    )
    organization = models.ForeignKey(
        'organizations.Organization',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='events',
    )
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='created_events',
    )
    video_link = models.URLField(max_length=500, blank=True, default='')

    class Meta:
        indexes = [
            models.Index(fields=['start_at', 'end_at']),
        ]
