import os

os.environ.setdefault('TESTING', 'true')

import pytest
from django.conf import settings
from rest_framework.test import APIClient


def pytest_configure():
    settings.TESTING = True
    settings.ALLOWED_HOSTS = ['*']
    settings.CACHES = {
        'default': {
            'BACKEND': 'django.core.cache.backends.locmem.LocMemCache',
        }
    }
    settings.CHANNEL_LAYERS = {
        'default': {'BACKEND': 'channels.layers.InMemoryChannelLayer'},
    }


@pytest.fixture
def api_client():
    return APIClient()
