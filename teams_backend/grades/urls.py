from django.urls import path

from grades.views import (
    ClassroomGradeDashboardView,
    ClassroomGradeStatsView,
    ClassroomGradesExportView,
    ClassroomStudentGradeTrendView,
    StudentGradeTrendView,
)

urlpatterns = [
    path(
        'classrooms/<int:pk>/grades/stats/',
        ClassroomGradeStatsView.as_view(),
        name='classroom-grade-stats',
    ),
    path(
        'classrooms/<int:pk>/grades/dashboard/',
        ClassroomGradeDashboardView.as_view(),
        name='classroom-grade-dashboard',
    ),
    path(
        'classrooms/<int:pk>/grades/my-trend/',
        ClassroomStudentGradeTrendView.as_view(),
        name='classroom-grade-trend',
    ),
    path(
        'classrooms/<int:pk>/grades/export/',
        ClassroomGradesExportView.as_view(),
        name='classroom-grades-export',
    ),
    path('users/me/grades/trend/', StudentGradeTrendView.as_view(), name='grade-trend'),
]
