import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/style/activity_styles.dart';
import '../../../../models/post.dart';
import '../../../../widgets/virtual_class_card.dart';
import '../../../../widgets/glass_card.dart';
import '../../shared/screens/file_preview_screen.dart';
import '../../shared/utils/classroom_date_format.dart';
import '../../announcement/announcement_editor_screen.dart';
import '../providers/activity_provider.dart';

class ActivityPostCard extends ConsumerWidget {
  const ActivityPostCard({
    super.key,
    required this.classId,
    required this.post,
    required this.onReact,
    required this.onComment,
    required this.currentUserId,
    required this.isTeacher,
  });

  final String classId;
  final Post post;
  final VoidCallback onReact;
  final VoidCallback onComment;
  final String currentUserId;
  final bool isTeacher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final typeColor = ActivityStyles.getTypeColor(ActivityStyles.typeAnnouncement, context);
    final isAuthor = post.authorId == currentUserId;
    final canManage = isAuthor || isTeacher;
    final hasBanner = post.title.isNotEmpty || post.bannerImageUrl != null;

    return GlassCard(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User Info Header (Now at the very top)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: typeColor.withValues(alpha: 0.1),
                child: Text(
                  post.authorName.isNotEmpty ? post.authorName[0].toUpperCase() : '?',
                  style: TextStyle(color: typeColor, fontWeight: FontWeight.bold),
                ),
              ),
              title: Text(
                post.authorName.isEmpty ? 'Unknown user' : post.authorName,
                style: ActivityStyles.getTitleStyle(context),
              ),
              subtitle: Text(
                formatClassroomDate(post.createdAt),
                style: ActivityStyles.getDateStyle(context),
              ),
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (val) async {
                  if (val == 'edit') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AnnouncementEditorScreen(classId: classId, post: post),
                      ),
                    );
                  } else if (val == 'delete') {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Delete post?'),
                        content: const Text('This action cannot be undone.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Delete', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      ref.read(activityFeedProvider(classId).notifier).deletePost(post.id);
                    }
                  }
                },
                itemBuilder: (context) => [
                  if (isAuthor) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  if (canManage) const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          ),

          // MS Teams Style Banner (Only if title exists)
          if (hasBanner)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 4, bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              decoration: BoxDecoration(
                color: Color(int.parse(post.bannerColor.replaceAll('#', '0xFF'))),
                image: post.bannerImageUrl != null
                    ? DecorationImage(image: NetworkImage(post.bannerImageUrl!), fit: BoxFit.cover)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (post.title.isNotEmpty)
                    Text(
                      post.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                        shadows: [Shadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 2))],
                      ),
                    ),
                  if (post.subheading.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        post.subheading,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          shadows: [Shadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 1))],
                        ),
                      ),
                    ),
                ],
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (post.content.isNotEmpty && (!hasBanner || post.content.trim() != post.title.trim()))
                  Text(
                    post.content,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                  ),
                if (post.attachments.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: post.attachments.map((a) => ActionChip(
                      avatar: Icon(Icons.attach_file_rounded, size: 16, color: theme.colorScheme.primary),
                      label: Text(a.fileName, style: const TextStyle(fontSize: 12)),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FilePreviewScreen(
                            fileName: a.fileName,
                            fileUrl: a.fileUrl,
                          ),
                        ),
                      ),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    )).toList(),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    _ActionButton(
                      icon: Icons.thumb_up_rounded,
                      label: '${post.reactionCount}',
                      onPressed: onReact,
                      color: typeColor,
                    ),
                    const SizedBox(width: 20),
                    _ActionButton(
                      icon: Icons.comment_rounded,
                      label: '${post.commentCount}',
                      onPressed: onComment,
                      color: typeColor,
                    ),
                  ],
                ),
                if (post.comments.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Divider(height: 1),
                  ),
                  for (final comment in post.comments)
                    _CommentTile(
                      classId: classId,
                      comment: comment,
                      isTeacher: isTeacher,
                      currentUserId: currentUserId,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends ConsumerWidget {
  const _CommentTile({
    required this.classId,
    required this.comment,
    required this.isTeacher,
    required this.currentUserId,
  });

  final String classId;
  final PostComment comment;
  final bool isTeacher;
  final String currentUserId;

  Future<String?> _showEditCommentDialog(BuildContext context, String initialText) {
    final ctrl = TextEditingController(text: initialText);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Comment'),
        content: TextField(controller: ctrl, maxLines: 3),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, ctrl.text), child: const Text('Save')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuthor = comment.authorId == currentUserId;
    final canDelete = isAuthor || isTeacher;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                comment.authorName,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatClassroomDate(comment.createdAt),
                style: ActivityStyles.getDateStyle(context),
              ),
              const Spacer(),
              if (isAuthor || canDelete)
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  iconSize: 16,
                  onSelected: (val) async {
                    if (val == 'edit') {
                      final content = await _showEditCommentDialog(context, comment.content);
                      if (content != null && content.trim().isNotEmpty) {
                        ref.read(activityFeedProvider(classId).notifier).editComment(comment.id, content);
                      }
                    } else if (val == 'delete') {
                      ref.read(activityFeedProvider(classId).notifier).deleteComment(comment.id);
                    }
                  },
                  itemBuilder: (context) => [
                    if (isAuthor) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    if (canDelete) const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            comment.content,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (comment.attachments.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: comment.attachments.map((a) => InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FilePreviewScreen(
                      fileName: a.fileName,
                      fileUrl: a.fileUrl,
                    ),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withAlpha(15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).colorScheme.primary.withAlpha(30)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.attach_file, size: 10, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          a.fileName,
                          style: TextStyle(
                            fontSize: 10,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              )).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
