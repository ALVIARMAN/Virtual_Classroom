import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../widgets/header_gradient.dart';
import '../../../../models/app_models.dart';
import '../../../../widgets/virtual_class_card.dart';
import '../../shared/utils/classroom_date_format.dart';
import '../../shared/widgets/classroom_error_view.dart' show showClassroomErrorSnackBar;
import '../../shared/widgets/classroom_loading_skeleton.dart';
import '../providers/assignments_provider.dart';
import '../widgets/assignment_attachments_list.dart';
import 'assignment_create_screen.dart';
import '../../shared/widgets/classroom_file_tile.dart';
import '../../submissions/providers/submissions_provider.dart';
import '../../submissions/screens/submission_detail_screen.dart';

class AssignmentDetailScreen extends ConsumerStatefulWidget {
  const AssignmentDetailScreen({
    super.key,
    required this.assignment,
    required this.isTeacher,
    required this.classId,
    this.submission,
  });

  final Assignment assignment;
  final bool isTeacher;
  final String classId;
  final Submission? submission;

  @override
  ConsumerState<AssignmentDetailScreen> createState() => _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState extends ConsumerState<AssignmentDetailScreen> {
  bool _submitting = false;
  bool _loading = true;
  Assignment? _assignment;
  Submission? _submission;
  List<PlatformFile> _selectedFiles = [];

  @override
  void initState() {
    super.initState();
    _submission = widget.submission;
    _load();
  }

  Future<void> _load() async {
    try {
      final assignment =
          await ref.read(assignmentsRepositoryProvider).getAssignment(widget.assignment.id);
      Submission? submission = _submission;
      if (!widget.isTeacher) {
        submission = await ref.read(submissionsRepositoryProvider).getMySubmission(assignment.id);
      }
      if (!mounted) return;
      setState(() {
        _assignment = assignment;
        _submission = submission;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showClassroomErrorSnackBar(context, e);
      }
    }
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true, withData: true);
    if (result == null || result.files.isEmpty) return;
    setState(() {
      _selectedFiles.addAll(result.files);
    });
  }

  Future<void> _submit() async {
    if (_selectedFiles.isEmpty) return;
    setState(() => _submitting = true);
    try {
      await ref.read(assignmentsRepositoryProvider).submitAssignment(
            assignmentId: widget.assignment.id,
            files: _selectedFiles,
          );
      await _load();
      ref.invalidate(studentAssignmentsProvider(widget.classId));
      setState(() {
        _selectedFiles = [];
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Submission uploaded')),
        );
      }
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
        title: Text(widget.assignment.title),
        flexibleSpace: const HeaderGradient(),
      ),
        body: const ClassroomLoadingSkeleton(itemCount: 2),
      );
    }

    final assignment = _assignment ?? widget.assignment;
    final submission = _submission;

    return Scaffold(
      appBar: AppBar(
        title: Text(assignment.title),
        flexibleSpace: const HeaderGradient(),
        actions: [
          if (widget.isTeacher)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit',
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AssignmentCreateScreen(
                      classId: widget.classId,
                      assignment: assignment,
                    ),
                  ),
                );
                await _load();
                ref.invalidate(assignmentsProvider(widget.classId));
              },
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            VirtualClassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (assignment.authorName.isNotEmpty)
                    Text(
                      'Posted by ${assignment.authorName}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  const SizedBox(height: 8),
                  Text(assignment.description, style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 16),
                  _InfoRow(
                    icon: Icons.event,
                    label: 'Due',
                    value: formatClassroomDate(assignment.deadline),
                  ),
                  _InfoRow(
                    icon: Icons.grade_outlined,
                    label: 'Points',
                    value: '${assignment.maxPoints}',
                  ),
                  _InfoRow(icon: Icons.info_outline, label: 'Status', value: assignment.status),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AssignmentAttachmentsList(attachments: assignment.attachments),
            if (!widget.isTeacher && submission != null) ...[
              const SizedBox(height: 16),
              VirtualClassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Your Submission',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SubmissionDetailScreen(
                                assignment: assignment,
                                submission: submission,
                                classId: widget.classId,
                                isTeacher: false,
                              ),
                            ),
                          ),
                          child: const Text('View details'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(icon: Icons.upload_file, label: 'Status', value: submission.status),
                    if (submission.pointsAwarded != null)
                      _InfoRow(
                        icon: Icons.grade,
                        label: 'Grade',
                        value: '${submission.pointsAwarded} / ${assignment.maxPoints}',
                      ),
                    if (submission.feedback.isNotEmpty)
                      _InfoRow(
                        icon: Icons.feedback_outlined,
                        label: 'Feedback',
                        value: submission.feedback,
                      ),
                    if (submission.files.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Card(
                        child: Column(
                          children: [
                            for (final file in submission.files)
                              ClassroomFileTile(
                                fileName: file.fileName,
                                fileUrl: file.fileUrl,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (!widget.isTeacher && submission == null) ...[
              const SizedBox(height: 24),
              if (_selectedFiles.isNotEmpty) ...[
                Text('Selected Files:', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: _selectedFiles
                        .map((f) => ListTile(
                              leading: const Icon(Icons.description_outlined),
                              title: Text(f.name),
                              subtitle: Text('${f.size} bytes'),
                              trailing: IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  setState(() {
                                    _selectedFiles.remove(f);
                                  });
                                },
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check),
                  label: const Text('Confirm Submit'),
                ),
                TextButton(
                  onPressed: _submitting ? null : _pickFiles,
                  child: const Text('Add more files'),
                ),
              ] else ...[
                FilledButton.icon(
                  onPressed: _pickFiles,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Attach Files'),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Supported: PDF, DOCX, PPTX, images, ZIP',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Text('$label: ', style: Theme.of(context).textTheme.titleSmall),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
