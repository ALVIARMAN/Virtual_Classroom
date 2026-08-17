from django.contrib.auth import get_user_model
from django.core.mail import send_mail
from django.db import transaction
from rest_framework import generics, status, viewsets
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from common.permissions import IsOrgAdmin, IsSuperAdmin
from common.scoping import scope_organizations
from organizations.models import AcademicSession, Department, Organization, OrganizationInvite
from organizations.serializers import (
    AcademicSessionSerializer,
    DepartmentSerializer,
    InviteSerializer,
    OrganizationRegisterSerializer,
    OrganizationSerializer,
)

User = get_user_model()


class OrganizationRegisterView(APIView):
    permission_classes = [IsAuthenticated]

    @transaction.atomic
    def post(self, request):
        serializer = OrganizationRegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        domain = serializer.validated_data['domain'].lower().strip()
        if Organization.objects.filter(domain=domain).exists():
            return Response(
                {'detail': 'Domain already registered.'},
                status=status.HTTP_400_BAD_REQUEST,
            )
        org = Organization.objects.create(
            name=serializer.validated_data['name'],
            domain=domain,
            logo_url=serializer.validated_data.get('logo_url', ''),
        )
        user = request.user
        user.organization = org
        user.role = User.Role.ORG_ADMIN
        user.save(update_fields=['organization', 'role'])
        return Response(OrganizationSerializer(org).data, status=status.HTTP_201_CREATED)


class OrganizationInviteView(APIView):
    permission_classes = [IsAuthenticated, IsOrgAdmin]

    def post(self, request):
        if not request.user.organization_id:
            return Response(
                {'detail': 'No organization associated.'},
                status=status.HTTP_400_BAD_REQUEST,
            )
        serializer = InviteSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        invite, _ = OrganizationInvite.objects.update_or_create(
            organization=request.user.organization,
            email=serializer.validated_data['email'].lower(),
            defaults={
                'role': serializer.validated_data['role'],
                'invited_by': request.user,
                'accepted': False,
            },
        )
        send_mail(
            subject=f'Invitation to {request.user.organization.name}',
            message=f'You have been invited to join {request.user.organization.name}.',
            from_email=None,
            recipient_list=[invite.email],
            fail_silently=True,
        )
        return Response({'detail': 'Invitation sent.', 'email': invite.email})


class OrganizationAdminCreateView(APIView):
    permission_classes = [IsAuthenticated, IsSuperAdmin]

    def post(self, request):
        serializer = OrganizationRegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        domain = serializer.validated_data['domain'].lower().strip()
        org = Organization.objects.create(
            name=serializer.validated_data['name'],
            domain=domain,
            logo_url=serializer.validated_data.get('logo_url', ''),
        )
        return Response(OrganizationSerializer(org).data, status=status.HTTP_201_CREATED)


class DepartmentViewSet(viewsets.ModelViewSet):
    serializer_class = DepartmentSerializer

    def get_permissions(self):
        if self.action in ['create', 'update', 'partial_update', 'destroy']:
            return [IsAuthenticated(), IsOrgAdmin()]
        return [IsAuthenticated()]

    def get_queryset(self):
        org_id = self.kwargs.get('organization_pk')
        qs = scope_organizations(self.request.user).filter(pk=org_id)
        if not qs.exists():
            from rest_framework.exceptions import NotFound
            raise NotFound()
        return Department.objects.filter(organization_id=org_id)

    def perform_create(self, serializer):
        org_id = self.kwargs['organization_pk']
        if not scope_organizations(self.request.user).filter(pk=org_id).exists():
            from rest_framework.exceptions import NotFound
            raise NotFound()
        serializer.save(organization_id=org_id)


class AcademicSessionViewSet(viewsets.ModelViewSet):
    serializer_class = AcademicSessionSerializer

    def get_permissions(self):
        if self.action in ['create', 'update', 'partial_update', 'destroy']:
            return [IsAuthenticated(), IsOrgAdmin()]
        return [IsAuthenticated()]

    def get_queryset(self):
        org_id = self.kwargs.get('organization_pk')
        if not scope_organizations(self.request.user).filter(pk=org_id).exists():
            from rest_framework.exceptions import NotFound
            raise NotFound()
        return AcademicSession.objects.filter(organization_id=org_id)

    def perform_create(self, serializer):
        org_id = self.kwargs['organization_pk']
        serializer.save(organization_id=org_id)
