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

  Future<void> createPost(String content) async {
    final title = content.length > 60 ? '${content.substring(0, 60)}...' : content;
    await ref.read(activityRepositoryProvider).createAnnouncement(
          classroomId: arg,
          title: title,
          content: content,
        );
    await refresh();
  }

  Future<void> comment(Post post, String content) async {
    await ref.read(activityRepositoryProvider).commentAnnouncement(
          announcementId: post.id,
          content: content,
        );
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
