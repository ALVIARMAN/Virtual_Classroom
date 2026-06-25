from django.db.models import Q
from django.utils.dateparse import parse_datetime
from rest_framework import generics, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from assignments.models import Assignment
from calendar_app.models import Event
from calendar_app.serializers import EventSerializer
from common.scoping import scope_classrooms


class EventListCreateView(generics.ListCreateAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = EventSerializer

    def get_queryset(self):
        classrooms = scope_classrooms(self.request.user)
        return Event.objects.filter(
            Q(classroom__in=classrooms) | Q(created_by=self.request.user),
        ).distinct()

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)


class CalendarAggregateView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        start = request.query_params.get('start')
        end = request.query_params.get('end')
        start_dt = parse_datetime(start) if start else None
        end_dt = parse_datetime(end) if end else None

        classrooms = scope_classrooms(request.user)
        events_qs = Event.objects.filter(classroom__in=classrooms)
        if start_dt:
            events_qs = events_qs.filter(end_at__gte=start_dt)
        if end_dt:
            events_qs = events_qs.filter(start_at__lte=end_dt)

        assignments_qs = Assignment.objects.filter(
            classroom__in=classrooms,
            status=Assignment.Status.PUBLISHED,
        )
        if start_dt:
            assignments_qs = assignments_qs.filter(deadline__gte=start_dt)
        if end_dt:
            assignments_qs = assignments_qs.filter(deadline__lte=end_dt)

        items = []
        for event in events_qs:
            items.append({
                'type': 'event',
                'id': event.id,
                'title': event.title,
                'start_at': event.start_at,
                'end_at': event.end_at,
                'video_link': event.video_link,
                'event_type': event.event_type,
            })
        for assignment in assignments_qs:
            items.append({
                'type': 'assignment_deadline',
                'id': assignment.id,
                'title': assignment.title,
                'start_at': assignment.deadline,
                'end_at': assignment.deadline,
                'classroom_id': assignment.classroom_id,
            })
        items.sort(key=lambda x: x['start_at'])
        return Response({'items': items})
