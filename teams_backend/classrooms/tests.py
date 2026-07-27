import pytest
from django.urls import reverse
from rest_framework import status

from accounts.models import User
from classrooms.models import Classroom
from enrollments.models import Enrollment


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
def api_client():
    from rest_framework.test import APIClient
    return APIClient()


@pytest.fixture
def teacher_data():
    return {
        'email': 'teacher2@test.com',
        'password': 'Str0ng!PassWord123',
        'first_name': 'T',
        'last_name': 'Teacher',
        'role': 'TEACHER',
    }


@pytest.mark.django_db
class TestClassrooms:
    def test_create_classroom(self, auth_client):
        response = auth_client.post(
            reverse('classroom-list'),
            {'name': 'Math 101', 'description': 'Algebra'},
            format='json',
        )
        assert response.status_code == status.HTTP_201_CREATED
        assert len(response.data['code']) == 6

    def test_out_of_scope_returns_404(self, auth_client, api_client):
        create = auth_client.post(
            reverse('classroom-list'),
            {'name': 'Secret Class'},
            format='json',
        )
        class_id = create.data['id']
        student = api_client.post(
            reverse('auth-register'),
            {
                'email': 'student@test.com',
                'password': 'Str0ng!PassWord123',
                'first_name': 'S',
                'last_name': 'Student',
                'role': 'STUDENT',
            },
            format='json',
        )
        api_client.credentials(HTTP_AUTHORIZATION=f'Bearer {student.data["access"]}')
        response = api_client.get(reverse('classroom-detail', kwargs={'pk': class_id}))
        assert response.status_code == status.HTTP_404_NOT_FOUND
