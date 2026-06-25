from datetime import timedelta
from uuid import uuid4

import pytest
from django.urls import reverse
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APIClient


@pytest.fixture
def api_client():
    return APIClient()


@pytest.fixture
def teacher_data():
    return {
        'email': 'classroom-teacher@test.com',
        'password': 'Str0ng!PassWord123',
        'first_name': 'T',
        'last_name': 'Teacher',
        'role': 'TEACHER',
    }


@pytest.fixture
def auth_client(api_client, teacher_data):
    api_client.post(reverse('auth-register'), teacher_data, format='json')
    login = api_client.post(
        reverse('auth-login'),
        {'email': teacher_data['email'], 'password': teacher_data['password']},
        format='json',
    )
    api_client.credentials(HTTP_AUTHORIZATION=f'Bearer {login.data["access"]}')
    return api_client


@pytest.fixture
def student_client(api_client):
    email = f'student-{uuid4().hex[:8]}@test.com'
    api_client.post(
        reverse('auth-register'),
        {
            'email': email,
            'password': 'Str0ng!PassWord123',
            'first_name': 'S',
            'last_name': 'Student',
            'role': 'STUDENT',
        },
        format='json',
    )
    login = api_client.post(
        reverse('auth-login'),
        {'email': email, 'password': 'Str0ng!PassWord123'},
        format='json',
    )
    api_client.credentials(HTTP_AUTHORIZATION=f'Bearer {login.data["access"]}')
    return api_client


@pytest.fixture
def classroom_id(auth_client):
    response = auth_client.post(
        reverse('classroom-list'),
        {'name': 'Math 101', 'description': 'Algebra'},
        format='json',
    )
    assert response.status_code == status.HTTP_201_CREATED
    return response.data['id']


@pytest.mark.django_db
class TestClassroomWrites:
    def test_create_announcement_with_classroom_id(self, auth_client, classroom_id):
        response = auth_client.post(
            reverse('announcement-create'),
            {
                'classroom_id': classroom_id,
                'title': 'Welcome',
                'content': 'Hello class',
            },
            format='json',
        )
        assert response.status_code == status.HTTP_201_CREATED
        assert response.data['title'] == 'Welcome'

    def test_create_comment_with_content_only(self, auth_client, classroom_id):
        announcement = auth_client.post(
            reverse('announcement-create'),
            {
                'classroom_id': classroom_id,
                'title': 'Post',
                'content': 'Body',
            },
            format='json',
        )
        response = auth_client.post(
            reverse('announcement-comments', kwargs={'pk': announcement.data['id']}),
            {'content': 'Nice post'},
            format='json',
        )
        assert response.status_code == status.HTTP_201_CREATED
        assert response.data['content'] == 'Nice post'

    def test_create_assignment_with_classroom_id(self, auth_client, classroom_id):
        deadline = timezone.now() + timedelta(days=7)
        response = auth_client.post(
            reverse('assignment-create'),
            {
                'classroom_id': classroom_id,
                'title': 'Homework 1',
                'description': 'Read chapter 1',
                'deadline': deadline.isoformat(),
                'max_points': 100,
                'status': 'PUBLISHED',
            },
            format='json',
        )
        assert response.status_code == status.HTTP_201_CREATED
        assert response.data['title'] == 'Homework 1'

    def test_create_resource_link_without_classroom_in_body(self, auth_client, classroom_id):
        response = auth_client.post(
            reverse('classroom-resources', kwargs={'pk': classroom_id}),
            {
                'name': 'Syllabus',
                'type': 'LINK',
                'link_url': 'https://example.com/syllabus',
            },
            format='multipart',
        )
        assert response.status_code == status.HTTP_201_CREATED
        assert response.data['name'] == 'Syllabus'

    def test_create_announcement_via_nested_route(self, auth_client, classroom_id):
        response = auth_client.post(
            reverse('classroom-announcements', kwargs={'pk': classroom_id}),
            {'title': 'Nested', 'content': 'From nested route'},
            format='json',
        )
        assert response.status_code == status.HTTP_201_CREATED
        assert response.data['title'] == 'Nested'

    def test_student_can_open_class_tabs(self, student_client, classroom_id):
        from django.contrib.auth import get_user_model

        from enrollments.models import Enrollment

        student = get_user_model().objects.filter(role='STUDENT').latest('id')
        Enrollment.objects.get_or_create(
            classroom_id=classroom_id,
            user=student,
            defaults={
                'role': Enrollment.Role.STUDENT,
                'status': Enrollment.Status.APPROVED,
            },
        )

        for name, url in [
            ('assignments', reverse('classroom-assignments', kwargs={'pk': classroom_id})),
            ('resources', reverse('classroom-resources', kwargs={'pk': classroom_id})),
            ('enrollments', reverse('classroom-enrollments', kwargs={'pk': classroom_id})),
            ('grades', reverse('grade-trend')),
        ]:
            response = student_client.get(url)
            assert response.status_code == status.HTTP_200_OK, name

    def test_class_detail_api_flow_matches_flutter(self, auth_client, classroom_id):
        """Smoke test for ClassDetailScreen tab API calls."""
        assert auth_client.get(
            reverse('classroom-detail', kwargs={'pk': classroom_id}),
        ).status_code == status.HTTP_200_OK

        list_posts = auth_client.get(
            reverse('classroom-announcements', kwargs={'pk': classroom_id}),
        )
        assert list_posts.status_code == status.HTTP_200_OK

        post = auth_client.post(
            reverse('announcement-create'),
            {'classroom_id': classroom_id, 'title': 'T', 'content': 'C'},
            format='json',
        )
        announcement_id = post.data['id']

        assert auth_client.post(
            reverse('announcement-comments', kwargs={'pk': announcement_id}),
            {'content': 'Comment'},
            format='json',
        ).status_code == status.HTTP_201_CREATED

        assert auth_client.post(
            reverse('announcement-react', kwargs={'pk': announcement_id}),
            {'reaction_type': 'LIKE'},
            format='json',
        ).status_code == status.HTTP_200_OK

        assert auth_client.get(
            reverse('classroom-assignments', kwargs={'pk': classroom_id}),
        ).status_code == status.HTTP_200_OK

        assert auth_client.get(
            reverse('classroom-resources', kwargs={'pk': classroom_id}),
        ).status_code == status.HTTP_200_OK

        assert auth_client.get(
            reverse('classroom-enrollments', kwargs={'pk': classroom_id}),
        ).status_code == status.HTTP_200_OK

        assert auth_client.get(
            reverse('classroom-grade-stats', kwargs={'pk': classroom_id}),
        ).status_code == status.HTTP_200_OK
