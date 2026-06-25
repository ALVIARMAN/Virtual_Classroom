from django.urls import path

from resources.views import ClassroomResourceListCreateView, ResourceDestroyView

urlpatterns = [
    path(
        'classrooms/<int:pk>/resources/',
        ClassroomResourceListCreateView.as_view(),
        name='classroom-resources',
    ),
    path('resources/<int:pk>/', ResourceDestroyView.as_view(), name='resource-destroy'),
]
