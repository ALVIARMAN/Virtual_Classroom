import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/permissions/classroom_role.dart';
import '../../../../core/permissions/role_guard.dart';
import '../../../../models/app_models.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../../shared/widgets/classroom_empty_state.dart';
import '../../shared/widgets/classroom_error_view.dart';
import '../../shared/widgets/classroom_loading_skeleton.dart';
import '../models/assignment_form_data.dart';
import '../providers/assignments_provider.dart';
import '../widgets/assignment_card.dart';
import 'assignment_create_screen.dart';
import 'assignment_detail_screen.dart';
import '../../submissions/screens/teacher_submission_list_screen.dart';

class AssignmentsListScreen extends ConsumerWidget {
  const AssignmentsListScreen({super.key, required this.classId});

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
          ? _TeacherAssignmentsBody(classId: classId)
          : _StudentAssignmentsBody(classId: classId),
    );
  }
}

class _TeacherAssignmentsBody extends ConsumerStatefulWidget {
  const _TeacherAssignmentsBody({required this.classId});

  final String classId;

  @override
  ConsumerState<_TeacherAssignmentsBody> createState() => _TeacherAssignmentsBodyState();
}

class _TeacherAssignmentsBodyState extends ConsumerState<_TeacherAssignmentsBody>
    with SingleTickerProviderStateMixin {
  late TabController _filterController;
  static const _filters = <String?>[null, 'PUBLISHED', 'DRAFT'];
  static const _filterLabels = ['All', 'Published', 'Drafts'];

  @override
  void initState() {
    super.initState();
    _filterController = TabController(length: _filters.length, vsync: this);
    _filterController.addListener(_onFilterChanged);
  }

  void _onFilterChanged() {
    if (!_filterController.indexIsChanging) {
      ref.read(teacherAssignmentFilterProvider(widget.classId).notifier).state =
          _filters[_filterController.index];
    }
  }

  @override
  void dispose() {
    _filterController.removeListener(_onFilterChanged);
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _deleteAssignment(Assignment assignment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete assignment?'),
        content: Text('Delete "${assignment.title}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(assignmentsRepositoryProvider).deleteAssignment(assignment.id);
      await ref.read(assignmentsProvider(widget.classId).notifier).refresh();
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignments = ref.watch(assignmentsProvider(widget.classId));
    final theme = Theme.of(context);

    return Scaffold(
      primary: false,
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          TabBar(
            controller: _filterController,
            labelColor: theme.colorScheme.primary,
            unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
            indicatorColor: theme.colorScheme.primary,
            tabs: _filterLabels.map((l) => Tab(text: l)).toList(),
          ),
          Expanded(
            child: assignments.when(
              loading: () => const ClassroomLoadingSkeleton(),
              error: (e, _) => ClassroomErrorView(
                error: e,
                onRetry: () => ref.invalidate(assignmentsProvider(widget.classId)),
              ),
              data: (items) => RefreshIndicator(
                onRefresh: () => ref.read(assignmentsProvider(widget.classId).notifier).refresh(),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (items.isEmpty)
                      const ClassroomEmptyState(
                        icon: Icons.assignment_rounded,
                        title: 'No assignments in this view',
                        subtitle: 'Create an assignment or switch filters.',
                      ),
                    for (final assignment in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AssignmentCard(
                          assignment: assignment,
                          statusLabel: assignment.status == 'DRAFT' ? 'Draft' : null,
                          actions: [
                            FilledButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      TeacherSubmissionListScreen(assignment: assignment),
                                ),
                              ),
                              icon: const Icon(Icons.rule_rounded),
                              label: const Text('Submissions'),
                            ),
                            OutlinedButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AssignmentCreateScreen(
                                    classId: widget.classId,
                                    assignment: assignment,
                                  ),
                                ),
                              ),
                              child: const Text('Edit'),
                            ),
                            IconButton(
                              onPressed: () => _deleteAssignment(assignment),
                              icon: const Icon(Icons.delete_outline_rounded),
                              tooltip: 'Delete',
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: RoleGuard(
        user: ref.watch(classroomSessionProvider(widget.classId)).value?.user,
        permission: ClassroomPermission.manageAssignments,
        child: FloatingActionButton.extended(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AssignmentCreateScreen(classId: widget.classId),
              ),
            );
            ref.invalidate(assignmentsProvider(widget.classId));
          },
          icon: const Icon(Icons.add),
          label: const Text('Assignment'),
        ),
      ),
    );
  }
}

class _StudentAssignmentsBody extends ConsumerStatefulWidget {
  const _StudentAssignmentsBody({required this.classId});

  final String classId;

  @override
  ConsumerState<_StudentAssignmentsBody> createState() => _StudentAssignmentsBodyState();
}

class _StudentAssignmentsBodyState extends ConsumerState<_StudentAssignmentsBody>
    with SingleTickerProviderStateMixin {
  late TabController _bucketController;

  @override
  void initState() {
    super.initState();
    _bucketController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _bucketController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(studentAssignmentsProvider(widget.classId));
    final theme = Theme.of(context);

    return Column(
      children: [
        TabBar(
          controller: _bucketController,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
          indicatorColor: theme.colorScheme.primary,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Submitted'),
            Tab(text: 'Overdue'),
          ],
        ),
        Expanded(
          child: items.when(
            loading: () => const ClassroomLoadingSkeleton(),
            error: (e, _) => ClassroomErrorView(
              error: e,
              onRetry: () => ref.invalidate(studentAssignmentsProvider(widget.classId)),
            ),
            data: (allItems) => TabBarView(
              controller: _bucketController,
              children: [
                _buildBucket(context, allItems, StudentAssignmentBucket.pending),
                _buildBucket(context, allItems, StudentAssignmentBucket.submitted),
                _buildBucket(context, allItems, StudentAssignmentBucket.overdue),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBucket(
    BuildContext context,
    List<StudentAssignmentItem> allItems,
    StudentAssignmentBucket bucket,
  ) {
    final filtered = allItems.where((item) {
      return bucketForAssignment(
            deadline: item.assignment.deadline,
            hasSubmission: item.hasSubmission,
          ) ==
          bucket;
    }).toList();

    return RefreshIndicator(
      onRefresh: () => ref.read(studentAssignmentsProvider(widget.classId).notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (filtered.isEmpty)
            ClassroomEmptyState(
              icon: Icons.assignment_rounded,
              title: 'No ${bucket.name} assignments',
            ),
          for (final item in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AssignmentCard(
                assignment: item.assignment,
                statusLabel: bucket.name,
                scoreLabel: item.submission?.pointsAwarded != null 
                  ? 'Score: ${item.submission!.pointsAwarded} / ${item.assignment.maxPoints}' 
                  : null,
                actions: [
                  FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AssignmentDetailScreen(
                          assignment: item.assignment,
                          isTeacher: false,
                          classId: widget.classId,
                          submission: item.submission,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Open'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
