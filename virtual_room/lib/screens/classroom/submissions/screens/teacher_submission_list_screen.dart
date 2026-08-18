import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/app_models.dart';
import '../../../../widgets/header_gradient.dart';
import '../../shared/widgets/classroom_empty_state.dart';
import '../../shared/widgets/classroom_error_view.dart';
import '../../shared/widgets/classroom_loading_skeleton.dart';
import '../providers/submissions_provider.dart';
import '../widgets/submission_row.dart';
import 'submission_detail_screen.dart';

class TeacherSubmissionListScreen extends ConsumerWidget {
  const TeacherSubmissionListScreen({super.key, required this.assignment});

  final Assignment assignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissions = ref.watch(submissionsProvider(assignment.id));

    return Scaffold(
      appBar: AppBar(
        title: Text(assignment.title),
        flexibleSpace: const HeaderGradient(),
      ),
      body: submissions.when(
        loading: () => const ClassroomLoadingSkeleton(),
        error: (e, _) => ClassroomErrorView(
          error: e,
          onRetry: () => ref.invalidate(submissionsProvider(assignment.id)),
        ),
        data: (items) => RefreshIndicator(
          onRefresh: () => ref.read(submissionsProvider(assignment.id).notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (items.isEmpty)
                const ClassroomEmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'No submissions yet',
                ),
              for (final submission in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SubmissionRow(
                    submission: submission,
                    maxPoints: assignment.maxPoints,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SubmissionDetailScreen(
                          assignment: assignment,
                          submission: submission,
                          classId: assignment.classroomId,
                          isTeacher: true,
                        ),
                      ),
                    ),
                    onGrade: () => _grade(context, ref, submission),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _grade(BuildContext context, WidgetRef ref, Submission submission) async {
    final pointsCtrl = TextEditingController(text: submission.pointsAwarded?.toString() ?? '');
    final feedbackCtrl = TextEditingController(text: submission.feedback);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Grade ${submission.studentName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pointsCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Points out of ${assignment.maxPoints}'),
            ),
            TextField(
              controller: feedbackCtrl,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Feedback'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Publish')),
        ],
      ),
    );
    if (saved != true) return;
    try {
      await ref.read(submissionsRepositoryProvider).gradeSubmission(
            submissionId: submission.id,
            pointsAwarded: double.tryParse(pointsCtrl.text) ?? 0.0,
            feedback: feedbackCtrl.text,
          );
      await ref.read(submissionsProvider(assignment.id).notifier).refresh();
    } catch (e) {
      if (context.mounted) showClassroomErrorSnackBar(context, e);
    }
  }
}
