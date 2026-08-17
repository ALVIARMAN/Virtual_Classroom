from rest_framework import serializers

from enrollments.models import Enrollment


class EnrollmentSerializer(serializers.ModelSerializer):
    user_email = serializers.EmailField(source='user.email', read_only=True)
    user_name = serializers.CharField(source='user.full_name', read_only=True)
    user_avatar_url = serializers.SerializerMethodField()

    class Meta:
        model = Enrollment
        fields = (
            'id',
            'classroom',
            'user',
            'user_email',
            'user_name',
            'user_avatar_url',
            'role',
            'status',
            'approved_by',
            'created_at',
        )
        read_only_fields = (
            'id', 'classroom', 'user', 'user_email', 'user_name',
            'role', 'status', 'approved_by', 'created_at', 'user_avatar_url',
        )

    def get_user_avatar_url(self, obj):
        if obj.user.avatar:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(obj.user.avatar.url)
            return obj.user.avatar.url
        return obj.user.avatar_url
