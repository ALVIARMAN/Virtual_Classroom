from django.conf import settings
from django.db import models
from django.utils import timezone

from common.models import TimestampedModel


def submission_upload_path(instance, filename):
    return f'submissions/assignment_{instance.submission.assignment_id}/{filename}'


class Submission(TimestampedModel):
    class Status(models.TextChoices):
        SUBMITTED = 'SUBMITTED', 'Submitted'
        LATE = 'LATE', 'Late'
        GRADED = 'GRADED', 'Graded'
        REWORK = 'REWORK', 'Rework'

    class GradeStatus(models.TextChoices):
        DRAFT = 'DRAFT', 'Draft'
        PUBLISHED = 'PUBLISHED', 'Published'

    assignment = models.ForeignKey(
        'assignments.Assignment',
        on_delete=models.CASCADE,
        related_name='submissions',
    )
    student = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='submissions',
    )
    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.SUBMITTED,
    )
    submitted_at = models.DateTimeField(default=timezone.now)
    feedback = models.TextField(blank=True, default='')
    points_awarded = models.DecimalField(max_digits=6, decimal_places=2, null=True, blank=True)
    graded_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='graded_submissions',
    )
    graded_at = models.DateTimeField(null=True, blank=True)
    grade_status = models.CharField(
        max_length=20,
        choices=GradeStatus.choices,
        default=GradeStatus.DRAFT,
    )

    class Meta:
        unique_together = ('student', 'assignment')

    def mark_late_if_needed(self):
        if self.submitted_at > self.assignment.deadline:
            self.status = self.Status.LATE
        return self


class SubmissionFile(models.Model):
    submission = models.ForeignKey(
        Submission,
        on_delete=models.CASCADE,
        related_name='files',
    )
    file = models.FileField(upload_to=submission_upload_path)
    file_name = models.CharField(max_length=255)
    file_size = models.IntegerField(default=0)
    uploaded_at = models.DateTimeField(auto_now_add=True)

    @property
    def file_url(self):
        return self.file.url if self.file else ''
