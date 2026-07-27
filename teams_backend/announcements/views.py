from rest_framework import generics, status
from rest_framework.exceptions import PermissionDenied, ValidationError, NotFound
from rest_framework.parsers import FormParser, MultiPartParser, JSONParser
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from announcements.models import (
    Announcement,
    Comment,
    Reaction,
    AnnouncementAttachment,
    CommentAttachment,
)
from announcements.serializers import (
    AnnouncementSerializer,
    CommentSerializer,
    ReactionSerializer,
)
from common.scoping import get_classroom_or_404, is_classroom_teacher
from enrollments.models import Enrollment
from notifications.services import (
    notify_new_announcement,
    notify_new_comment,
)


def _handle_announcement_attachments(announcement, request):
    files = request.FILES.getlist('files') or (
        [request.FILES['file']] if request.FILES.get('file') else []
    )
    for f in files:
        AnnouncementAttachment.objects.create(
            announcement=announcement,
            file=f,
            file_name=f.name,
            file_size=f.size,
        )


def _handle_comment_attachments(comment, request):
    files = request.FILES.getlist('files') or (
        [request.FILES['file']] if request.FILES.get('file') else []
    )
    for f in files:
        CommentAttachment.objects.create(
            comment=comment,
            file=f,
            file_name=f.name,
            file_size=f.size,
        )


class ClassroomAnnouncementListCreateView(generics.ListCreateAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = AnnouncementSerializer
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def get_queryset(self):
        classroom = get_classroom_or_404(self.request.user, self.kwargs['pk'])
        return Announcement.objects.filter(
            classroom=classroom,
            is_published=True,
        ).select_related('author').prefetch_related('attachments', 'comments__author', 'comments__attachments').order_by('-created_at')

    def perform_create(self, serializer):
        classroom = get_classroom_or_404(self.request.user, self.kwargs['pk'])
        if not self._can_post(classroom):
            raise PermissionDenied('You must be enrolled in this class to post.')
        announcement = serializer.save(classroom=classroom, author=self.request.user)
        _handle_announcement_attachments(announcement, self.request)

        if announcement.is_published:
            notify_new_announcement(announcement)

    def _can_post(self, classroom):
        if classroom.created_by_id == self.request.user.id:
            return True
        return Enrollment.objects.filter(
            classroom=classroom,
            user=self.request.user,
            status=Enrollment.Status.APPROVED,
        ).exists()

    def _ensure_teacher(self, classroom):
        is_teacher = (
            classroom.created_by_id == self.request.user.id
            or Enrollment.objects.filter(
                classroom=classroom,
                user=self.request.user,
                role=Enrollment.Role.TEACHER,
                status=Enrollment.Status.APPROVED,
            ).exists()
        )
        if not is_teacher:
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied()


class AnnouncementCreateView(generics.CreateAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = AnnouncementSerializer
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def perform_create(self, serializer):
        classroom_id = serializer.validated_data.pop('classroom_id', None)
        if classroom_id is None:
            raise ValidationError({'classroom_id': 'This field is required.'})
        classroom = get_classroom_or_404(self.request.user, classroom_id)
        if not self._can_post(classroom):
            raise PermissionDenied('You must be enrolled in this class to post.')
        announcement = serializer.save(classroom=classroom, author=self.request.user)
        _handle_announcement_attachments(announcement, self.request)

        if announcement.is_published:
            notify_new_announcement(announcement)

    def _can_post(self, classroom):
        if classroom.created_by_id == self.request.user.id:
            return True
        return Enrollment.objects.filter(
            classroom=classroom,
            user=self.request.user,
            status=Enrollment.Status.APPROVED,
        ).exists()


class CommentCreateView(generics.CreateAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = CommentSerializer
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def perform_create(self, serializer):
        announcement = Announcement.objects.select_related('classroom').filter(
            pk=self.kwargs['pk'],
        ).first()
        if announcement is None:
            from rest_framework.exceptions import NotFound
            raise NotFound()
        get_classroom_or_404(self.request.user, announcement.classroom_id)
        comment = serializer.save(announcement=announcement, author=self.request.user)
        _handle_comment_attachments(comment, self.request)

        notify_new_comment(comment)


class ReactionView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        announcement = Announcement.objects.select_related('classroom').filter(pk=pk).first()
        if announcement is None:
            from rest_framework.exceptions import NotFound
            raise NotFound()
        get_classroom_or_404(request.user, announcement.classroom_id)

        reaction_type = request.data.get('reaction_type', Reaction.ReactionType.LIKE)
        reaction, created = Reaction.objects.update_or_create(
            announcement=announcement,
            user=request.user,
            defaults={'reaction_type': reaction_type},
        )
        return Response(ReactionSerializer(reaction).data, status=status.HTTP_200_OK)

    def delete(self, request, pk):
        Reaction.objects.filter(announcement_id=pk, user=request.user).delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class AnnouncementDetailView(generics.RetrieveUpdateDestroyAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = AnnouncementSerializer
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def get_object(self):
        announcement = Announcement.objects.filter(pk=self.kwargs['pk']).first()
        if not announcement:
            raise NotFound()
        get_classroom_or_404(self.request.user, announcement.classroom_id)
        return announcement

    def perform_update(self, serializer):
        obj = self.get_object()
        if obj.author_id != self.request.user.id and not is_classroom_teacher(self.request.user, obj.classroom):
            raise PermissionDenied("You cannot edit this announcement.")
        announcement = serializer.save()
        _handle_announcement_attachments(announcement, self.request)

    def perform_destroy(self, instance):
        if instance.author_id != self.request.user.id and not is_classroom_teacher(self.request.user, instance.classroom):
            raise PermissionDenied("You cannot delete this announcement.")
        instance.delete()


class CommentDetailView(generics.RetrieveUpdateDestroyAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = CommentSerializer
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def get_object(self):
        comment = Comment.objects.filter(pk=self.kwargs['pk']).first()
        if not comment:
            raise NotFound()
        get_classroom_or_404(self.request.user, comment.announcement.classroom_id)
        return comment

    def perform_update(self, serializer):
        obj = self.get_object()
        if obj.author_id != self.request.user.id:
            raise PermissionDenied("You cannot edit this comment.")
        comment = serializer.save()
        _handle_comment_attachments(comment, self.request)

    def perform_destroy(self, instance):
        if instance.author_id != self.request.user.id and not is_classroom_teacher(self.request.user, instance.announcement.classroom):
            raise PermissionDenied("You cannot delete this comment.")
        instance.delete()
