import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/classroom_session_provider.dart';
import '../../shared/widgets/classroom_empty_state.dart';
import '../../shared/widgets/classroom_error_view.dart';
import '../../shared/widgets/classroom_loading_skeleton.dart';
import '../providers/activity_provider.dart';
import '../widgets/activity_post_card.dart';
import '../widgets/announcement_composer.dart';

class ActivityFeedScreen extends ConsumerStatefulWidget {
  const ActivityFeedScreen({super.key, required this.classId});

  final String classId;

  @override
  ConsumerState<ActivityFeedScreen> createState() => _ActivityFeedScreenState();
}

class _ActivityFeedScreenState extends ConsumerState<ActivityFeedScreen> {
  Future<String?> _textDialog(String title, String hint) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text), child: const Text('Save')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(classroomSessionProvider(widget.classId));
    final feed = ref.watch(activityFeedProvider(widget.classId));

    return session.when(
      loading: () => const ClassroomLoadingSkeleton(),
      error: (e, _) => ClassroomErrorView(
        error: e,
        onRetry: () => ref.invalidate(classroomSessionProvider(widget.classId)),
      ),
      data: (sessionData) => feed.when(
        loading: () => const ClassroomLoadingSkeleton(),
        error: (e, _) => ClassroomErrorView(
          error: e,
          onRetry: () => ref.invalidate(activityFeedProvider(widget.classId)),
        ),
        data: (posts) => RefreshIndicator(
          onRefresh: () => ref.read(activityFeedProvider(widget.classId).notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AnnouncementComposer(
                user: sessionData.user,
                onPost: (content) async {
                  try {
                    await ref.read(activityFeedProvider(widget.classId).notifier).createPost(content);
                  } catch (e) {
                    if (context.mounted) showClassroomErrorSnackBar(context, e);
                  }
                },
              ),
              const SizedBox(height: 12),
              if (posts.isEmpty)
                const ClassroomEmptyState(
                  icon: Icons.campaign_outlined,
                  title: 'No announcements yet',
                  subtitle: 'Class updates and assignment notifications will appear here.',
                ),
              for (final post in posts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ActivityPostCard(
                    post: post,
                    onReact: () async {
                      try {
                        await ref.read(activityFeedProvider(widget.classId).notifier).react(post);
                      } catch (e) {
                        if (context.mounted) showClassroomErrorSnackBar(context, e);
                      }
                    },
                    onComment: () async {
                      final content = await _textDialog('Comment', 'Write a comment');
                      if (content == null || content.trim().isEmpty) return;
                      try {
                        await ref.read(activityFeedProvider(widget.classId).notifier).comment(post, content);
                      } catch (e) {
                        if (context.mounted) showClassroomErrorSnackBar(context, e);
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
