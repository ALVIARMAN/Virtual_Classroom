from django.conf import settings
from django.db import models

from common.models import TimestampedModel


class Assignment(TimestampedModel):
    class Status(models.TextChoices):
        DRAFT = 'DRAFT', 'Draft'
        PUBLISHED = 'PUBLISHED', 'Published'

    classroom = models.ForeignKey(
        'classrooms.Classroom',
        on_delete=models.CASCADE,
        related_name='assignments',
    )
    author = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='authored_assignments',
    )
    title = models.CharField(max_length=255)
    description = models.TextField()
    max_points = models.DecimalField(max_digits=6, decimal_places=2, default=100.0)
    deadline = models.DateTimeField()
    scheduled_for = models.DateTimeField(null=True, blank=True)
    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.DRAFT,
    )

    class Meta:
        indexes = [
            models.Index(fields=['classroom', 'deadline']),
        ]

    def __str__(self):
        return self.title


def assignment_attachment_upload_path(instance, filename):
    return f'assignments/assignment_{instance.assignment_id}/{filename}'


class AssignmentAttachment(models.Model):
    assignment = models.ForeignKey(
        Assignment,
        on_delete=models.CASCADE,
        related_name='attachments',
    )
    file = models.FileField(upload_to=assignment_attachment_upload_path)
    file_name = models.CharField(max_length=255)
    file_size = models.IntegerField(default=0)
    uploaded_at = models.DateTimeField(auto_now_add=True)

    @property
    def file_url(self):
        return self.file.url if self.file else ''

    def __str__(self):
        return self.file_name
