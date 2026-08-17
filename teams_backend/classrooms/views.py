from django.contrib.auth import get_user_model
from django.db import transaction
from rest_framework import generics, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from classrooms.models import Classroom
from classrooms.serializers import (
    ClassroomCreateSerializer,
    ClassroomSerializer,
    ClassroomUpdateSerializer,
    EnrollmentActionSerializer,
    JoinClassroomSerializer,
)
from common.scoping import get_classroom_or_404, is_classroom_teacher, scope_classrooms
from enrollments.models import Enrollment
from enrollments.serializers import EnrollmentSerializer
from notifications.services import notify_enrollment_request

User = get_user_model()


class ClassroomListCreateView(generics.ListCreateAPIView):
    permission_classes = [IsAuthenticated]

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return ClassroomCreateSerializer
        return ClassroomSerializer

    def get_queryset(self):
        return scope_classrooms(self.request.user).select_related('created_by')

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        classroom = serializer.save()
        output = ClassroomSerializer(classroom, context={'request': request})
        return Response(output.data, status=status.HTTP_201_CREATED)


class ClassroomAvailableListView(generics.ListAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = ClassroomSerializer

    def get_queryset(self):
        user = self.request.user
        if not user.organization_id:
            return Classroom.objects.none()

        # All active classrooms in the same organization
        return Classroom.objects.filter(
            organization_id=user.organization_id,
            status=Classroom.Status.ACTIVE
        ).select_related('created_by').order_by('name')


class ClassroomDetailView(generics.RetrieveUpdateDestroyAPIView):
    permission_classes = [IsAuthenticated]

    def get_serializer_class(self):
        if self.request.method in ('PUT', 'PATCH'):
            return ClassroomUpdateSerializer
        return ClassroomSerializer

    def get_object(self):
        return get_classroom_or_404(self.request.user, self.kwargs['pk'])

    def perform_update(self, serializer):
        classroom = self.get_object()
        if not is_classroom_teacher(self.request.user, classroom):
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Only teachers can modify the classroom.")
        serializer.save()

    def perform_destroy(self, instance):
        if instance.created_by_id != self.request.user.id:
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Only the classroom creator can delete it.")
        instance.delete()


class JoinClassroomView(APIView):
    permission_classes = [IsAuthenticated]

    @transaction.atomic
    def post(self, request):
        serializer = JoinClassroomSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        code = serializer.validated_data['code'].upper().strip()
        classroom = Classroom.objects.filter(code=code, status=Classroom.Status.ACTIVE).first()
        if classroom is None:
            return Response({'detail': 'Invalid class code.'}, status=status.HTTP_404_NOT_FOUND)

        enrollment, created = Enrollment.objects.get_or_create(
            classroom=classroom,
            user=request.user,
            defaults={
                'role': Enrollment.Role.STUDENT,
                'status': (
                    Enrollment.Status.APPROVED
                    if not classroom.requires_approval
                    else Enrollment.Status.PENDING
                ),
            },
        )
        if not created:
            return Response(
                {'detail': 'Already enrolled or pending.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if enrollment.status == Enrollment.Status.PENDING:
            notify_enrollment_request(classroom, request.user)

        return Response(EnrollmentSerializer(enrollment).data, status=status.HTTP_201_CREATED)


class ClassroomEnrollmentListView(generics.ListAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = EnrollmentSerializer

    def get_queryset(self):
        classroom = get_classroom_or_404(self.request.user, self.kwargs['pk'])
        return (
            Enrollment.objects.filter(classroom=classroom)
            .select_related('user')
            .order_by('role', 'user__first_name', 'user__last_name')
        )


class EnrollmentApproveView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk, enrollment_id):
        classroom = get_classroom_or_404(request.user, pk)
        if not is_classroom_teacher(request.user, classroom):
            from rest_framework.exceptions import NotFound
            raise NotFound()

        enrollment = Enrollment.objects.filter(
            classroom=classroom,
            pk=enrollment_id,
        ).first()
        if enrollment is None:
            from rest_framework.exceptions import NotFound
            raise NotFound()

        serializer = EnrollmentActionSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        action = serializer.validated_data['action']
        if action == 'approve':
            enrollment.status = Enrollment.Status.APPROVED
            enrollment.approved_by = request.user
        else:
            enrollment.status = Enrollment.Status.REJECTED
            enrollment.approved_by = request.user
        enrollment.save(update_fields=['status', 'approved_by', 'updated_at'])
        return Response(EnrollmentSerializer(enrollment).data)
