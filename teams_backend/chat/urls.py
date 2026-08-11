from django.urls import path

from chat.views import (
    ConversationListCreateView,
    ConversationMessageListCreateView,
    MessageUpdateDeleteView,
    MessageReactionToggleView,
)

urlpatterns = [
    path('chat/conversations/', ConversationListCreateView.as_view(), name='chat-conversations'),
    path(
        'chat/conversations/<int:pk>/messages/',
        ConversationMessageListCreateView.as_view(),
        name='chat-messages',
    ),
    path('chat/messages/<int:pk>/', MessageUpdateDeleteView.as_view(), name='message-detail'),
    path('chat/messages/<int:pk>/react/', MessageReactionToggleView.as_view(), name='message-react'),
]
