from rest_framework import serializers

from enrollments.models import Enrollment


class EnrollmentSerializer(serializers.ModelSerializer):
    user_email = serializers.EmailField(source='user.email', read_only=True)
    user_name = serializers.CharField(source='user.full_name', read_only=True)

    class Meta:
        model = Enrollment
        fields = (
            'id',
            'classroom',
            'user',
            'user_email',
            'user_name',
            'role',
            'status',
            'approved_by',
            'created_at',
        )
        read_only_fields = (
            'id', 'classroom', 'user', 'user_email', 'user_name',
            'role', 'status', 'approved_by', 'created_at',
        )
