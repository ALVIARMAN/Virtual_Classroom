from django.urls import path

from submissions.views import (
    AssignmentMySubmissionView,
    AssignmentSubmissionsListView,
    AssignmentSubmitView,
    GradeSubmissionView,
)

urlpatterns = [
    path('assignments/<int:pk>/submit/', AssignmentSubmitView.as_view(), name='assignment-submit'),
    path(
        'assignments/<int:pk>/my-submission/',
        AssignmentMySubmissionView.as_view(),
        name='assignment-my-submission',
    ),
    path(
        'assignments/<int:pk>/submissions/',
        AssignmentSubmissionsListView.as_view(),
        name='assignment-submissions',
    ),
    path('submissions/<int:pk>/grade/', GradeSubmissionView.as_view(), name='submission-grade'),
]
