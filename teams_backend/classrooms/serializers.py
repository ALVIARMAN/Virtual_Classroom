from rest_framework import serializers

from classrooms.models import Classroom
from enrollments.models import Enrollment
from enrollments.serializers import EnrollmentSerializer


class ClassroomSerializer(serializers.ModelSerializer):
    created_by_name = serializers.CharField(source='created_by.full_name', read_only=True)

    class Meta:
        model = Classroom
        fields = (
            'id',
            'name',
            'description',
            'code',
            'status',
            'requires_approval',
            'video_link',
            'created_by',
            'created_by_name',
            'organization',
            'department',
            'academic_session',
            'created_at',
        )
        read_only_fields = ('id', 'code', 'created_by', 'created_at')


class ClassroomUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Classroom
        fields = (
            'name',
            'description',
            'requires_approval',
            'video_link',
            'status',
        )


class ClassroomCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Classroom
        fields = (
            'name',
            'description',
            'requires_approval',
            'video_link',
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
