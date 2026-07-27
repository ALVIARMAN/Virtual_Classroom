from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.urls import include, path

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/v1/', include('accounts.urls')),
    path('api/v1/', include('organizations.urls')),
    path('api/v1/', include('classrooms.urls')),
    path('api/v1/', include('announcements.urls')),
    path('api/v1/', include('assignments.urls')),
    path('api/v1/', include('submissions.urls')),
    path('api/v1/', include('grades.urls')),
    path('api/v1/', include('resources.urls')),
    path('api/v1/', include('chat.urls')),
    path('api/v1/', include('notifications.urls')),
    path('api/v1/meetings/', include('meetings.urls')),
    path('api/v1/', include('calendar_app.urls')),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
