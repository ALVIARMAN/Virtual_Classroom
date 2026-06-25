from rest_framework import serializers

from announcements.models import Announcement, Comment, Reaction


class AnnouncementSerializer(serializers.ModelSerializer):
    author_name = serializers.CharField(source='author.full_name', read_only=True)
    reaction_count = serializers.SerializerMethodField()
    comment_count = serializers.SerializerMethodField()
    classroom_id = serializers.IntegerField(write_only=True, required=False)

    class Meta:
        model = Announcement
        fields = (
            'id',
            'classroom',
            'classroom_id',
            'author',
            'author_name',
            'title',
            'content',
            'scheduled_for',
            'is_published',
            'pin_status',
            'reaction_count',
            'comment_count',
            'created_at',
        )
        read_only_fields = ('id', 'author', 'classroom', 'is_published', 'created_at')

    def get_reaction_count(self, obj):
        return obj.reactions.count()

    def get_comment_count(self, obj):
        return obj.comments.count()


class CommentSerializer(serializers.ModelSerializer):
    author_name = serializers.CharField(source='author.full_name', read_only=True)

    class Meta:
        model = Comment
        fields = (
            'id',
            'announcement',
            'author',
            'author_name',
            'content',
            'parent',
            'created_at',
        )
        read_only_fields = ('id', 'announcement', 'author', 'created_at')


class ReactionSerializer(serializers.ModelSerializer):
    class Meta:
        model = Reaction
        fields = ('id', 'announcement', 'user', 'reaction_type', 'created_at')
        read_only_fields = ('id', 'user', 'created_at')
