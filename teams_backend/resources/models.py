import os

from django.conf import settings
from django.db import models

from common.models import TimestampedModel


def resource_upload_path(instance, filename):
    return f'resources/classroom_{instance.classroom_id}/{filename}'


class Resource(TimestampedModel):
    class ResourceType(models.TextChoices):
        FOLDER = 'FOLDER', 'Folder'
        FILE = 'FILE', 'File'
        LINK = 'LINK', 'Link'

    class Category(models.TextChoices):
        LECTURE_NOTES = 'LECTURE_NOTES', 'Lecture Notes'
        ASSIGNMENTS = 'ASSIGNMENTS', 'Assignments'
        RESOURCES = 'RESOURCES', 'Resources'
        SYLLABUS = 'SYLLABUS', 'Syllabus'
        PAST_PAPERS = 'PAST_PAPERS', 'Past Papers'

    classroom = models.ForeignKey(
        'classrooms.Classroom',
        on_delete=models.CASCADE,
        related_name='resources',
    )
    name = models.CharField(max_length=255)
    type = models.CharField(max_length=20, choices=ResourceType.choices)
    category = models.CharField(
        max_length=30,
        choices=Category.choices,
        blank=True,
        default='',
    )
    parent = models.ForeignKey(
        'self',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='children',
    )
    file = models.FileField(upload_to=resource_upload_path, null=True, blank=True)
    link_url = models.URLField(max_length=500, blank=True, default='')
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='created_resources',
    )

    @property
    def file_url(self):
        if self.file:
            return self.file.url
        return ''

    def __str__(self):
        return self.name


def validate_upload_extension(filename):
    ext = os.path.splitext(filename)[1].lower()
    if ext and ext not in settings.ALLOWED_UPLOAD_EXTENSIONS:
        from django.core.exceptions import ValidationError
        raise ValidationError(f'File type {ext} is not allowed.')
