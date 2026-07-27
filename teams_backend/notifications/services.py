from asgiref.sync import async_to_sync
from channels.layers import get_channel_layer
from django.core.mail import send_mail

from enrollments.models import Enrollment
from notifications.models import Notification
from notifications.utils import send_fcm_notification


def _dispatch_notification(user, title, body, ntype, relative_link=''):
    notification = Notification.objects.create(
        user=user,
        title=title,
        body=body,
        type=ntype,
        relative_link=relative_link,
    )
    payload = {
        'id': notification.id,
        'title': title,
        'body': body,
        'type': ntype,
        'relative_link': relative_link,
    }
    # Dispatch via WebSocket
    try:
        channel_layer = get_channel_layer()
        async_to_sync(channel_layer.group_send)(
            f'user_{user.id}',
            {
                'type': 'notification.event',
                'notification': payload,
            },
        )
    except Exception:
        pass

    # Dispatch via FCM
    send_fcm_notification(user, title, body, data=payload)

    # Dispatch via Email
    send_mail(
        subject=title,
        message=body,
        from_email=None,
        recipient_list=[user.email],
        fail_silently=True,
    )
    return notification


def notify_enrollment_request(classroom, student):
    teachers = Enrollment.objects.filter(
        classroom=classroom,
        role=Enrollment.Role.TEACHER,
        status=Enrollment.Status.APPROVED,
    ).values_list('user_id', flat=True)
    from django.contrib.auth import get_user_model
    User = get_user_model()
    for teacher in User.objects.filter(id__in=teachers):
        _dispatch_notification(
            teacher,
            'Enrollment Request',
            f'{student.full_name} requested to join {classroom.name}.',
            Notification.NotificationType.ENROLLMENT_REQUEST,
            f'/classrooms/{classroom.id}/enrollments/',
        )


def notify_new_assignment(assignment):
    from django.contrib.auth import get_user_model
    User = get_user_model()
    students = Enrollment.objects.filter(
        classroom=assignment.classroom,
        role=Enrollment.Role.STUDENT,
        status=Enrollment.Status.APPROVED,
    ).values_list('user_id', flat=True)
    for student in User.objects.filter(id__in=students):
        _dispatch_notification(
            student,
            'New Assignment',
            f'A new assignment was posted in {assignment.classroom.name}.',
            Notification.NotificationType.NEW_ASSIGNMENT,
            f'/classrooms/{assignment.classroom_id}/assignments/{assignment.id}',
        )


def notify_grade_published(submission):
    _dispatch_notification(
        submission.student,
        'Grade Published',
        f'Your grade for {submission.assignment.title} is available.',
        Notification.NotificationType.GRADE_PUBLISHED,
        f'/assignments/{submission.assignment_id}/',
    )


def notify_submission_received(submission):
    from django.contrib.auth import get_user_model
    User = get_user_model()
    teachers = Enrollment.objects.filter(
        classroom=submission.assignment.classroom,
        role=Enrollment.Role.TEACHER,
        status=Enrollment.Status.APPROVED,
    ).values_list('user_id', flat=True)
    for teacher in User.objects.filter(id__in=teachers):
        _dispatch_notification(
            teacher,
            'Submission Received',
            f'{submission.student.full_name} submitted {submission.assignment.title}.',
            Notification.NotificationType.SUBMISSION_RECEIVED,
            f'/classrooms/{submission.assignment.classroom_id}/assignments/{submission.assignment_id}/submissions/{submission.id}/',
        )


def notify_new_announcement(announcement):
    from django.contrib.auth import get_user_model
    User = get_user_model()
    members = Enrollment.objects.filter(
        classroom=announcement.classroom,
        status=Enrollment.Status.APPROVED,
    ).exclude(user=announcement.author).values_list('user_id', flat=True)
    for member in User.objects.filter(id__in=members):
        _dispatch_notification(
            member,
            'New Announcement',
            f'{announcement.author.full_name} posted in {announcement.classroom.name}.',
            Notification.NotificationType.NEW_ANNOUNCEMENT,
            f'/classrooms/{announcement.classroom_id}/',
        )


def notify_new_comment(comment):
    if comment.announcement.author == comment.author:
        return
    _dispatch_notification(
        comment.announcement.author,
        'New Comment',
        f'{comment.author.full_name} commented on your post.',
        Notification.NotificationType.NEW_COMMENT,
        f'/classrooms/{comment.announcement.classroom_id}/',
    )
