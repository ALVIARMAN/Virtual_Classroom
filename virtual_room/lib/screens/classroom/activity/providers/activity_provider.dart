import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/post.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../repositories/activity_repository.dart';

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  return ActivityRepository(ref.watch(apiServiceProvider));
});

class ActivityFeedNotifier extends FamilyAsyncNotifier<List<Post>, String> {
  @override
  Future<List<Post>> build(String classId) async {
    return ref.read(activityRepositoryProvider).getAnnouncements(classId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }

  Future<void> createPost(
    String content, {
    List<PlatformFile> files = const [],
    String title = '',
    String subheading = '',
    String bannerColor = '#5A61C6',
    PlatformFile? bannerImage,
  }) async {
    await ref.read(activityRepositoryProvider).createAnnouncement(
          classroomId: arg,
          title: title,
          subheading: subheading,
          content: content,
          bannerColor: bannerColor,
          bannerImage: bannerImage,
          files: files,
        );
    await refresh();
  }

  Future<void> editPost({
    required String announcementId,
    String? title,
    String? subheading,
    String? content,
    String? bannerColor,
    PlatformFile? bannerImage,
    List<PlatformFile> files = const [],
  }) async {
    await ref.read(activityRepositoryProvider).updateAnnouncement(
          announcementId: announcementId,
          title: title,
          subheading: subheading,
          content: content,
          bannerColor: bannerColor,
          bannerImage: bannerImage,
          files: files,
        );
    await refresh();
  }

  Future<void> deletePost(String announcementId) async {
    await ref.read(activityRepositoryProvider).deleteAnnouncement(announcementId);
    await refresh();
  }

  Future<void> comment(Post post, String content, [List<PlatformFile> files = const []]) async {
    await ref.read(activityRepositoryProvider).commentAnnouncement(
          announcementId: post.id,
          content: content,
          files: files,
        );
    await refresh();
  }

  Future<void> editComment(String commentId, String content, [List<PlatformFile> files = const []]) async {
    await ref.read(activityRepositoryProvider).updateComment(
          commentId: commentId,
          content: content,
          files: files,
        );
    await refresh();
  }

  Future<void> deleteComment(String commentId) async {
    await ref.read(activityRepositoryProvider).deleteComment(commentId);
    await refresh();
  }

  Future<void> react(Post post) async {
    await ref.read(activityRepositoryProvider).reactAnnouncement(post.id);
    await refresh();
  }
}

final activityFeedProvider =
    AsyncNotifierProvider.family<ActivityFeedNotifier, List<Post>, String>(
  ActivityFeedNotifier.new,
);
