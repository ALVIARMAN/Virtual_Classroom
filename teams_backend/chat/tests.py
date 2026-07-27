import pytest

from accounts.models import User
from common.scoping import users_can_collaborate
from classrooms.models import Classroom
from enrollments.models import Enrollment


@pytest.mark.django_db
def test_users_can_collaborate_shared_classroom():
    teacher = User.objects.create_user(
        email='t1@test.com', username='t1', password='pass',
        first_name='T', last_name='1', role=User.Role.TEACHER,
    )
    student = User.objects.create_user(
        email='s1@test.com', username='s1', password='pass',
        first_name='S', last_name='1', role=User.Role.STUDENT,
    )
    classroom = Classroom.objects.create(name='Shared', created_by=teacher)
    Enrollment.objects.get_or_create(
        classroom=classroom,
        user=student,
        defaults={'role': Enrollment.Role.STUDENT, 'status': Enrollment.Status.APPROVED},
    )
    assert users_can_collaborate(teacher, student) is True


@pytest.mark.django_db
def test_users_cannot_collaborate_without_shared_class():
    u1 = User.objects.create_user(
        email='u1@test.com', username='u1', password='pass',
        first_name='U', last_name='1', role=User.Role.STUDENT,
    )
    u2 = User.objects.create_user(
        email='u2@test.com', username='u2', password='pass',
        first_name='U', last_name='2', role=User.Role.STUDENT,
    )
    assert users_can_collaborate(u1, u2) is False
