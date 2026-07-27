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

    # Centralized Broadcast for any classroom update (Create/Join/Enrollment change)
    from asgiref.sync import async_to_sync
    from channels.layers import get_channel_layer
    from classrooms.serializers import ClassroomSerializer

    channel_layer = get_channel_layer()
    if channel_layer:
        async_to_sync(channel_layer.group_send)(
            f'user_{instance.created_by_id}',
            {
                'type': 'stream.event',
                'payload': {
                    'event': 'classroom_updated',
                    'classroom': ClassroomSerializer(instance).data
                }
            }
        )


@receiver(post_save, sender=Enrollment)
def broadcast_enrollment_update(sender, instance, created, **kwargs):
    from asgiref.sync import async_to_sync
    from channels.layers import get_channel_layer
    from classrooms.serializers import ClassroomSerializer

    channel_layer = get_channel_layer()
    if not channel_layer:
        return

    # Notify the user whose enrollment changed
    async_to_sync(channel_layer.group_send)(
        f'user_{instance.user_id}',
        {
            'type': 'stream.event',
            'payload': {
                'event': 'classroom_updated',
                'classroom': ClassroomSerializer(instance.classroom).data
            }
        }
    )

    # If it's a new enrollment request, notify the teacher(s)
    if created and instance.status == Enrollment.Status.PENDING:
        teachers = Enrollment.objects.filter(
            classroom=instance.classroom,
            role=Enrollment.Role.TEACHER,
            status=Enrollment.Status.APPROVED,
        ).values_list('user_id', flat=True)

        for teacher_id in teachers:
            async_to_sync(channel_layer.group_send)(
                f'user_{teacher_id}',
                {
                    'type': 'stream.event',
                    'payload': {
                        'event': 'enrollment_requested',
                        'student_name': instance.user.full_name,
                        'classroom_name': instance.classroom.name,
                    }
                }
            )
