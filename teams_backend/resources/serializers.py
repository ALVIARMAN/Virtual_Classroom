from rest_framework import serializers

from resources.models import Resource, validate_upload_extension


class ResourceSerializer(serializers.ModelSerializer):
    file_url = serializers.ReadOnlyField()

    class Meta:
        model = Resource
        fields = (
            'id',
            'classroom',
            'name',
            'type',
            'category',
            'parent',
            'file',
            'file_url',
            'link_url',
            'created_by',
            'created_at',
        )
        read_only_fields = ('id', 'classroom', 'created_by', 'created_at', 'file_url')

    def validate(self, attrs):
        if attrs.get('type') == Resource.ResourceType.FILE:
            file = attrs.get('file') or (self.instance.file if self.instance else None)
            if file:
                validate_upload_extension(file.name)
        return attrs
