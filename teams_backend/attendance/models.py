from django.db import models
from django.conf import settings
from common.models import TimestampedModel

class AttendanceRecord(TimestampedModel):
    meeting = models.ForeignKey(
        'meetings.Meeting', 
        on_delete=models.CASCADE, 
        related_name='attendance_records'
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL, 
        on_delete=models.CASCADE, 
        related_name='attendance_records'
    )
    joined_at = models.DateTimeField()
    left_at = models.DateTimeField(null=True, blank=True)
    duration_seconds = models.IntegerField(default=0)
    
    # Metadata
    device_info = models.CharField(max_length=255, blank=True, default='')
    connection_quality = models.CharField(max_length=50, blank=True, default='')

    def __str__(self):
        return f"{self.user} - {self.meeting.room_name}"
