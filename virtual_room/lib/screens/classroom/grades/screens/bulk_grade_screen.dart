import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../widgets/header_gradient.dart';
import '../../shared/widgets/classroom_empty_state.dart';
import '../../shared/widgets/classroom_error_view.dart' show showClassroomErrorSnackBar;
import '../../submissions/providers/submissions_provider.dart';
import '../models/grade_dashboard.dart';
import '../providers/grades_provider.dart';

class BulkGradeScreen extends ConsumerStatefulWidget {
  const BulkGradeScreen({super.key, required this.classId, required this.pending});

  final String classId;
  final List<PendingGradeItem> pending;

  @override
  ConsumerState<BulkGradeScreen> createState() => _BulkGradeScreenState();
}

class _BulkGradeScreenState extends ConsumerState<BulkGradeScreen> {
  final Map<String, TextEditingController> _pointsControllers = {};
  final Map<String, TextEditingController> _feedbackControllers = {};

  @override
  void dispose() {
    for (final c in _pointsControllers.values) {
      c.dispose();
    }
    for (final c in _feedbackControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _points(PendingGradeItem item) =>
      _pointsControllers.putIfAbsent(item.submissionId, TextEditingController.new);

  TextEditingController _feedback(PendingGradeItem item) =>
      _feedbackControllers.putIfAbsent(item.submissionId, TextEditingController.new);

  Future<void> _gradeItem(PendingGradeItem item) async {
    try {
      await ref.read(submissionsRepositoryProvider).gradeSubmission(
            submissionId: item.submissionId,
            pointsAwarded: double.tryParse(_points(item).text) ?? 0.0,
            feedback: _feedback(item).text,
          );
      ref.invalidate(teacherGradeDashboardProvider(widget.classId));
      ref.invalidate(submissionsProvider(item.assignmentId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Graded ${item.studentName}')),
        );
      }
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pending.isEmpty) {
      return Scaffold(
        appBar: AppBar(
        title: const Text('Bulk Grading'),
        flexibleSpace: const HeaderGradient(),
      ),
        body: const ClassroomEmptyState(
          icon: Icons.grade_outlined,
          title: 'Nothing to grade',
          subtitle: 'All submissions have been graded.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bulk Grading'),
        flexibleSpace: const HeaderGradient(),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: widget.pending.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = widget.pending[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.studentName, style: Theme.of(context).textTheme.titleMedium),
                  Text('${item.assignmentTitle} • ${item.status}'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _points(item),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Points / ${item.maxPoints}',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: () => _gradeItem(item),
                        child: const Text('Publish'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _feedback(item),
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Feedback',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
