from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import MeetingViewSet
from .webhooks import livekit_webhook

router = DefaultRouter()
router.register(r'', MeetingViewSet)

urlpatterns = [
    path('webhook/', livekit_webhook, name='livekit-webhook'),
    path('', include(router.urls)),
]
