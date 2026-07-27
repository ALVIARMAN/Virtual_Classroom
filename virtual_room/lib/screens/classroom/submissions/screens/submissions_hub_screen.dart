import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../assignments/providers/assignments_provider.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../../shared/utils/classroom_date_format.dart';
import '../../shared/widgets/classroom_empty_state.dart';
import '../../shared/widgets/classroom_error_view.dart';
import '../../shared/widgets/classroom_loading_skeleton.dart';
import 'submission_detail_screen.dart';
import 'teacher_submission_list_screen.dart';

class SubmissionsHubScreen extends ConsumerWidget {
  const SubmissionsHubScreen({super.key, required this.classId});

  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(classroomSessionProvider(classId));

    return session.when(
      loading: () => const ClassroomLoadingSkeleton(),
      error: (e, _) => ClassroomErrorView(
        error: e,
        onRetry: () => ref.invalidate(classroomSessionProvider(classId)),
      ),
      data: (sessionData) => sessionData.isTeacher
          ? _TeacherSubmissionsHub(classId: classId)
          : _StudentSubmissionsHub(classId: classId),
    );
  }
}

class _TeacherSubmissionsHub extends ConsumerWidget {
  const _TeacherSubmissionsHub({required this.classId});

  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(assignmentsProvider(classId));

    return assignments.when(
      loading: () => const ClassroomLoadingSkeleton(),
      error: (e, _) => ClassroomErrorView(
        error: e,
        onRetry: () => ref.invalidate(assignmentsProvider(classId)),
      ),
      data: (items) => RefreshIndicator(
        onRefresh: () => ref.read(assignmentsProvider(classId).notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Review by assignment', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const ClassroomEmptyState(
                icon: Icons.inbox_outlined,
                title: 'No assignments to review',
              ),
            for (final assignment in items)
              Card(
                child: ListTile(
                  title: Text(assignment.title),
                  subtitle: Text('Due ${formatClassroomDate(assignment.deadline)}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TeacherSubmissionListScreen(assignment: assignment),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StudentSubmissionsHub extends ConsumerWidget {
  const _StudentSubmissionsHub({required this.classId});

  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(studentAssignmentsProvider(classId));

    return items.when(
      loading: () => const ClassroomLoadingSkeleton(),
      error: (e, _) => ClassroomErrorView(
        error: e,
        onRetry: () => ref.invalidate(studentAssignmentsProvider(classId)),
      ),
      data: (allItems) {
        final submitted = allItems.where((i) => i.hasSubmission).toList();

        return RefreshIndicator(
          onRefresh: () => ref.read(studentAssignmentsProvider(classId).notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('My Submissions', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              if (submitted.isEmpty)
                const ClassroomEmptyState(
                  icon: Icons.upload_file,
                  title: 'No submissions yet',
                  subtitle: 'Open an assignment from the Assignments tab to submit your work.',
                ),
              for (final item in submitted)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Icon(
                        item.submission!.status == 'GRADED'
                            ? Icons.grade
                            : Icons.upload_file,
                      ),
                    ),
                    title: Text(item.assignment.title),
                    subtitle: Text(
                      '${item.submission!.status} • ${item.submission!.files.length} files'
                      '${item.submission!.pointsAwarded != null ? ' • ${item.submission!.pointsAwarded}/${item.assignment.maxPoints}' : ''}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SubmissionDetailScreen(
                          assignment: item.assignment,
                          submission: item.submission!,
                          classId: classId,
                          isTeacher: false,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
