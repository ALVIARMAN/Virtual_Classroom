from django.urls import path

from chat.views import (
    ConversationListCreateView,
    ConversationDetailView,
    ConversationMemberView,
    ConversationMessageListCreateView,
    MessageUpdateDeleteView,
    MessageReactionToggleView,
)

urlpatterns = [
    path('chat/conversations/', ConversationListCreateView.as_view(), name='chat-conversations'),
    path('chat/conversations/<int:pk>/', ConversationDetailView.as_view(), name='conversation-detail'),
    path('chat/conversations/<int:pk>/members/', ConversationMemberView.as_view(), name='conversation-members'),
    path('chat/conversations/<int:pk>/members/<int:user_pk>/', ConversationMemberView.as_view(), name='conversation-member-detail'),
    path(
        'chat/conversations/<int:pk>/messages/',
        ConversationMessageListCreateView.as_view(),
        name='chat-messages',
    ),
    path('chat/messages/<int:pk>/', MessageUpdateDeleteView.as_view(), name='message-detail'),
    path('chat/messages/<int:pk>/react/', MessageReactionToggleView.as_view(), name='message-react'),
]
