from django.utils import timezone
from rest_framework import generics, status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from assignments.models import Assignment
from common.permissions import IsTeacher
from common.scoping import get_classroom_or_404
from notifications.services import (
    notify_grade_published,
    notify_submission_received,
)
from submissions.models import Submission, SubmissionFile
from submissions.serializers import GradeSubmissionSerializer, SubmissionSerializer


class AssignmentSubmitView(APIView):
    permission_classes = [IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request, pk):
        assignment = Assignment.objects.select_related('classroom').filter(pk=pk).first()
        if assignment is None:
            from rest_framework.exceptions import NotFound
            raise NotFound()
        get_classroom_or_404(request.user, assignment.classroom_id)

        if assignment.status != Assignment.Status.PUBLISHED:
            return Response(
                {'detail': 'Assignment is not published.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        submission, created = Submission.objects.get_or_create(
            assignment=assignment,
            student=request.user,
            defaults={'submitted_at': timezone.now()},
        )
        if not created and submission.status not in (
            Submission.Status.SUBMITTED,
            Submission.Status.LATE,
            Submission.Status.REWORK,
        ):
            return Response(
                {'detail': 'Submission already graded.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        submission.submitted_at = timezone.now()
        submission.mark_late_if_needed()
        if submission.status == Submission.Status.REWORK:
            submission.status = Submission.Status.SUBMITTED
            submission.mark_late_if_needed()
        submission.save()

        uploaded = request.FILES.getlist('files') or (
            [request.FILES['file']] if request.FILES.get('file') else []
        )
        for f in uploaded:
            SubmissionFile.objects.create(
                submission=submission,
                file=f,
                file_name=f.name,
                file_size=f.size,
            )

        notify_submission_received(submission)

        return Response(SubmissionSerializer(submission).data, status=status.HTTP_201_CREATED)

    def delete(self, request, pk):
        assignment = Assignment.objects.select_related('classroom').filter(pk=pk).first()
        if assignment is None:
            from rest_framework.exceptions import NotFound
            raise NotFound()
        get_classroom_or_404(request.user, assignment.classroom_id)

        submission = Submission.objects.filter(
            assignment=assignment,
            student=request.user,
        ).first()

        if submission is None:
            from rest_framework.exceptions import NotFound
            raise NotFound()

        if submission.grade_status == Submission.GradeStatus.PUBLISHED:
            return Response(
                {'detail': 'Cannot delete a published grade.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        submission.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class AssignmentMySubmissionView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request, pk):
        assignment = Assignment.objects.select_related('classroom').filter(pk=pk).first()
        if assignment is None:
            from rest_framework.exceptions import NotFound
            raise NotFound()
        get_classroom_or_404(request.user, assignment.classroom_id)
        if assignment.status != Assignment.Status.PUBLISHED:
            from rest_framework.exceptions import NotFound
            raise NotFound()

        submission = Submission.objects.filter(
            assignment=assignment,
            student=request.user,
        ).prefetch_related('files').first()
        if submission is None:
            return Response(status=status.HTTP_404_NOT_FOUND)

        data = SubmissionSerializer(submission).data
        if submission.grade_status == Submission.GradeStatus.DRAFT:
            data['points_awarded'] = None
            data['feedback'] = ''
        return Response(data)


class AssignmentSubmissionsListView(generics.ListAPIView):
    permission_classes = [IsAuthenticated, IsTeacher]
    serializer_class = SubmissionSerializer

    def get_queryset(self):
        assignment = Assignment.objects.select_related('classroom').filter(
            pk=self.kwargs['pk'],
        ).first()
        if assignment is None:
            from rest_framework.exceptions import NotFound
            raise NotFound()
        get_classroom_or_404(self.request.user, assignment.classroom_id)
        return Submission.objects.filter(assignment=assignment).select_related('student')


class GradeSubmissionView(APIView):
    permission_classes = [IsAuthenticated, IsTeacher]

    def post(self, request, pk):
        submission = Submission.objects.select_related(
            'assignment__classroom',
        ).filter(pk=pk).first()
        if submission is None:
            from rest_framework.exceptions import NotFound
            raise NotFound()
        get_classroom_or_404(request.user, submission.assignment.classroom_id)

        serializer = GradeSubmissionSerializer(
            data=request.data,
            context={'submission': submission}
        )
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data

        submission.points_awarded = data['points_awarded']
        submission.feedback = data.get('feedback', '')
        submission.status = data['status']
        submission.graded_by = request.user
        submission.graded_at = timezone.now()
        if data.get('publish'):
            submission.grade_status = Submission.GradeStatus.PUBLISHED
            submission.status = Submission.Status.GRADED
        else:
            submission.grade_status = Submission.GradeStatus.DRAFT
        submission.save()

        if submission.grade_status == Submission.GradeStatus.PUBLISHED:
            notify_grade_published(submission)

        return Response(SubmissionSerializer(submission).data)
