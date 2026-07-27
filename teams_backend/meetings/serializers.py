from rest_framework import serializers
from .models import Meeting, MeetingParticipant
from .utils import generate_livekit_token

class MeetingSerializer(serializers.ModelSerializer):
    token = serializers.SerializerMethodField()

    class Meta:
        model = Meeting
        fields = ['id', 'room_name', 'type', 'status', 'classroom', 'organization', 'created_by', 'start_time', 'end_time', 'token']
        read_only_fields = ['created_by', 'room_name', 'token']

    def get_token(self, obj):
        user = self.context['request'].user
        return generate_livekit_token(user.id, f"{user.first_name} {user.last_name}", obj.room_name)

class MeetingParticipantSerializer(serializers.ModelSerializer):
    class Meta:
        model = MeetingParticipant
        fields = ['id', 'meeting', 'user', 'joined_at', 'left_at']
        read_only_fields = ['joined_at']
