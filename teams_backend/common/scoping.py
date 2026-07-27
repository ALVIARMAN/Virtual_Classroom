from django.db.models import Q

from enrollments.models import Enrollment


def scope_classrooms(user):
    """Classrooms the user created or is APPROVED in."""
    from classrooms.models import Classroom

    if not user or not user.is_authenticated:
        return Classroom.objects.none()

    enrolled_ids = Enrollment.objects.filter(
        user=user,
        status=Enrollment.Status.APPROVED,
    ).values_list('classroom_id', flat=True)

    return Classroom.objects.filter(
        Q(created_by=user) | Q(id__in=enrolled_ids)
    ).distinct()


def user_has_classroom_access(user, classroom_id):
    return scope_classrooms(user).filter(pk=classroom_id).exists()


def is_classroom_teacher(user, classroom):
    """Creator or approved enrollment with TEACHER role."""
    if not user or not user.is_authenticated or classroom is None:
        return False
    if classroom.created_by_id == user.id:
        return True
    return Enrollment.objects.filter(
        classroom=classroom,
        user=user,
        role=Enrollment.Role.TEACHER,
        status=Enrollment.Status.APPROVED,
    ).exists()


def get_classroom_or_404(user, classroom_id):
    from rest_framework.exceptions import NotFound

    try:
        pk = int(classroom_id)
    except (TypeError, ValueError):
        raise NotFound() from None

    classroom = scope_classrooms(user).filter(pk=pk).first()
    if classroom is None:
        raise NotFound()
    return classroom


def scope_collaborators(user):
    """Users the given user can message (same org or shared classroom)."""
    from django.contrib.auth import get_user_model

    User = get_user_model()
    if not user or not user.is_authenticated:
        return User.objects.none()

    org_q = Q()
    if user.organization_id:
        org_q = Q(organization_id=user.organization_id)

    classroom_ids = Enrollment.objects.filter(
        user=user,
        status=Enrollment.Status.APPROVED,
    ).values_list('classroom_id', flat=True)

    shared_user_ids = Enrollment.objects.filter(
        classroom_id__in=classroom_ids,
        status=Enrollment.Status.APPROVED,
    ).values_list('user_id', flat=True)

    return User.objects.filter(org_q | Q(id__in=shared_user_ids)).exclude(
        pk=user.pk,
    ).distinct()


def users_can_collaborate(user_a, user_b):
    """Same org or shared APPROVED classroom enrollment."""
    if not user_a or not user_b:
        return False
    if user_a.pk == user_b.pk:
        return True
    if (
        user_a.organization_id
        and user_b.organization_id
        and user_a.organization_id == user_b.organization_id
    ):
        return True

    classrooms_a = set(
        Enrollment.objects.filter(
            user=user_a,
            status=Enrollment.Status.APPROVED,
        ).values_list('classroom_id', flat=True)
    )
    classrooms_b = set(
        Enrollment.objects.filter(
            user=user_b,
            status=Enrollment.Status.APPROVED,
        ).values_list('classroom_id', flat=True)
    )
    return bool(classrooms_a & classrooms_b)


def scope_organizations(user):
    from organizations.models import Organization

    if not user or not user.is_authenticated:
        return Organization.objects.none()
    if user.role == 'SUPER_ADMIN':
        return Organization.objects.all()
    if user.organization_id:
        return Organization.objects.filter(pk=user.organization_id)
    return Organization.objects.none()
