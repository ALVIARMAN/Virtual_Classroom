from celery import shared_task
from django.utils import timezone

from announcements.models import Announcement


@shared_task
def publish_scheduled_announcements():
    now = timezone.now()
    Announcement.objects.filter(
        scheduled_for__lte=now,
        is_published=False,
    ).update(is_published=True)
