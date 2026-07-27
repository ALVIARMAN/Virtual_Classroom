import json
import logging
from django.http import HttpResponse
from django.views.decorators.csrf import csrf_exempt
from django.utils import timezone
from .models import Meeting, MeetingParticipant
from attendance.models import AttendanceRecord
from accounts.models import User

logger = logging.getLogger(__name__)

@csrf_exempt
def livekit_webhook(request):
    """
    Handles LiveKit webhooks for participant events.
    """
    if request.method != 'POST':
        return HttpResponse(status=405)

    try:
        # In production, verify the webhook signature
        data = json.loads(request.body)
        event = data.get('event')
        room = data.get('room')
        participant = data.get('participant')
        
        if not event or not room or not participant:
            return HttpResponse(status=400)

        room_name = room.get('name')
        identity = participant.get('identity')
        
        try:
            meeting = Meeting.objects.get(room_name=room_name)
            user = User.objects.get(id=identity)
        except (Meeting.DoesNotExist, User.DoesNotExist):
            return HttpResponse(status=200) # Ignore unknown room/user

        if event == 'participant_joined':
            # Update Meeting status if it was PLANNED
            if meeting.status == Meeting.Status.PLANNED:
                meeting.status = Meeting.Status.ACTIVE
                meeting.start_time = timezone.now()
                meeting.save()
            
            # Record in MeetingParticipant for real-time tracking
            MeetingParticipant.objects.update_or_create(
                meeting=meeting, user=user,
                defaults={'joined_at': timezone.now(), 'left_at': None}
            )
            
            # Start an AttendanceRecord
            AttendanceRecord.objects.create(
                meeting=meeting, user=user,
                joined_at=timezone.now()
            )

        elif event == 'participant_left':
            # Update MeetingParticipant
            MeetingParticipant.objects.filter(meeting=meeting, user=user).update(
                left_at=timezone.now()
            )
            
            # Close latest AttendanceRecord
            last_record = AttendanceRecord.objects.filter(
                meeting=meeting, user=user, left_at__isnull=True
            ).last()
            
            if last_record:
                last_record.left_at = timezone.now()
                delta = last_record.left_at - last_record.joined_at
                last_record.duration_seconds = int(delta.total_seconds())
                last_record.save()
        
        elif event == 'room_finished':
            meeting.status = Meeting.Status.ENDED
            meeting.end_time = timezone.now()
            meeting.save()

        return HttpResponse(status=200)
    except Exception as e:
        logger.error(f"Webhook error: {e}")
        return HttpResponse(status=500)
