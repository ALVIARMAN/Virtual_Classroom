import requests
import uuid
import pytest

BASE_URL = "https://virtual-classroom-backend-ripw.onrender.com/api/v1"

@pytest.fixture(scope="session")
def test_data():
    unique_id = str(uuid.uuid4())[:8]
    return {
        "teacher_email": f"teacher_{unique_id}@test.com",
        "student_email": f"student_{unique_id}@test.com",
        "password": "testpassword123",
        "classroom_name": f"Test Class {unique_id}"
    }

class TestRenderIntegration:
    tokens = {}
    classroom_id = None
    assignment_id = None
    conversation_id = None

    def test_01_user_authentication(self, test_data):
        # Register Teacher
        reg_payload = {
            "email": test_data["teacher_email"],
            "password": test_data["password"],
            "full_name": "Test Teacher",
            "role": "TEACHER"
        }
        resp = requests.post(f"{BASE_URL}/auth/register/", json=reg_payload)
        assert resp.status_code == 201
        self.tokens['teacher'] = resp.json()['access']

        # Register Student
        reg_payload["email"] = test_data["student_email"]
        reg_payload["full_name"] = "Test Student"
        reg_payload["role"] = "STUDENT"
        resp = requests.post(f"{BASE_URL}/auth/register/", json=reg_payload)
        assert resp.status_code == 201
        self.tokens['student'] = resp.json()['access']

        # Login Teacher
        login_payload = {
            "email": test_data["teacher_email"],
            "password": test_data["password"]
        }
        resp = requests.post(f"{BASE_URL}/auth/login/", json=login_payload)
        assert resp.status_code == 200
        assert "access" in resp.json()

    def test_02_classroom_management(self, test_data):
        headers = {"Authorization": f"Bearer {self.tokens['teacher']}"}
        payload = {"name": test_data["classroom_name"]}
        resp = requests.post(f"{BASE_URL}/classrooms/", json=payload, headers=headers)
        assert resp.status_code == 201
        TestRenderIntegration.classroom_id = resp.json()['id']

    def test_03_dashboard(self):
        headers = {"Authorization": f"Bearer {self.tokens['teacher']}"}
        resp = requests.get(f"{BASE_URL}/notifications/", headers=headers)
        assert resp.status_code == 200

    def test_04_activity_feed(self):
        headers = {"Authorization": f"Bearer {self.tokens['teacher']}"}
        payload = {"content": "Hello class!"}
        resp = requests.post(f"{BASE_URL}/classrooms/{self.classroom_id}/announcements/", json=payload, headers=headers)
        assert resp.status_code == 201

    def test_05_assignment_management(self):
        headers = {"Authorization": f"Bearer {self.tokens['teacher']}"}
        payload = {
            "title": "Test Assignment",
            "description": "Do this work",
            "deadline": "2026-12-31T23:59:59Z",
            "max_points": 100,
            "classroom_id": self.classroom_id,
            "status": "PUBLISHED" # Added status
        }
        resp = requests.post(f"{BASE_URL}/assignments/", json=payload, headers=headers)
        if resp.status_code != 201:
            print(resp.json())
        assert resp.status_code == 201
        TestRenderIntegration.assignment_id = resp.json()['id']

    def test_06_student_submissions(self, test_data):
        # Student needs to join first
        headers = {"Authorization": f"Bearer {self.tokens['student']}"}
        # Find classroom code
        t_headers = {"Authorization": f"Bearer {self.tokens['teacher']}"}
        class_resp = requests.get(f"{BASE_URL}/classrooms/{self.classroom_id}/", headers=t_headers)
        code = class_resp.json()['code']
        
        join_resp = requests.post(f"{BASE_URL}/classrooms/join/", json={"code": code}, headers=headers)
        assert join_resp.status_code in [200, 201]

        # Submit work
        payload = {"content": "My solution"}
        resp = requests.post(f"{BASE_URL}/assignments/{self.assignment_id}/submit/", data=payload, headers=headers)
        if resp.status_code != 201:
            print(resp.json())
        assert resp.status_code == 201

    def test_07_document_storage(self):
        headers = {"Authorization": f"Bearer {self.tokens['teacher']}"}
        files = {'file': ('test.txt', 'Document content')}
        payload = {
            'name': 'Lecture 1', 
            'category': 'LECTURE_NOTES', # Changed from LECTURE
            'type': 'FILE' # Added type
        }
        resp = requests.post(f"{BASE_URL}/classrooms/{self.classroom_id}/resources/", data=payload, files=files, headers=headers)
        if resp.status_code != 201:
            print(resp.json())
        assert resp.status_code == 201

    def test_08_chat_system(self, test_data):
        headers = {"Authorization": f"Bearer {self.tokens['teacher']}"}
        # Find student id
        me_resp = requests.get(f"{BASE_URL}/users/me/", headers={"Authorization": f"Bearer {self.tokens['student']}"})
        student_id = me_resp.json()['id']
        
        payload = {
            "participant_ids": [student_id],
            "type": "DIRECT" # Added type
        }
        resp = requests.post(f"{BASE_URL}/chat/conversations/", json=payload, headers=headers)
        if resp.status_code not in [200, 201]:
            print(resp.json())
        assert resp.status_code in [200, 201]
        TestRenderIntegration.conversation_id = resp.json()['id']

        # Send message
        msg_payload = {"content": "Hello Student!"}
        msg_resp = requests.post(f"{BASE_URL}/chat/conversations/{self.conversation_id}/messages/", json=msg_payload, headers=headers)
        assert msg_resp.status_code == 201

    def test_09_performance_analytics(self):
        headers = {"Authorization": f"Bearer {self.tokens['teacher']}"}
        resp = requests.get(f"{BASE_URL}/classrooms/{self.classroom_id}/grades/dashboard/", headers=headers)
        assert resp.status_code == 200

    def test_10_video_call(self):
        headers = {"Authorization": f"Bearer {self.tokens['teacher']}"}
        payload = {"type": "CLASSROOM", "classroom_id": self.classroom_id}
        resp = requests.post(f"{BASE_URL}/meetings/", json=payload, headers=headers)
        assert resp.status_code == 201
        assert "token" in resp.json()
