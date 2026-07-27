import 'package:flutter/material.dart';

import '../../../../models/app_models.dart';
import '../../shared/widgets/classroom_file_tile.dart';

class AssignmentAttachmentsList extends StatelessWidget {
  const AssignmentAttachmentsList({
    super.key,
    required this.attachments,
    this.title = 'Attachments',
  });

  final List<AssignmentAttachment> attachments;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              for (final attachment in attachments)
                ClassroomFileTile(
                  fileName: attachment.fileName,
                  fileUrl: attachment.fileUrl,
                  subtitle: attachment.fileSize > 0 ? '${attachment.fileSize} bytes' : null,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
