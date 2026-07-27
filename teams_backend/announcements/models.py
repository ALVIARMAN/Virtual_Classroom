from django.conf import settings
from django.db import models

from common.models import TimestampedModel


class Announcement(TimestampedModel):
    classroom = models.ForeignKey(
        'classrooms.Classroom',
        on_delete=models.CASCADE,
        related_name='announcements',
    )
    author = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='announcements',
    )
    title = models.CharField(max_length=255, blank=True, default='')
    subheading = models.CharField(max_length=255, blank=True, default='')
    content = models.TextField()
    banner_color = models.CharField(max_length=20, blank=True, default='#5A61C6')
    banner_image = models.FileField(upload_to='announcements/banners/', null=True, blank=True)
    scheduled_for = models.DateTimeField(null=True, blank=True)
    is_published = models.BooleanField(default=True)
    pin_status = models.BooleanField(default=False)

    class Meta:
        indexes = [
            models.Index(fields=['classroom', '-pin_status', '-created_at']),
        ]

    def __str__(self):
        return self.title


def announcement_attachment_upload_path(instance, filename):
    return f'announcements/announcement_{instance.announcement_id}/{filename}'


class AnnouncementAttachment(models.Model):
    announcement = models.ForeignKey(
        Announcement,
        on_delete=models.CASCADE,
        related_name='attachments',
    )
    file = models.FileField(upload_to=announcement_attachment_upload_path)
    file_name = models.CharField(max_length=255)
    file_size = models.IntegerField(default=0)
    uploaded_at = models.DateTimeField(auto_now_add=True)

    @property
    def file_url(self):
        return self.file.url if self.file else ''

    def __str__(self):
        return self.file_name


class Comment(TimestampedModel):
    announcement = models.ForeignKey(
        Announcement,
        on_delete=models.CASCADE,
        related_name='comments',
    )
    author = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='announcement_comments',
    )
    content = models.TextField()
    parent = models.ForeignKey(
        'self',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='replies',
    )

    def __str__(self):
        return f'Comment by {self.author.email}'


def comment_attachment_upload_path(instance, filename):
    return f'announcements/comment_{instance.comment_id}/{filename}'


class CommentAttachment(models.Model):
    comment = models.ForeignKey(
        Comment,
        on_delete=models.CASCADE,
        related_name='attachments',
    )
    file = models.FileField(upload_to=comment_attachment_upload_path)
    file_name = models.CharField(max_length=255)
    file_size = models.IntegerField(default=0)
    uploaded_at = models.DateTimeField(auto_now_add=True)

    @property
    def file_url(self):
        return self.file.url if self.file else ''

    def __str__(self):
        return self.file_name


class Reaction(models.Model):
    class ReactionType(models.TextChoices):
        LIKE = 'LIKE', 'Like'
        CELEBRATE = 'CELEBRATE', 'Celebrate'
        LOVE = 'LOVE', 'Love'
        CLAP = 'CLAP', 'Clap'

    announcement = models.ForeignKey(
        Announcement,
        on_delete=models.CASCADE,
        related_name='reactions',
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='announcement_reactions',
    )
    reaction_type = models.CharField(max_length=20, choices=ReactionType.choices)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('announcement', 'user')
