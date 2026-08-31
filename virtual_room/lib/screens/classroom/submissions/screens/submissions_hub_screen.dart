import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../widgets/virtual_class_card.dart';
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            Text('Review by assignment', 
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const ClassroomEmptyState(
                icon: Icons.inbox_rounded,
                title: 'No assignments to review',
              ),
            for (final assignment in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: VirtualClassCard(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TeacherSubmissionListScreen(assignment: assignment),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(assignment.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('Due ${formatClassroomDate(assignment.deadline)}'),
                    trailing: const Icon(Icons.chevron_right_rounded),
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              Text('My Submissions', 
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (submitted.isEmpty)
                const ClassroomEmptyState(
                  icon: Icons.upload_file_rounded,
                  title: 'No submissions yet',
                  subtitle: 'Open an assignment from the Assignments tab to submit your work.',
                ),
              for (final item in submitted)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VirtualClassCard(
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
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                        child: Icon(
                          item.submission!.status == 'GRADED'
                              ? Icons.grade_rounded
                              : Icons.upload_file_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      title: Text(item.assignment.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${item.submission!.status} • ${item.submission!.files.length} files'
                        ' • ${item.submission!.pointsAwarded ?? '-'}/${item.assignment.maxPoints} pts',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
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
