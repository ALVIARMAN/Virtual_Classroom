from django.utils import timezone
from rest_framework import serializers

from submissions.models import Submission, SubmissionFile


class SubmissionFileSerializer(serializers.ModelSerializer):
    file_url = serializers.ReadOnlyField()

    class Meta:
        model = SubmissionFile
        fields = ('id', 'file', 'file_url', 'file_name', 'file_size', 'uploaded_at')
        read_only_fields = ('id', 'file_url', 'file_name', 'file_size', 'uploaded_at')


class SubmissionSerializer(serializers.ModelSerializer):
    files = SubmissionFileSerializer(many=True, read_only=True)
    student_name = serializers.CharField(source='student.full_name', read_only=True)
    max_points = serializers.DecimalField(
        source='assignment.max_points',
        max_digits=6,
        decimal_places=2,
        read_only=True,
    )

    class Meta:
        model = Submission
        fields = (
            'id',
            'assignment',
            'student',
            'student_name',
            'status',
            'submitted_at',
            'feedback',
            'points_awarded',
            'max_points',
            'graded_by',
            'graded_at',
            'grade_status',
            'files',
            'created_at',
        )
        read_only_fields = (
            'id', 'assignment', 'student', 'student_name', 'status',
            'submitted_at', 'feedback', 'points_awarded', 'graded_by',
            'graded_at', 'grade_status', 'files', 'created_at',
        )


class GradeSubmissionSerializer(serializers.Serializer):
    points_awarded = serializers.DecimalField(min_value=0, max_digits=6, decimal_places=2)
    feedback = serializers.CharField(required=False, allow_blank=True, default='')
    status = serializers.ChoiceField(
        choices=[Submission.Status.GRADED, Submission.Status.REWORK],
        default=Submission.Status.GRADED,
    )
    publish = serializers.BooleanField(default=False)

    def validate_points_awarded(self, value):
        submission = self.context.get('submission')
        if submission and value > submission.assignment.max_points:
            raise serializers.ValidationError(
                f"Points awarded cannot exceed maximum points ({submission.assignment.max_points})."
            )
        return value
