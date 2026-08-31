import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/app_models.dart';
import '../../../../widgets/virtual_class_avatar.dart';
import '../../../../widgets/virtual_class_card.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../../shared/widgets/classroom_empty_state.dart';
import '../../shared/widgets/classroom_error_view.dart';
import '../../shared/widgets/classroom_loading_skeleton.dart';
import '../providers/members_provider.dart';

class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key, required this.classId});

  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(classroomSessionProvider(classId));
    final members = ref.watch(membersProvider(classId));

    return members.when(
      loading: () => const ClassroomLoadingSkeleton(),
      error: (e, _) => ClassroomErrorView(
        error: e,
        onRetry: () => ref.invalidate(membersProvider(classId)),
      ),
      data: (enrollments) {
        final teachers = enrollments.where((e) => e.role.toUpperCase().contains('TEACHER')).toList();
        final students = enrollments.where((e) => !e.role.toUpperCase().contains('TEACHER')).toList();
        final isTeacher = session.value?.isTeacher ?? false;

        return RefreshIndicator(
          onRefresh: () => ref.read(membersProvider(classId).notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              _Section(title: 'Teachers', members: teachers, isTeacher: isTeacher, classId: classId),
              const SizedBox(height: 16),
              _Section(title: 'Students', members: students, isTeacher: isTeacher, classId: classId),
            ],
          ),
        );
      },
    );
  }
}

class _Section extends ConsumerWidget {
  const _Section({
    required this.title,
    required this.members,
    required this.isTeacher,
    required this.classId,
  });

  final String title;
  final List<Enrollment> members;
  final bool isTeacher;
  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (members.isEmpty)
          const ClassroomEmptyState(icon: Icons.people_rounded, title: 'No members in this section'),
        for (final enrollment in members)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: VirtualClassCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: VirtualClassAvatar(
                  name: enrollment.userName.isNotEmpty ? enrollment.userName : enrollment.userEmail,
                  imageUrl: enrollment.userAvatarUrl,
                  radius: 20,
                ),
                title: Text(
                  enrollment.userName.isEmpty ? enrollment.userEmail : enrollment.userName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${enrollment.role} • ${enrollment.status}'),
                trailing: isTeacher && enrollment.status == 'PENDING'
                    ? Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            onPressed: () => _approve(ref, context, enrollment, true),
                            icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.green),
                          ),
                          IconButton(
                            onPressed: () => _approve(ref, context, enrollment, false),
                            icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                          ),
                        ],
                      )
                    : Chip(
                        label: Text(enrollment.role),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _approve(
    WidgetRef ref,
    BuildContext context,
    Enrollment enrollment,
    bool approve,
  ) async {
    try {
      await ref.read(membersRepositoryProvider).approveEnrollment(
            classroomId: classId,
            enrollmentId: enrollment.id,
            approve: approve,
          );
      await ref.read(membersProvider(classId).notifier).refresh();
    } catch (e) {
      if (context.mounted) showClassroomErrorSnackBar(context, e);
    }
  }
}
