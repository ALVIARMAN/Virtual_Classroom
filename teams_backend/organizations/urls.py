from django.urls import include, path
from rest_framework.routers import DefaultRouter

from organizations.views import (
    AcademicSessionViewSet,
    DepartmentViewSet,
    OrganizationAdminCreateView,
    OrganizationInviteView,
    OrganizationRegisterView,
)

router = DefaultRouter()
router.register(
    r'organizations/(?P<organization_pk>\d+)/departments',
    DepartmentViewSet,
    basename='department',
)
router.register(
    r'organizations/(?P<organization_pk>\d+)/academic-sessions',
    AcademicSessionViewSet,
    basename='academic-session',
)

urlpatterns = [
    path('organizations/register/', OrganizationRegisterView.as_view(), name='org-register'),
    path('organizations/invite/', OrganizationInviteView.as_view(), name='org-invite'),
    path('organizations/', OrganizationAdminCreateView.as_view(), name='org-admin-create'),
    path('', include(router.urls)),
]
