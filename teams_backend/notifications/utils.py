import logging
import os

import firebase_admin
from django.conf import settings
from firebase_admin import credentials, messaging

from notifications.models import FCMDevice

logger = logging.getLogger(__name__)

_firebase_app = None


def get_firebase_app():
    global _firebase_app
    if _firebase_app is not None:
        return _firebase_app

    cred_path = getattr(settings, 'FIREBASE_CREDENTIALS_PATH', None)
    if not cred_path or not os.path.exists(cred_path):
        logger.warning(f"Firebase credentials not found at {cred_path}. Push notifications will be disabled.")
        return None

    try:
        cred = credentials.Certificate(cred_path)
        _firebase_app = firebase_admin.initialize_app(
            cred,
            name=getattr(settings, 'FIREBASE_APP_NAME', 'virtual-classroom')
        )
        return _firebase_app
    except Exception as e:
        logger.error(f"Error initializing Firebase app: {e}")
        return None


def send_fcm_notification(user, title, body, data=None, high_priority=False):
    app = get_firebase_app()
    if not app:
        return

    tokens = list(FCMDevice.objects.filter(user=user, active=True).values_list('registration_id', flat=True))
    if not tokens:
        return

    # Prepare message
    # 'data' must be a dict of strings
    if data:
        data = {k: str(v) for k, v in data.items()}
    else:
        data = {}

    android_config = messaging.AndroidConfig(
        priority='high' if high_priority else 'normal',
        notification=messaging.AndroidNotification(
            click_action='FLUTTER_NOTIFICATION_CLICK'
        )
    )

    # For calls, we might want to use data-only messages to handle them in the background properly
    # or a mix. If high_priority and data['event'] == 'call_invite', it's a call.
    
    notification = messaging.Notification(
        title=title,
        body=body,
    )

    message = messaging.MulticastMessage(
        tokens=tokens,
        notification=notification,
        data=data,
        android=android_config,
    )

    try:
        response = messaging.send_each_for_multicast(message, app=app)
        if response.failure_count > 0:
            # Handle stale tokens
            for idx, res in enumerate(response.responses):
                if not res.success:
                    if res.exception and hasattr(res.exception, 'code') and res.exception.code in ['registration-token-not-registered', 'invalid-registration-token']:
                        FCMDevice.objects.filter(registration_id=tokens[idx]).update(active=False)
        return response
    except Exception as e:
        logger.error(f"Error sending FCM notification: {e}")
        return None


def send_fcm_data_message(user, data, high_priority=True):
    """Sends a data-only message, useful for background tasks or custom UI like calls."""
    app = get_firebase_app()
    if not app:
        return

    tokens = list(FCMDevice.objects.filter(user=user, active=True).values_list('registration_id', flat=True))
    if not tokens:
        return

    data = {k: str(v) for k, v in data.items()}

    android_config = messaging.AndroidConfig(
        priority='high' if high_priority else 'normal'
    )

    message = messaging.MulticastMessage(
        tokens=tokens,
        data=data,
        android=android_config,
    )

    try:
        return messaging.send_each_for_multicast(message, app=app)
    except Exception as e:
        logger.error(f"Error sending FCM data message: {e}")
        return None
