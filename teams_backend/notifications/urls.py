from django.urls import path

from notifications.views import (
    NotificationListView,
    NotificationMarkReadView,
    NotificationUnreadCountView,
    FCMDeviceCreateView,
)

urlpatterns = [
    path('notifications/', NotificationListView.as_view(), name='notification-list'),
    path('notifications/unread-count/', NotificationUnreadCountView.as_view(), name='notification-unread'),
    path('notifications/<int:pk>/read/', NotificationMarkReadView.as_view(), name='notification-read'),
    path('notifications/fcm-token/', FCMDeviceCreateView.as_view(), name='fcm-token-register'),
]
