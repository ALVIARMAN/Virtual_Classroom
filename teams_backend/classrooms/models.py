from django.conf import settings
from django.db import models

from common.models import TimestampedModel
from common.utils import generate_join_code


class Classroom(TimestampedModel):
    class Status(models.TextChoices):
        ACTIVE = 'ACTIVE', 'Active'
        ARCHIVED = 'ARCHIVED', 'Archived'

    name = models.CharField(max_length=150)
    code = models.CharField(max_length=10, unique=True, db_index=True)
    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.ACTIVE,
    )
    requires_approval = models.BooleanField(default=False)
    video_link = models.URLField(max_length=500, blank=True, default='')
    logo = models.ImageField(upload_to='classroom_logos/', null=True, blank=True)
    logo_url = models.URLField(max_length=500, blank=True, default='')
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='created_classrooms',
    )
    organization = models.ForeignKey(
        'organizations.Organization',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='classrooms',
    )
    department = models.ForeignKey(
        'organizations.Department',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='classrooms',
    )
    academic_session = models.ForeignKey(
        'organizations.AcademicSession',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='classrooms',
    )

    class Meta:
        indexes = [
            models.Index(fields=['organization']),
        ]

    def save(self, *args, **kwargs):
        if not self.code:
            self.code = generate_join_code(Classroom)
        super().save(*args, **kwargs)

    def __str__(self):
        return self.name
