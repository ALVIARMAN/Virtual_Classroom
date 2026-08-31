import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/permissions/classroom_role.dart';
import '../../../../core/permissions/role_guard.dart';
import '../../../../widgets/virtual_class_card.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../../shared/widgets/classroom_empty_state.dart';
import '../../shared/widgets/classroom_error_view.dart' show showClassroomErrorSnackBar;

class ClassSettingsScreen extends ConsumerStatefulWidget {
  const ClassSettingsScreen({super.key, required this.classId});

  final String classId;

  @override
  ConsumerState<ClassSettingsScreen> createState() => _ClassSettingsScreenState();
}

class _ClassSettingsScreenState extends ConsumerState<ClassSettingsScreen> {
  late TextEditingController _nameCtrl;
  bool _saving = false;
  bool _initialized = false;
  PlatformFile? _selectedLogo;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _initControllers(String name) {
    if (_initialized) return;
    _nameCtrl = TextEditingController(text: name);
    _initialized = true;
  }

  Future<void> _pickLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result != null) {
      setState(() => _selectedLogo = result.files.first);
    }
  }

  Future<void> _updateGeneralSettings() async {
    setState(() => _saving = true);
    try {
      await ref.read(classroomRepositoryProvider).updateClassroom(
            classroomId: widget.classId,
            name: _nameCtrl.text.trim(),
            logo: _selectedLogo,
          );
      ref.invalidate(classroomSessionProvider(widget.classId));
      if (mounted) {
        setState(() => _selectedLogo = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Classroom updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _updateRequiresApproval(bool value) async {
    setState(() => _saving = true);
    try {
      await ref.read(classroomRepositoryProvider).updateClassroom(
            classroomId: widget.classId,
            requiresApproval: value,
          );
      ref.invalidate(classroomSessionProvider(widget.classId));
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteClassroom() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Classroom?'),
        content: const Text(
          'This action is permanent. All announcements, assignments, and grades will be lost forever.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _saving = true);
    try {
      await ref.read(classroomRepositoryProvider).deleteClassroom(widget.classId);
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Classroom deleted')),
        );
      }
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(classroomSessionProvider(widget.classId));
    final theme = Theme.of(context);

    return session.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
      data: (data) {
        _initControllers(data.classroom.name);
        final isCreator = data.classroom.createdById == data.user.id;

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.1),
                theme.colorScheme.surface,
              ],
            ),
          ),
          child: RoleGuard(
            user: data.user,
            permission: ClassroomPermission.viewSettings,
            fallback: const ClassroomEmptyState(
              icon: Icons.lock_rounded,
              title: 'Settings are for teachers only',
            ),
            child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                // General Info
                VirtualClassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('General Settings', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 24),
                      Center(
                        child: Stack(
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                shape: BoxShape.circle,
                                image: _selectedLogo != null && _selectedLogo!.bytes != null
                                    ? DecorationImage(
                                        image: MemoryImage(_selectedLogo!.bytes!),
                                        fit: BoxFit.cover,
                                      )
                                    : data.classroom.logoUrl != null
                                        ? DecorationImage(
                                            image: NetworkImage(data.classroom.logoUrl!),
                                            fit: BoxFit.cover,
                                          )
                                        : null,
                              ),
                              child: _selectedLogo == null && data.classroom.logoUrl == null
                                  ? const Icon(Icons.class_rounded, size: 40)
                                  : null,
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Material(
                                color: theme.colorScheme.primary,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  onTap: _pickLogo,
                                  borderRadius: BorderRadius.circular(20),
                                  child: const Padding(
                                    padding: EdgeInsets.all(8.0),
                                    child: Icon(Icons.camera_alt_rounded, size: 20, color: Colors.white),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Class Name',
                          prefixIcon: Icon(Icons.class_rounded),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : _updateGeneralSettings,
                          icon: const Icon(Icons.save_rounded),
                          label: const Text('Save Changes'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Membership Settings
                VirtualClassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Join Settings', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Class Code', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(data.classroom.code, style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1)),
                        trailing: IconButton(
                          icon: const Icon(Icons.copy_rounded),
                          onPressed: () {
                            // TODO: Implement copy to clipboard
                          },
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Require approval to join'),
                        value: data.classroom.requiresApproval,
                        onChanged: _saving ? null : _updateRequiresApproval,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Danger Zone
                if (isCreator) ...[
                  const Divider(),
                  const SizedBox(height: 16),
                  Text(
                    'Danger Zone',
                    style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.error, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  VirtualClassCard(
                    borderColor: theme.colorScheme.error.withValues(alpha: 0.3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Delete this classroom',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Once you delete a classroom, there is no going back. Please be certain.',
                          style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _saving ? null : _deleteClassroom,
                            icon: const Icon(Icons.delete_forever_rounded),
                            label: const Text('Delete Classroom'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.colorScheme.error,
                              side: BorderSide(color: theme.colorScheme.error),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
