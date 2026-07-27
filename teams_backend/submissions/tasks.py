from celery import shared_task
from django.utils import timezone

from submissions.models import Submission


@shared_task
def mark_late_submissions():
    now = timezone.now()
    submissions = Submission.objects.filter(
        status=Submission.Status.SUBMITTED,
        assignment__deadline__lt=now,
    ).select_related('assignment')
    for submission in submissions:
        submission.status = Submission.Status.LATE
        submission.save(update_fields=['status', 'updated_at'])
