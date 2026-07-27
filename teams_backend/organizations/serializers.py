from django.contrib.auth import get_user_model
from rest_framework import serializers

from organizations.models import AcademicSession, Department, Organization, OrganizationInvite

User = get_user_model()


class OrganizationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Organization
        fields = ('id', 'name', 'domain', 'logo_url', 'is_active', 'created_at')
        read_only_fields = ('id', 'is_active', 'created_at')


class OrganizationRegisterSerializer(serializers.Serializer):
    name = serializers.CharField(max_length=255)
    domain = serializers.CharField(max_length=100)
    logo_url = serializers.URLField(required=False, allow_blank=True, default='')


class DepartmentSerializer(serializers.ModelSerializer):
    class Meta:
        model = Department
        fields = ('id', 'organization', 'name', 'created_at')
        read_only_fields = ('id', 'organization', 'created_at')


class AcademicSessionSerializer(serializers.ModelSerializer):
    class Meta:
        model = AcademicSession
        fields = ('id', 'organization', 'name', 'start_date', 'end_date', 'created_at')
        read_only_fields = ('id', 'organization', 'created_at')


class InviteSerializer(serializers.Serializer):
    email = serializers.EmailField()
    role = serializers.ChoiceField(choices=[User.Role.TEACHER, User.Role.STUDENT])
