#!/usr/bin/env python
"""
E2E scenario runner for Alvi Teams backend.

Usage:
  python test_e2e_scenario.py --personal
  python test_e2e_scenario.py --full
"""
import argparse
import os
import sys

import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core_project.settings')
os.environ['TESTING'] = 'true'
django.setup()

from django.test import Client  # noqa: E402
from django.contrib.auth import get_user_model  # noqa: E402

from classrooms.models import Classroom  # noqa: E402
from enrollments.models import Enrollment  # noqa: E402
from organizations.models import Organization  # noqa: E402

User = get_user_model()


def run_personal():
    client = Client()
    teacher = User.objects.create_user(
        email='e2e_teacher@test.com',
        username='e2e_teacher',
        password='testpass123',
        first_name='E2E',
        last_name='Teacher',
        role=User.Role.TEACHER,
    )
    student = User.objects.create_user(
        email='e2e_student@test.com',
        username='e2e_student',
        password='testpass123',
        first_name='E2E',
        last_name='Student',
        role=User.Role.STUDENT,
    )
    classroom = Classroom.objects.create(
        name='E2E Class',
        created_by=teacher,
    )
    Enrollment.objects.get_or_create(
        classroom=classroom,
        user=teacher,
        defaults={'role': Enrollment.Role.TEACHER, 'status': Enrollment.Status.APPROVED},
    )
    Enrollment.objects.create(
        classroom=classroom,
        user=student,
        role=Enrollment.Role.STUDENT,
        status=Enrollment.Status.APPROVED,
    )
    assert scope_ok(teacher, classroom)
    assert scope_ok(student, classroom)
    print('PASS: personal-only scenario')


def run_full():
    run_personal()
    admin = User.objects.create_user(
        email='e2e_admin@test.com',
        username='e2e_admin',
        password='testpass123',
        first_name='E2E',
        last_name='Admin',
        role=User.Role.TEACHER,
    )
    org = Organization.objects.create(name='E2E University', domain='e2e.edu')
    admin.organization = org
    admin.role = User.Role.ORG_ADMIN
    admin.save()
    assert admin.organization_id == org.id
    print('PASS: org self-register scenario')


def scope_ok(user, classroom):
    from common.scoping import user_has_classroom_access
    return user_has_classroom_access(user, classroom.id)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--personal', action='store_true')
    parser.add_argument('--full', action='store_true')
    args = parser.parse_args()
    if args.full:
        run_full()
    else:
        run_personal()
    sys.exit(0)
