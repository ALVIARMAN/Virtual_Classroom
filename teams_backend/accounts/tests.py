import pytest
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APIClient

from accounts.models import User


@pytest.fixture
def api_client():
    return APIClient()


@pytest.fixture
def teacher_data():
    return {
        'email': 'teacher@test.com',
        'password': 'Str0ng!PassWord123',
        'first_name': 'Test',
        'last_name': 'Teacher',
        'role': 'TEACHER',
    }


@pytest.mark.django_db
class TestAuth:
    def test_register_returns_tokens(self, api_client, teacher_data):
        url = reverse('auth-register')
        response = api_client.post(url, teacher_data, format='json')
        assert response.status_code == status.HTTP_201_CREATED, response.data
        assert 'access' in response.data
        assert 'refresh' in response.data
        assert response.data['user']['email'] == teacher_data['email']
        assert User.objects.filter(email=teacher_data['email']).exists()

    def test_register_rejects_org_admin_role(self, api_client, teacher_data):
        teacher_data['role'] = 'ORG_ADMIN'
        url = reverse('auth-register')
        response = api_client.post(url, teacher_data, format='json')
        assert response.status_code == status.HTTP_400_BAD_REQUEST

    def test_login_returns_user(self, api_client, teacher_data):
        api_client.post(reverse('auth-register'), teacher_data, format='json')
        response = api_client.post(
            reverse('auth-login'),
            {'email': teacher_data['email'], 'password': teacher_data['password']},
            format='json',
        )
        assert response.status_code == status.HTTP_200_OK
        assert 'access' in response.data
        assert response.data['user']['email'] == teacher_data['email']

    def test_me_requires_auth(self, api_client):
        response = api_client.get(reverse('users-me'))
        assert response.status_code == status.HTTP_401_UNAUTHORIZED

    def test_me_returns_profile(self, api_client, teacher_data):
        reg = api_client.post(reverse('auth-register'), teacher_data, format='json')
        api_client.credentials(HTTP_AUTHORIZATION=f'Bearer {reg.data["access"]}')
        response = api_client.get(reverse('users-me'))
        assert response.status_code == status.HTTP_200_OK
        assert response.data['email'] == teacher_data['email']
