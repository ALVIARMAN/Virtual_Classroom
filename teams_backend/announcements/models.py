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
    title = models.CharField(max_length=255)
    content = models.TextField()
    scheduled_for = models.DateTimeField(null=True, blank=True)
    is_published = models.BooleanField(default=True)
    pin_status = models.BooleanField(default=False)

    class Meta:
        indexes = [
            models.Index(fields=['classroom', '-pin_status', '-created_at']),
        ]

    def __str__(self):
        return self.title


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
