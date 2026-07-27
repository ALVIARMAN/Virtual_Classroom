from django.urls import path

from chat.views import ConversationListCreateView, ConversationMessageListCreateView

urlpatterns = [
    path('chat/conversations/', ConversationListCreateView.as_view(), name='chat-conversations'),
    path(
        'chat/conversations/<int:pk>/messages/',
        ConversationMessageListCreateView.as_view(),
        name='chat-messages',
    ),
]
