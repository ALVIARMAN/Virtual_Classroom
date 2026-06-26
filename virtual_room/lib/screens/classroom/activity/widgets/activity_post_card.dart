import 'package:flutter/material.dart';

import '../../../../config/activity_styles.dart';
import '../../../../models/post.dart';
import '../../../../widgets/virtual_class_card.dart';
import '../../shared/utils/classroom_date_format.dart';

class ActivityPostCard extends StatelessWidget {
  const ActivityPostCard({
    super.key,
    required this.post,
    required this.onReact,
    required this.onComment,
  });

  final Post post;
  final VoidCallback onReact;
  final VoidCallback onComment;

  @override
  Widget build(BuildContext context) {
    final typeColor = ActivityStyles.getTypeColor(ActivityStyles.typeAnnouncement, context);

    return VirtualClassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: typeColor.withAlpha(25),
              child: Icon(Icons.person, color: typeColor, size: 20),
            ),
            title: Text(
              post.authorName.isEmpty ? 'Unknown user' : post.authorName,
              style: ActivityStyles.getTitleStyle(context),
            ),
            subtitle: Text(
              formatClassroomDate(post.createdAt),
              style: ActivityStyles.getDateStyle(context),
            ),
          ),
          if (post.title.isNotEmpty) ...[
            Text(
              post.title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            post.content,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ActionButton(
                icon: Icons.thumb_up_outlined,
                label: '${post.reactionCount}',
                onPressed: onReact,
                color: typeColor,
              ),
              const SizedBox(width: 16),
              _ActionButton(
                icon: Icons.comment_outlined,
                label: '${post.commentCount}',
                onPressed: onComment,
                color: typeColor,
              ),
            ],
          ),
          if (post.comments.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Divider(),
            ),
            for (final comment in post.comments)
              Padding(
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
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      comment.content,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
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
