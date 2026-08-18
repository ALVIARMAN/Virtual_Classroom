import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/app_models.dart';
import '../../../../widgets/header_gradient.dart';
import '../../../../widgets/virtual_class_card.dart';
import '../../assignments/providers/assignments_provider.dart';
import '../../shared/utils/classroom_date_format.dart';
import '../../shared/widgets/classroom_error_view.dart' show showClassroomErrorSnackBar;
import '../../shared/widgets/classroom_file_tile.dart';
import '../providers/submissions_provider.dart';

class SubmissionDetailScreen extends ConsumerStatefulWidget {
  const SubmissionDetailScreen({
    super.key,
    required this.assignment,
    required this.submission,
    required this.classId,
    required this.isTeacher,
  });

  final Assignment assignment;
  final Submission submission;
  final String classId;
  final bool isTeacher;

  @override
  ConsumerState<SubmissionDetailScreen> createState() => _SubmissionDetailScreenState();
}

class _SubmissionDetailScreenState extends ConsumerState<SubmissionDetailScreen> {
  late Submission _submission;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _submission = widget.submission;
  }

  Future<void> _refreshSubmission() async {
    if (widget.isTeacher) {
      await ref.read(submissionsProvider(widget.assignment.id).notifier).refresh();
      final items = ref.read(submissionsProvider(widget.assignment.id)).value ?? [];
      Submission? updated;
      for (final s in items) {
        if (s.id == _submission.id) {
          updated = s;
          break;
        }
      }
      if (updated != null && mounted) setState(() => _submission = updated!);
    } else {
      final refreshed =
          await ref.read(submissionsRepositoryProvider).getMySubmission(widget.assignment.id);
      if (refreshed != null && mounted) setState(() => _submission = refreshed);
    }
  }

  Future<void> _replaceSubmission() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true, withData: true);
    if (result == null || result.files.isEmpty) return;
    setState(() => _submitting = true);
    try {
      await ref.read(assignmentsRepositoryProvider).submitAssignment(
            assignmentId: widget.assignment.id,
            files: result.files,
          );
      await _refreshSubmission();
      ref.invalidate(studentAssignmentsProvider(widget.classId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Submission updated')),
        );
      }
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _deleteSubmission() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Submission?'),
        content: const Text('This will remove all your submitted files for this assignment.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _submitting = true);
    try {
      await ref.read(assignmentsRepositoryProvider).deleteSubmission(widget.assignment.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Submission deleted')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _grade() async {
    final pointsCtrl = TextEditingController(text: _submission.pointsAwarded?.toString() ?? '');
    final feedbackCtrl = TextEditingController(text: _submission.feedback);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Grade ${_submission.studentName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pointsCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Points out of ${widget.assignment.maxPoints}',
              ),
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
            submissionId: _submission.id,
            pointsAwarded: double.tryParse(pointsCtrl.text) ?? 0.0,
            feedback: feedbackCtrl.text,
          );
      await _refreshSubmission();
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final submission = _submission;
    final assignment = widget.assignment;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isTeacher ? submission.studentName : 'My Submission'),
        flexibleSpace: const HeaderGradient(),
      ),
      body: RefreshIndicator(
        onRefresh: _refreshSubmission,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            VirtualClassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(assignment.title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text('Status: ${submission.status}'),
                  if (submission.submittedAt != null)
                    Text('Submitted: ${formatClassroomDate(submission.submittedAt)}'),
                  Text('Due: ${formatClassroomDate(assignment.deadline)}'),
                  if (submission.pointsAwarded != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Grade: ${submission.pointsAwarded} / ${assignment.maxPoints}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                  if (submission.feedback.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Feedback', style: Theme.of(context).textTheme.titleSmall),
                    Text(submission.feedback),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Submitted Files', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (submission.files.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No files attached')),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (final file in submission.files)
                      ClassroomFileTile(fileName: file.fileName, fileUrl: file.fileUrl),
                  ],
                ),
              ),
            if (!widget.isTeacher) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _submitting ? null : _replaceSubmission,
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload_file),
                      label: const Text('Replace Submission'),
                    ),
                  ),
                  if (submission.files.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      onPressed: _submitting ? null : _deleteSubmission,
                      icon: const Icon(Icons.delete_outline),
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ],
                ],
              ),
            ],
            if (widget.isTeacher) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _grade,
                icon: const Icon(Icons.grade_outlined),
                label: const Text('Grade Submission'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
