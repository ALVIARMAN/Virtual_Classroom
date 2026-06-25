import 'package:flutter/material.dart';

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
    return VirtualClassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(post.authorName.isEmpty ? 'Unknown user' : post.authorName),
            subtitle: Text(formatClassroomDate(post.createdAt)),
          ),
          if (post.title.isNotEmpty)
            Text(post.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          //Text(post.content),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: onReact,
                icon: const Icon(Icons.thumb_up_outlined),
                label: Text('${post.reactionCount}'),
              ),
              TextButton.icon(
                onPressed: onComment,
                icon: const Icon(Icons.comment_outlined),
                label: Text('${post.commentCount}'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
