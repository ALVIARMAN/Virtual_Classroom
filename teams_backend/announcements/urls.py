from django.urls import path

from announcements.views import (
    AnnouncementCreateView,
    ClassroomAnnouncementListCreateView,
    CommentCreateView,
    ReactionView,
    AnnouncementDetailView,
    CommentDetailView,
)

urlpatterns = [
    path(
        'classrooms/<int:pk>/announcements/',
        ClassroomAnnouncementListCreateView.as_view(),
        name='classroom-announcements',
    ),
    path('announcements/', AnnouncementCreateView.as_view(), name='announcement-create'),
    path('announcements/<int:pk>/', AnnouncementDetailView.as_view(), name='announcement-detail'),
    path('announcements/<int:pk>/comments/', CommentCreateView.as_view(), name='announcement-comments'),
    path('comments/<int:pk>/', CommentDetailView.as_view(), name='comment-detail'),
    path('announcements/<int:pk>/react/', ReactionView.as_view(), name='announcement-react'),
]
