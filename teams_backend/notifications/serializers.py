from rest_framework import serializers

from notifications.models import Notification, FCMDevice


class NotificationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Notification
        fields = (
            'id',
            'title',
            'body',
            'type',
            'relative_link',
            'is_read',
            'created_at',
        )
        read_only_fields = fields


class FCMDeviceSerializer(serializers.ModelSerializer):
    class Meta:
        model = FCMDevice
        fields = ('registration_id', 'device_id', 'device_type', 'active')

    def create(self, validated_data):
        user = self.context['request'].user
        registration_id = validated_data['registration_id']
        device, created = FCMDevice.objects.update_or_create(
            registration_id=registration_id,
            defaults={
                'user': user,
                'device_id': validated_data.get('device_id'),
                'device_type': validated_data.get('device_type', 'android'),
                'active': True,
            }
        )
        return device
