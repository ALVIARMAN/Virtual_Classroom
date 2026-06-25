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
  bool _saving = false;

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

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(classroomSessionProvider(widget.classId));

    return session.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
      data: (data) => RoleGuard(
        user: data.user,
        permission: ClassroomPermission.viewSettings,
        fallback: const ClassroomEmptyState(
          icon: Icons.lock_outline,
          title: 'Settings are for teachers only',
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            VirtualClassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Class Settings', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(data.classroom.name),
                    subtitle: Text('Code: ${data.classroom.code}'),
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
          ],
        ),
      ),
    );
  }
}
