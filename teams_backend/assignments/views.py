from rest_framework import generics, status
from rest_framework.exceptions import NotFound, ValidationError
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from assignments.models import Assignment, AssignmentAttachment
from assignments.serializers import (
    AssignmentAttachmentSerializer,
    AssignmentSerializer,
    AssignmentUpdateSerializer,
)
from common.permissions import IsTeacher
from common.scoping import get_classroom_or_404, is_classroom_teacher
from notifications.services import notify_new_assignment


def _assignment_queryset():
    return Assignment.objects.select_related('author', 'classroom').prefetch_related('attachments')


def _get_assignment_or_404(user, pk, *, teacher_only=False, student_published_only=False):
    assignment = _assignment_queryset().filter(pk=pk).first()
    if assignment is None:
        raise NotFound()
    get_classroom_or_404(user, assignment.classroom_id)
    if teacher_only and not is_classroom_teacher(user, assignment.classroom):
        raise NotFound()
    if student_published_only:
        if not is_classroom_teacher(user, assignment.classroom):
            if assignment.status != Assignment.Status.PUBLISHED:
                raise NotFound()
    return assignment


class AssignmentCreateView(generics.CreateAPIView):
    permission_classes = [IsAuthenticated, IsTeacher]
    serializer_class = AssignmentSerializer

    def perform_create(self, serializer):
        classroom_id = serializer.validated_data.pop('classroom_id', None)
        if classroom_id is None:
            raise ValidationError({'classroom_id': 'This field is required.'})
        classroom = get_classroom_or_404(self.request.user, classroom_id)
        assignment = serializer.save(classroom=classroom, author=self.request.user)
        if assignment.status == Assignment.Status.PUBLISHED:
            notify_new_assignment(assignment)


class AssignmentDetailView(generics.RetrieveUpdateDestroyAPIView):
    permission_classes = [IsAuthenticated]

    def get_serializer_class(self):
        if self.request.method in ('PUT', 'PATCH'):
            return AssignmentUpdateSerializer
        return AssignmentSerializer

    def get_object(self):
        teacher_only = self.request.method not in ('GET',)
        student_published_only = self.request.method == 'GET'
        return _get_assignment_or_404(
            self.request.user,
            self.kwargs['pk'],
            teacher_only=teacher_only,
            student_published_only=student_published_only,
        )

    def perform_update(self, serializer):
        old_status = serializer.instance.status
        assignment = serializer.save()
        if (
            old_status != Assignment.Status.PUBLISHED
            and assignment.status == Assignment.Status.PUBLISHED
        ):
            notify_new_assignment(assignment)


class ClassroomAssignmentListView(generics.ListAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = AssignmentSerializer

    def get_queryset(self):
        classroom = get_classroom_or_404(self.request.user, self.kwargs['pk'])
        qs = _assignment_queryset().filter(classroom=classroom).order_by('-created_at')
        if is_classroom_teacher(self.request.user, classroom):
            status_param = self.request.query_params.get('status')
            if status_param:
                qs = qs.filter(status=status_param.upper())
        else:
            qs = qs.filter(status=Assignment.Status.PUBLISHED)
        return qs


class AssignmentAttachmentListCreateView(APIView):
    permission_classes = [IsAuthenticated, IsTeacher]
    parser_classes = [MultiPartParser, FormParser]

    def get(self, request, pk):
        assignment = _get_assignment_or_404(request.user, pk, teacher_only=True)
        attachments = assignment.attachments.all()
        return Response(AssignmentAttachmentSerializer(attachments, many=True).data)

    def post(self, request, pk):
        assignment = _get_assignment_or_404(request.user, pk, teacher_only=True)
        uploaded = request.FILES.getlist('files') or (
            [request.FILES['file']] if request.FILES.get('file') else []
        )
        if not uploaded:
            return Response(
                {'detail': 'No files provided.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        created = []
        from resources.models import validate_upload_extension

        for f in uploaded:
            validate_upload_extension(f.name)
            attachment = AssignmentAttachment.objects.create(
                assignment=assignment,
                file=f,
                file_name=f.name,
                file_size=f.size,
            )
            created.append(attachment)

        return Response(
            AssignmentAttachmentSerializer(created, many=True).data,
            status=status.HTTP_201_CREATED,
        )


class AssignmentAttachmentDestroyView(generics.DestroyAPIView):
    permission_classes = [IsAuthenticated, IsTeacher]

    def get_object(self):
        attachment = AssignmentAttachment.objects.select_related(
            'assignment__classroom',
        ).filter(pk=self.kwargs['pk']).first()
        if attachment is None:
            raise NotFound()
        if not is_classroom_teacher(self.request.user, attachment.assignment.classroom):
            raise NotFound()
        get_classroom_or_404(self.request.user, attachment.assignment.classroom_id)
        return attachment
