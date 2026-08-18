import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../widgets/header_gradient.dart';
import '../../../../models/app_models.dart';
import '../../shared/widgets/classroom_error_view.dart' show showClassroomErrorSnackBar;
import '../../shared/widgets/classroom_loading_skeleton.dart';
import '../providers/assignments_provider.dart';
import '../widgets/assignment_attachment_picker.dart';

class AssignmentCreateScreen extends ConsumerStatefulWidget {
  const AssignmentCreateScreen({
    super.key,
    required this.classId,
    this.assignment,
  });

  final String classId;
  final Assignment? assignment;

  bool get isEditing => assignment != null;

  @override
  ConsumerState<AssignmentCreateScreen> createState() => _AssignmentCreateScreenState();
}

class _AssignmentCreateScreenState extends ConsumerState<AssignmentCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _instructionsCtrl;
  late final TextEditingController _pointsCtrl;
  late DateTime _deadline;
  late TimeOfDay _dueTime;
  bool _assignToAll = true;
  bool _saving = false;
  bool _loading = false;
  List<AssignmentAttachment> _existingAttachments = [];
  final List<PlatformFile> _pendingFiles = [];
  final List<String> _attachmentsToDelete = [];

  @override
  void initState() {
    super.initState();
    final a = widget.assignment;
    _titleCtrl = TextEditingController(text: a?.title ?? '');
    _instructionsCtrl = TextEditingController(text: a?.description ?? '');
    _pointsCtrl = TextEditingController(text: '${a?.maxPoints ?? 100}');
    _deadline = a?.deadline ?? DateTime.now().add(const Duration(days: 7));
    _dueTime = a?.deadline != null
        ? TimeOfDay.fromDateTime(a!.deadline!.toLocal())
        : const TimeOfDay(hour: 23, minute: 59);
    if (widget.isEditing) {
      _existingAttachments = List.from(a?.attachments ?? []);
      _loadAssignment();
    }
  }

  Future<void> _loadAssignment() async {
    setState(() => _loading = true);
    try {
      final assignment =
          await ref.read(assignmentsRepositoryProvider).getAssignment(widget.assignment!.id);
      if (!mounted) return;
      setState(() {
        _existingAttachments = assignment.attachments;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showClassroomErrorSnackBar(context, e);
      }
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _instructionsCtrl.dispose();
    _pointsCtrl.dispose();
    super.dispose();
  }

  DateTime get _deadlineDateTime => DateTime(
        _deadline.year,
        _deadline.month,
        _deadline.day,
        _dueTime.hour,
        _dueTime.minute,
      );

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true, withData: true);
    if (result == null || result.files.isEmpty) return;
    setState(() => _pendingFiles.addAll(result.files));
  }

  void _removePending(int index) => setState(() => _pendingFiles.removeAt(index));

  void _removeExisting(AssignmentAttachment attachment) {
    setState(() {
      _existingAttachments.remove(attachment);
      _attachmentsToDelete.add(attachment.id);
    });
  }

  Future<void> _save(String status) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(assignmentsRepositoryProvider);
      late final String assignmentId;

      if (widget.isEditing) {
        final updated = await repo.updateAssignment(
          assignmentId: widget.assignment!.id,
          title: _titleCtrl.text.trim(),
          description: _instructionsCtrl.text.trim(),
          deadline: _deadlineDateTime,
          maxPoints: double.tryParse(_pointsCtrl.text) ?? 100.0,
          status: status,
        );
        assignmentId = updated.id;
      } else {
        final created = await repo.createAssignment(
          classroomId: widget.classId,
          title: _titleCtrl.text.trim(),
          description: _instructionsCtrl.text.trim(),
          deadline: _deadlineDateTime,
          maxPoints: double.tryParse(_pointsCtrl.text) ?? 100.0,
          status: status,
        );
        assignmentId = created.id;
      }

      for (final attachmentId in _attachmentsToDelete) {
        await repo.deleteAttachment(attachmentId);
      }
      if (_pendingFiles.isNotEmpty) {
        await repo.uploadAttachments(assignmentId: assignmentId, files: _pendingFiles);
      }

      await ref.read(assignmentsProvider(widget.classId).notifier).refresh();
      if (widget.isEditing) {
        ref.invalidate(studentAssignmentsProvider(widget.classId));
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _sectionCard({required String title, required IconData icon, required Widget child}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Assignment' : 'Create Assignment'),
        flexibleSpace: const HeaderGradient(),
      ),
        body: const ClassroomLoadingSkeleton(itemCount: 2),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Assignment' : 'Create Assignment'),
        flexibleSpace: const HeaderGradient(),
        actions: [
          if (widget.isEditing && widget.assignment?.status == 'DRAFT')
            TextButton(
              onPressed: _saving ? null : () => _save('DRAFT'),
              child: const Text('Save'),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            _sectionCard(
              title: 'Details',
              icon: Icons.assignment_outlined,
              child: Column(
                children: [
                  TextFormField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Assignment title',
                      hintText: 'e.g. Week 3 Lab Report',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _instructionsCtrl,
                    minLines: 5,
                    maxLines: 10,
                    decoration: const InputDecoration(
                      labelText: 'Instructions',
                      hintText: 'Describe what students need to do',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Instructions are required' : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AssignmentAttachmentPicker(
              existingAttachments: _existingAttachments,
              pendingFiles: _pendingFiles,
              onPickFiles: _pickFiles,
              onRemovePending: _removePending,
              onRemoveExisting: _removeExisting,
              enabled: !_saving,
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'Schedule & Points',
              icon: Icons.schedule,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              firstDate: DateTime.now().subtract(const Duration(days: 1)),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                              initialDate: _deadline,
                            );
                            if (picked != null) setState(() => _deadline = picked);
                          },
                          icon: const Icon(Icons.event),
                          label: Text(
                            '${_deadline.month}/${_deadline.day}/${_deadline.year}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked =
                                await showTimePicker(context: context, initialTime: _dueTime);
                            if (picked != null) setState(() => _dueTime = picked);
                          },
                          icon: const Icon(Icons.schedule),
                          label: Text(_dueTime.format(context)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _pointsCtrl,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Points',
                      border: OutlineInputBorder(),
                      suffixText: 'pts',
                    ),
                    validator: (v) {
                      final points = double.tryParse(v ?? '');
                      if (points == null || points <= 0) return 'Enter a valid point value';
                      return null;
                    },
                  ),
                ],
              ),
            ),
            if (!widget.isEditing) ...[
              const SizedBox(height: 12),
              _sectionCard(
                title: 'Assign To',
                icon: Icons.people_outline,
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('All students'),
                      subtitle: const Text('Individual student targeting coming later'),
                      value: _assignToAll,
                      onChanged: (v) => setState(() => _assignToAll = v),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => _save('DRAFT'),
                  child: const Text('Save Draft'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _saving ? null : () => _save('PUBLISHED'),
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(widget.isEditing ? 'Save & Publish' : 'Publish'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
