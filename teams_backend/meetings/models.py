from django.db import models
from django.conf import settings
from common.models import TimestampedModel

class Meeting(TimestampedModel):
    class Type(models.TextChoices):
        DIRECT = 'DIRECT', 'Direct'
        GROUP = 'GROUP', 'Group'
        CLASSROOM = 'CLASSROOM', 'Classroom'

    class Status(models.TextChoices):
        PLANNED = 'PLANNED', 'Planned'
        ACTIVE = 'ACTIVE', 'Active'
        ENDED = 'ENDED', 'Ended'

    room_name = models.CharField(max_length=255, unique=True)
    type = models.CharField(max_length=20, choices=Type.choices)
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.PLANNED)
    
    classroom = models.ForeignKey(
        'classrooms.Classroom', 
        on_delete=models.CASCADE, 
        null=True, 
        blank=True, 
        related_name='meetings'
    )
    organization = models.ForeignKey(
        'organizations.Organization', 
        on_delete=models.CASCADE, 
        null=True, 
        blank=True, 
        related_name='meetings'
    )
    
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, 
        on_delete=models.CASCADE, 
        related_name='created_meetings'
    )
    
    start_time = models.DateTimeField(null=True, blank=True)
    end_time = models.DateTimeField(null=True, blank=True)

    def __str__(self):
        return f"{self.room_name} ({self.type})"

class MeetingParticipant(models.Model):
    meeting = models.ForeignKey(Meeting, on_delete=models.CASCADE, related_name='participants')
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE)
    joined_at = models.DateTimeField(auto_now_add=True)
    left_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        unique_together = ('meeting', 'user')
