from rest_framework import serializers

from classrooms.models import Classroom
from enrollments.models import Enrollment
from enrollments.serializers import EnrollmentSerializer


class ClassroomSerializer(serializers.ModelSerializer):
    created_by_name = serializers.CharField(source='created_by.full_name', read_only=True)
    organization_name = serializers.CharField(source='organization.name', read_only=True)
    my_enrollment_status = serializers.SerializerMethodField()
    logo_url = serializers.SerializerMethodField()

    class Meta:
        model = Classroom
        fields = (
            'id',
            'name',
            'code',
            'status',
            'requires_approval',
            'video_link',
            'logo',
            'logo_url',
            'created_by',
            'created_by_name',
            'organization',
            'organization_name',
            'department',
            'academic_session',
            'my_enrollment_status',
            'created_at',
        )
        read_only_fields = ('id', 'code', 'created_by', 'created_at', 'logo_url')

    def get_my_enrollment_status(self, obj):
        request = self.context.get('request')
        if not request or not request.user.is_authenticated:
            return None
        enrollment = Enrollment.objects.filter(classroom=obj, user=request.user).first()
        return enrollment.status if enrollment else None

    def get_logo_url(self, obj):
        if obj.logo:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(obj.logo.url)
            return obj.logo.url
        return obj.logo_url


class ClassroomUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Classroom
        fields = (
            'id',
            'name',
            'requires_approval',
            'video_link',
            'status',
            'logo',
        )
        read_only_fields = ('id',)


class ClassroomCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Classroom
        fields = (
            'name',
            'requires_approval',
            'video_link',
            'logo',
            'organization',
            'department',
            'academic_session',
        )

    def create(self, validated_data):
        user = self.context['request'].user
        if user.organization_id and 'organization' not in validated_data:
            validated_data['organization'] = user.organization
        validated_data['created_by'] = user
        return super().create(validated_data)


class JoinClassroomSerializer(serializers.Serializer):
    code = serializers.CharField(max_length=10)


class EnrollmentActionSerializer(serializers.Serializer):
    action = serializers.ChoiceField(choices=['approve', 'reject'])
