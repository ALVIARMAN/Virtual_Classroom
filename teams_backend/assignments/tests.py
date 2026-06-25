import pytest
from django.core.files.uploadedfile import SimpleUploadedFile
from django.urls import reverse
from rest_framework import status


@pytest.fixture
def api_client():
    from rest_framework.test import APIClient
    return APIClient()


@pytest.fixture
def teacher_client(api_client):
    api_client.post(
        reverse('auth-register'),
        {
            'email': 'attach-teacher@test.com',
            'password': 'Str0ng!PassWord123',
            'first_name': 'T',
            'last_name': 'Teacher',
            'role': 'TEACHER',
        },
        format='json',
    )
    login = api_client.post(
        reverse('auth-login'),
        {'email': 'attach-teacher@test.com', 'password': 'Str0ng!PassWord123'},
        format='json',
    )
    api_client.credentials(HTTP_AUTHORIZATION=f'Bearer {login.data["access"]}')
    return api_client


@pytest.mark.django_db
class TestAssignmentAttachments:
    def test_upload_and_list_attachments(self, teacher_client):
        classroom = teacher_client.post(
            reverse('classroom-list'),
            {'name': 'Attachment Class'},
            format='json',
        ).data

        assignment = teacher_client.post(
            reverse('assignment-create'),
            {
                'classroom_id': classroom['id'],
                'title': 'Lab 1',
                'description': 'Upload your work',
                'deadline': '2026-12-31T23:59:59Z',
                'max_points': 50,
                'status': 'DRAFT',
            },
            format='json',
        ).data

        upload = SimpleUploadedFile('notes.pdf', b'%PDF-1.4 test', content_type='application/pdf')
        response = teacher_client.post(
            reverse('assignment-attachments', kwargs={'pk': assignment['id']}),
            {'files': upload},
            format='multipart',
        )
        assert response.status_code == status.HTTP_201_CREATED
        assert len(response.data) == 1

        detail = teacher_client.get(reverse('assignment-detail', kwargs={'pk': assignment['id']}))
        assert detail.status_code == status.HTTP_200_OK
        assert len(detail.data['attachments']) == 1

        attachment_id = detail.data['attachments'][0]['id']
        delete = teacher_client.delete(
            reverse('assignment-attachment-destroy', kwargs={'pk': attachment_id}),
        )
        assert delete.status_code == status.HTTP_204_NO_CONTENT
