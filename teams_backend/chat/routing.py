from django.urls import path

from chat.consumers import StreamConsumer

websocket_urlpatterns = [
    path('ws/stream/', StreamConsumer.as_asgi()),
]
