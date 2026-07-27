from rest_framework import serializers

from announcements.models import (
    Announcement,
    Comment,
    Reaction,
    AnnouncementAttachment,
    CommentAttachment,
)


class AnnouncementAttachmentSerializer(serializers.ModelSerializer):
    class Meta:
        model = AnnouncementAttachment
        fields = ('id', 'file_name', 'file_size', 'file_url', 'uploaded_at')


class CommentAttachmentSerializer(serializers.ModelSerializer):
    class Meta:
        model = CommentAttachment
        fields = ('id', 'file_name', 'file_size', 'file_url', 'uploaded_at')


class AnnouncementSerializer(serializers.ModelSerializer):
    author_name = serializers.CharField(source='author.full_name', read_only=True)
    reaction_count = serializers.SerializerMethodField()
    comment_count = serializers.SerializerMethodField()
    classroom_id = serializers.IntegerField(write_only=True, required=False)
    comments = serializers.SerializerMethodField()
    attachments = AnnouncementAttachmentSerializer(many=True, read_only=True)

    class Meta:
        model = Announcement
        fields = (
            'id',
            'classroom',
            'classroom_id',
            'author',
            'author_name',
            'title',
            'subheading',
            'content',
            'banner_color',
            'banner_image',
            'scheduled_for',
            'is_published',
            'pin_status',
            'reaction_count',
            'comment_count',
            'comments',
            'attachments',
            'created_at',
        )
        read_only_fields = ('id', 'author', 'classroom', 'is_published', 'created_at', 'comments', 'attachments')

    def get_reaction_count(self, obj):
        return obj.reactions.count()

    def get_comment_count(self, obj):
        return obj.comments.count()

    def get_comments(self, obj):
        return CommentSerializer(obj.comments.all().order_by('created_at'), many=True).data


class CommentSerializer(serializers.ModelSerializer):
    author_name = serializers.CharField(source='author.full_name', read_only=True)
    attachments = CommentAttachmentSerializer(many=True, read_only=True)

    class Meta:
        model = Comment
        fields = (
            'id',
            'announcement',
            'author',
            'author_name',
            'content',
            'parent',
            'attachments',
            'created_at',
        )
        read_only_fields = ('id', 'announcement', 'author', 'created_at', 'attachments')


class ReactionSerializer(serializers.ModelSerializer):
    class Meta:
        model = Reaction
        fields = ('id', 'announcement', 'user', 'reaction_type', 'created_at')
        read_only_fields = ('id', 'user', 'created_at')
