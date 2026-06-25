from django.urls import path

from assignments.views import (
    AssignmentAttachmentDestroyView,
    AssignmentAttachmentListCreateView,
    AssignmentCreateView,
    AssignmentDetailView,
    ClassroomAssignmentListView,
)

urlpatterns = [
    path('assignments/', AssignmentCreateView.as_view(), name='assignment-create'),
    path('assignments/<int:pk>/', AssignmentDetailView.as_view(), name='assignment-detail'),
    path(
        'assignments/<int:pk>/attachments/',
        AssignmentAttachmentListCreateView.as_view(),
        name='assignment-attachments',
    ),
    path(
        'assignment-attachments/<int:pk>/',
        AssignmentAttachmentDestroyView.as_view(),
        name='assignment-attachment-destroy',
    ),
    path(
        'classrooms/<int:pk>/assignments/',
        ClassroomAssignmentListView.as_view(),
        name='classroom-assignments',
    ),
]
