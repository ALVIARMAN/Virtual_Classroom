import 'package:file_picker/file_picker.dart';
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
  Future<Map<String, dynamic>?> _commentDialog(String title, String hint) async {
    final ctrl = TextEditingController();
    List<PlatformFile> files = [];
    
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(hintText: hint),
              ),
              if (files.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  children: files.map((f) => Chip(
                    label: Text(f.name, style: const TextStyle(fontSize: 10)),
                    onDeleted: () => setDialogState(() => files.remove(f)),
                  )).toList(),
                ),
              ],
            ],
          ),
          actions: [
            IconButton(
              onPressed: () async {
                final result = await FilePicker.platform.pickFiles(allowMultiple: true);
                if (result != null) {
                  setDialogState(() => files = [...files, ...result.files]);
                }
              },
              icon: const Icon(Icons.attach_file),
            ),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, {'content': ctrl.text, 'files': files}),
              child: const Text('Post'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              AnnouncementComposer(
                classId: widget.classId,
                user: sessionData.user,
                onPost: (content, files) async {
                  try {
                    await ref.read(activityFeedProvider(widget.classId).notifier).createPost(content, files: files);
                  } catch (e) {
                    if (context.mounted) showClassroomErrorSnackBar(context, e);
                  }
                },
              ),
              const SizedBox(height: 16),
              if (posts.isEmpty)
                const ClassroomEmptyState(
                  icon: Icons.campaign_rounded,
                  title: 'No announcements yet',
                  subtitle: 'Class updates and assignment notifications will appear here.',
                ),
              for (final post in posts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: ActivityPostCard(
                    classId: widget.classId,
                    post: post,
                    currentUserId: sessionData.user.id,
                    isTeacher: sessionData.isTeacher,
                    onReact: () async {
                      try {
                        await ref.read(activityFeedProvider(widget.classId).notifier).react(post);
                      } catch (e) {
                        if (context.mounted) showClassroomErrorSnackBar(context, e);
                      }
                    },
                    onComment: () async {
                      final result = await _commentDialog('Comment', 'Write a comment');
                      if (result == null) return;
                      final content = result['content'] as String;
                      final files = result['files'] as List<PlatformFile>;
                      if (content.trim().isEmpty && files.isEmpty) return;
                      try {
                        await ref.read(activityFeedProvider(widget.classId).notifier).comment(post, content, files);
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
