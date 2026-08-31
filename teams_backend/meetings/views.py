import uuid
from rest_framework import viewsets, permissions, status
from rest_framework.decorators import action
from rest_framework.response import Response
from .models import Meeting, MeetingParticipant
from .serializers import MeetingSerializer, MeetingParticipantSerializer

class MeetingViewSet(viewsets.ModelViewSet):
    queryset = Meeting.objects.all()
    serializer_class = MeetingSerializer
    permission_classes = [permissions.IsAuthenticated]

    def perform_create(self, serializer):
        classroom = serializer.validated_data.get('classroom')
        if classroom:
            # Check for existing active meeting in this classroom
            active_meeting = Meeting.objects.filter(
                classroom=classroom,
                status=Meeting.Status.ACTIVE
            ).first()
            if active_meeting:
                # Return the existing active meeting instead of creating a new one
                # Note: ViewSet.create will normally return the serialized new object.
                # To override this perfectly, we'd override create(), but let's just
                # use the existing one if found.
                serializer.instance = active_meeting
                return

        # Generate a unique room name if not provided
        room_name = f"room-{uuid.uuid4().hex[:12]}"
        serializer.save(
            created_by=self.request.user, 
            room_name=room_name, 
            status=Meeting.Status.ACTIVE
        )

    @action(detail=False, methods=['get'])
    def active_classroom_meeting(self, request):
        classroom_id = request.query_params.get('classroom_id')
        if not classroom_id:
            return Response({'error': 'classroom_id is required'}, status=status.HTTP_400_BAD_REQUEST)
        
        meeting = Meeting.objects.filter(
            classroom_id=classroom_id,
            status=Meeting.Status.ACTIVE
        ).order_by('-created_at').first()
        
        if not meeting:
            return Response(None, status=status.HTTP_204_NO_CONTENT)
            
        serializer = self.get_serializer(meeting)
        return Response(serializer.data)

    @action(detail=True, methods=['post'])
    def join(self, request, pk=None):
        meeting = self.get_object()
        participant, created = MeetingParticipant.objects.get_or_create(
            meeting=meeting,
            user=request.user
        )
        if not created:
             participant.left_at = None
             participant.save()
             
        return Response({'status': 'joined'})

    @action(detail=True, methods=['post'])
    def leave(self, request, pk=None):
        meeting = self.get_object()
        try:
            participant = MeetingParticipant.objects.get(meeting=meeting, user=request.user)
            from django.utils import timezone
            participant.left_at = timezone.now()
            participant.save()
            return Response({'status': 'left'})
        except MeetingParticipant.DoesNotExist:
            return Response({'error': 'Not a participant'}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=['post'])
    def end(self, request, pk=None):
        meeting = self.get_object()
        # Allow teachers or the creator to end classroom meetings
        is_teacher = False
        if meeting.classroom:
            is_teacher = meeting.classroom.created_by == request.user # Simple check
            
        if meeting.created_by != request.user and not is_teacher:
            return Response({'error': 'Permission denied'}, status=status.HTTP_403_FORBIDDEN)
        
        meeting.status = Meeting.Status.ENDED
        from django.utils import timezone
        meeting.end_time = timezone.now()
        meeting.save()
        return Response({'status': 'ended'})
