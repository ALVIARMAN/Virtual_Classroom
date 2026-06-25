from rest_framework import serializers

from calendar_app.models import Event


class EventSerializer(serializers.ModelSerializer):
    class Meta:
        model = Event
        fields = (
            'id',
            'title',
            'description',
            'start_at',
            'end_at',
            'event_type',
            'classroom',
            'organization',
            'created_by',
            'video_link',
            'created_at',
        )
        read_only_fields = ('id', 'created_by', 'created_at')
