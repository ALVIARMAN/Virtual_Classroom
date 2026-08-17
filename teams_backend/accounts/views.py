from django.contrib.auth import get_user_model
from django.db.models import Q
from rest_framework import generics, status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView

from accounts.serializers import (
    EmailTokenObtainPairSerializer,
    JoinOrganizationSerializer,
    RegisterSerializer,
    UserProfileUpdateSerializer,
    UserSerializer,
)
from accounts.supabase_auth import verify_supabase_token
from organizations.models import Organization

User = get_user_model()


class RegisterView(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = RegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        refresh = RefreshToken.for_user(user)
        return Response(
            {
                'access': str(refresh.access_token),
                'refresh': str(refresh),
                'user': UserSerializer(user).data,
            },
            status=status.HTTP_201_CREATED,
        )


class LogoutView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        refresh_token = request.data.get('refresh')
        if refresh_token:
            try:
                token = RefreshToken(refresh_token)
                token.blacklist()
            except Exception:
                pass
        return Response(status=status.HTTP_204_NO_CONTENT)


class MeView(generics.RetrieveUpdateAPIView):
    permission_classes = [IsAuthenticated]

    def get_serializer_class(self):
        if self.request.method in ('PUT', 'PATCH'):
            return UserProfileUpdateSerializer
        return UserSerializer

    def get_object(self):
        return self.request.user


class JoinOrganizationView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        serializer = JoinOrganizationSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        domain = serializer.validated_data['domain'].lower().strip()
        org = Organization.objects.filter(domain=domain, is_active=True).first()
        if org is None:
            return Response(
                {'detail': 'Organization not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )
        user = request.user
        user.organization = org
        if user.role == User.Role.STUDENT:
            pass
        elif user.role == User.Role.TEACHER:
            pass
        user.save(update_fields=['organization'])
        return Response(UserSerializer(user).data)


class LoginView(TokenObtainPairView):
    permission_classes = [AllowAny]
    serializer_class = EmailTokenObtainPairSerializer

    def post(self, request, *args, **kwargs):
        response = super().post(request, *args, **kwargs)
        if response.status_code == 200:
            email = request.data.get('email')
            user = User.objects.filter(email__iexact=email).first()
            if user:
                response.data['user'] = UserSerializer(user).data
        return response


class RefreshView(TokenRefreshView):
    permission_classes = [AllowAny]


class UserSearchView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        query = request.query_params.get('q', '').strip()
        # Changed to search all active users as requested
        qs = User.objects.filter(is_active=True).exclude(pk=request.user.pk).order_by('first_name', 'last_name')
        if query:
            qs = qs.filter(
                Q(first_name__icontains=query)
                | Q(last_name__icontains=query)
                | Q(email__icontains=query)
                | Q(username__icontains=query),
            )
        users = qs[:30]
        return Response(UserSerializer(users, many=True).data)


class OrganizationMembersView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        if not request.user.organization_id:
            return Response([])
        users = User.objects.filter(
            organization_id=request.user.organization_id,
            is_active=True
        ).order_by('role', 'first_name')
        return Response(UserSerializer(users, many=True).data)


class SupabaseGoogleLoginView(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        token = request.data.get('access_token')
        if not token:
            return Response(
                {'detail': 'Access token is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            payload = verify_supabase_token(token)
            email = payload.get('email')
            if not email:
                return Response(
                    {'detail': 'Token payload missing email.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            # Find or create user
            user, created = User.objects.get_or_create(
                email=email,
                defaults={
                    'username': email.split('@')[0],
                    'first_name': payload.get('user_metadata', {}).get('full_name', ''),
                }
            )

            # Return Django standard JWTs
            refresh = RefreshToken.for_user(user)
            return Response({
                'access': str(refresh.access_token),
                'refresh': str(refresh),
                'user': UserSerializer(user).data,
                'created': created
            })

        except Exception as e:
            import traceback
            # Log the specific error to the console (visible in Render logs)
            print(f"Supabase Login Error: {str(e)}")
            traceback.print_exc()
            
            return Response(
                {'detail': str(e)},
                status=status.HTTP_401_UNAUTHORIZED,
            )
