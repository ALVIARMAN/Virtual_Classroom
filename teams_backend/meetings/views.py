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
        # Generate a unique room name if not provided
        room_name = f"room-{uuid.uuid4().hex[:12]}"
        serializer.save(created_by=self.request.user, room_name=room_name, status=Meeting.Status.ACTIVE)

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
            participant.left_at = Response.data.get('timestamp', None) # Or just auto
            from django.utils import timezone
            participant.left_at = timezone.now()
            participant.save()
            return Response({'status': 'left'})
        except MeetingParticipant.DoesNotExist:
            return Response({'error': 'Not a participant'}, status=status.HTTP_400_BAD_REQUEST)
