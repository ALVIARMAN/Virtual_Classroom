from django.urls import path

from accounts.views import (
    JoinOrganizationView,
    LoginView,
    LogoutView,
    MeView,
    OrganizationMembersView,
    RefreshView,
    RegisterView,
    SupabaseGoogleLoginView,
    UserSearchView,
)

urlpatterns = [
    path('auth/register/', RegisterView.as_view(), name='auth-register'),
    path('auth/login/', LoginView.as_view(), name='auth-login'),
    path('auth/refresh/', RefreshView.as_view(), name='auth-refresh'),
    path('auth/logout/', LogoutView.as_view(), name='auth-logout'),
    path('auth/google-supabase/', SupabaseGoogleLoginView.as_view(), name='auth-google-supabase'),
    path('users/search/', UserSearchView.as_view(), name='users-search'),
    path('organizations/members/', OrganizationMembersView.as_view(), name='org-members'),
    path('users/me/', MeView.as_view(), name='users-me'),
    path('users/me/join-organization/', JoinOrganizationView.as_view(), name='join-organization'),
]
