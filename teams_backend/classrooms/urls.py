from django.urls import path

from classrooms.views import (
    ClassroomDetailView,
    ClassroomEnrollmentListView,
    ClassroomListCreateView,
    EnrollmentApproveView,
    JoinClassroomView,
)

urlpatterns = [
    path('classrooms/', ClassroomListCreateView.as_view(), name='classroom-list'),
    path('classrooms/join/', JoinClassroomView.as_view(), name='classroom-join'),
    path('classrooms/<int:pk>/', ClassroomDetailView.as_view(), name='classroom-detail'),
    path(
        'classrooms/<int:pk>/enrollments/',
        ClassroomEnrollmentListView.as_view(),
        name='classroom-enrollments',
    ),
    path(
        'classrooms/<int:pk>/enrollments/<int:enrollment_id>/approve/',
        EnrollmentApproveView.as_view(),
        name='enrollment-approve',
    ),
]
