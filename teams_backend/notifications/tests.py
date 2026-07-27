from unittest.mock import patch, MagicMock
from django.test import TestCase
from django.contrib.auth import get_user_model
from notifications.models import FCMDevice
from notifications.utils import send_fcm_notification

User = get_user_model()

class FCMNotificationTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            email='testuser@example.com',
            username='testuser',
            password='password123',
            first_name='Test',
            last_name='User'
        )
        self.device = FCMDevice.objects.create(
            user=self.user,
            registration_id='fake_token_123',
            device_type='android'
        )

    @patch('notifications.utils.messaging.send_each_for_multicast')
    @patch('notifications.utils.get_firebase_app')
    def test_send_fcm_notification(self, mock_get_app, mock_send_multicast):
        # Mock Firebase App
        mock_get_app.return_value = MagicMock()
        
        # Mock Success Response
        mock_response = MagicMock()
        mock_response.failure_count = 0
        mock_send_multicast.return_value = mock_response

        # Trigger notification
        payload = {'test': 'data'}
        response = send_fcm_notification(self.user, "Test Title", "Test Body", data=payload)

        # Assertions
        self.assertIsNotNone(response)
        mock_send_multicast.assert_called_once()
        
        # Verify the message structure passed to send_each_for_multicast
        args, kwargs = mock_send_multicast.call_args
        message = args[0]
        self.assertEqual(message.notification.title, "Test Title")
        self.assertEqual(message.notification.body, "Test Body")
        self.assertEqual(message.tokens, ['fake_token_123'])
        self.assertEqual(message.data, {'test': 'data'})

    @patch('notifications.utils.messaging.send_each_for_multicast')
    @patch('notifications.utils.get_firebase_app')
    def test_send_fcm_notification_inactive_token(self, mock_get_app, mock_send_multicast):
        # Mock Firebase App
        mock_get_app.return_value = MagicMock()
        
        # Mock Failure Response for token invalidation
        mock_response = MagicMock()
        mock_response.failure_count = 1
        mock_individual_res = MagicMock()
        mock_individual_res.success = False
        mock_individual_res.exception.code = 'registration-token-not-registered'
        mock_response.responses = [mock_individual_res]
        mock_send_multicast.return_value = mock_response

        # Trigger notification
        send_fcm_notification(self.user, "Title", "Body")

        # Verify device became inactive
        self.device.refresh_from_db()
        self.assertFalse(self.device.active)
