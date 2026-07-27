from rest_framework import serializers

from assignments.models import Assignment, AssignmentAttachment
from resources.models import validate_upload_extension


class AssignmentAttachmentSerializer(serializers.ModelSerializer):
    file_url = serializers.ReadOnlyField()

    class Meta:
        model = AssignmentAttachment
        fields = ('id', 'file', 'file_url', 'file_name', 'file_size', 'uploaded_at')
        read_only_fields = ('id', 'file_url', 'file_name', 'file_size', 'uploaded_at')


class AssignmentUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Assignment
        fields = (
            'title',
            'description',
            'max_points',
            'deadline',
            'scheduled_for',
            'status',
        )


class AssignmentSerializer(serializers.ModelSerializer):
    author_name = serializers.CharField(source='author.full_name', read_only=True)
    classroom_id = serializers.IntegerField(write_only=True, required=False)
    attachments = AssignmentAttachmentSerializer(many=True, read_only=True)

    class Meta:
        model = Assignment
        fields = (
            'id',
            'classroom',
            'classroom_id',
            'author',
            'author_name',
            'title',
            'description',
            'max_points',
            'deadline',
            'scheduled_for',
            'status',
            'attachments',
            'created_at',
        )
        read_only_fields = ('id', 'author', 'classroom', 'created_at')
