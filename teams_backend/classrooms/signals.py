from django.db.models.signals import post_save
from django.dispatch import receiver

from chat.models import Conversation
from classrooms.models import Classroom
from enrollments.models import Enrollment


@receiver(post_save, sender=Classroom)
def create_classroom_enrollment_and_chat(sender, instance, created, **kwargs):
    if not created:
        return
    Enrollment.objects.get_or_create(
        classroom=instance,
        user=instance.created_by,
        defaults={
            'role': Enrollment.Role.TEACHER,
            'status': Enrollment.Status.APPROVED,
        },
    )
    Conversation.objects.get_or_create(
        classroom=instance,
        type=Conversation.Type.CLASSROOM,
        defaults={'name': instance.name},
    )
