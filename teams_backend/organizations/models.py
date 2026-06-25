from django.conf import settings
from django.db import models

from common.models import TimestampedModel


class Organization(TimestampedModel):
    name = models.CharField(max_length=255)
    domain = models.CharField(max_length=100, unique=True)
    logo_url = models.URLField(max_length=500, blank=True, default='')
    is_active = models.BooleanField(default=True)

    def __str__(self):
        return self.name


class Department(TimestampedModel):
    organization = models.ForeignKey(
        Organization,
        on_delete=models.CASCADE,
        related_name='departments',
    )
    name = models.CharField(max_length=100)

    class Meta:
        unique_together = ('organization', 'name')

    def __str__(self):
        return f'{self.organization.name} - {self.name}'


class AcademicSession(TimestampedModel):
    organization = models.ForeignKey(
        Organization,
        on_delete=models.CASCADE,
        related_name='academic_sessions',
    )
    name = models.CharField(max_length=50)
    start_date = models.DateField()
    end_date = models.DateField()

    class Meta:
        indexes = [
            models.Index(fields=['start_date', 'end_date']),
        ]

    def __str__(self):
        return self.name


class OrganizationInvite(TimestampedModel):
    organization = models.ForeignKey(
        Organization,
        on_delete=models.CASCADE,
        related_name='invites',
    )
    email = models.EmailField()
    role = models.CharField(max_length=20)
    invited_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='sent_invites',
    )
    accepted = models.BooleanField(default=False)

    class Meta:
        unique_together = ('organization', 'email')
