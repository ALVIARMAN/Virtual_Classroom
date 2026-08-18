import 'package:flutter/material.dart';

import '../../../../models/app_models.dart';
import '../../../../widgets/virtual_class_card.dart';

class SubmissionRow extends StatelessWidget {
  const SubmissionRow({
    super.key,
    required this.submission,
    required this.maxPoints,
    required this.onGrade,
    this.onTap,
  });

  final Submission submission;
  final num maxPoints;
  final VoidCallback onGrade;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return VirtualClassCard(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading: CircleAvatar(
              child: Text(
                submission.studentName.isNotEmpty ? submission.studentName[0].toUpperCase() : 'S',
              ),
            ),
            title: Text(submission.studentName.isEmpty ? 'Student' : submission.studentName),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${submission.status} • ${submission.files.length} files'),
                if (submission.feedback.isNotEmpty) Text('Feedback: ${submission.feedback}'),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${submission.pointsAwarded ?? '-'} / $maxPoints'),
                const SizedBox(height: 4),
                FilledButton(
                  onPressed: onGrade,
                  child: const Text('Grade'),
                ),
              ],
            ),
            isThreeLine: submission.feedback.isNotEmpty,
          ),
        ),
      ),
    );
  }
}
