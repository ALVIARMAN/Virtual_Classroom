from django.urls import path

from calendar_app.views import CalendarAggregateView, EventListCreateView

urlpatterns = [
    path('calendar/', CalendarAggregateView.as_view(), name='calendar-aggregate'),
    path('events/', EventListCreateView.as_view(), name='event-list'),
]
