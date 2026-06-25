import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/app_models.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../../submissions/providers/submissions_provider.dart';
import '../repositories/assignments_repository.dart';

final assignmentsRepositoryProvider = Provider<AssignmentsRepository>((ref) {
  return AssignmentsRepository(ref.watch(apiServiceProvider));
});

/// Teacher filter: null = all, 'PUBLISHED', 'DRAFT'
final teacherAssignmentFilterProvider = StateProvider.family<String?, String>((ref, classId) => null);

class AssignmentsNotifier extends FamilyAsyncNotifier<List<Assignment>, String> {
  @override
  Future<List<Assignment>> build(String classId) async {
    final filter = ref.watch(teacherAssignmentFilterProvider(classId));
    return ref.read(assignmentsRepositoryProvider).getAssignments(classId, status: filter);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }
}

final assignmentsProvider =
    AsyncNotifierProvider.family<AssignmentsNotifier, List<Assignment>, String>(
  AssignmentsNotifier.new,
);

class StudentAssignmentItem {
  const StudentAssignmentItem({required this.assignment, this.submission});

  final Assignment assignment;
  final Submission? submission;

  bool get hasSubmission => submission != null;
}

class StudentAssignmentsNotifier extends FamilyAsyncNotifier<List<StudentAssignmentItem>, String> {
  @override
  Future<List<StudentAssignmentItem>> build(String classId) async {
    final assignments = await ref.read(assignmentsRepositoryProvider).getAssignments(classId);
    final repo = ref.read(submissionsRepositoryProvider);
    final items = await Future.wait(
      assignments.map((assignment) async {
        final submission = await repo.getMySubmission(assignment.id);
        return StudentAssignmentItem(assignment: assignment, submission: submission);
      }),
    );
    return items;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }
}

final studentAssignmentsProvider =
    AsyncNotifierProvider.family<StudentAssignmentsNotifier, List<StudentAssignmentItem>, String>(
  StudentAssignmentsNotifier.new,
);
