import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/virtual_class_theme.dart';
import '../activity/screens/activity_feed_screen.dart';
import '../assignments/screens/assignments_list_screen.dart';
import '../documents/screens/documents_screen.dart';
import '../grades/screens/grades_screen.dart';
import '../members/screens/members_screen.dart';
import '../settings/screens/class_settings_screen.dart';
import '../shared/providers/classroom_session_provider.dart';
import '../shared/widgets/classroom_error_view.dart';
import '../submissions/screens/submissions_hub_screen.dart';

enum ClassDetailTab {
  activity(Icons.campaign_outlined, 'Posts'),
  assignments(Icons.assignment_outlined, 'Assignments'),
  submissions(Icons.upload_file_outlined, 'Submissions'),
  documents(Icons.folder_copy_outlined, 'Documents'),
  grades(Icons.grade_outlined, 'Grades'),
  members(Icons.people_outline, 'Members'),
  settings(Icons.settings_outlined, 'Settings');

  const ClassDetailTab(this.icon, this.label);
  final IconData icon;
  final String label;
}

class ClassDetailShell extends ConsumerStatefulWidget {
  const ClassDetailShell({super.key, required this.classId});

  final String classId;

  @override
  ConsumerState<ClassDetailShell> createState() => _ClassDetailShellState();
}

class _ClassDetailShellState extends ConsumerState<ClassDetailShell>
    with TickerProviderStateMixin {
  TabController? _tabController;
  List<ClassDetailTab> _visibleTabs = ClassDetailTab.values;

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  void _ensureTabController(int length) {
    if (_tabController != null && _tabController!.length == length) return;
    _tabController?.dispose();
    _tabController = TabController(length: length, vsync: this);
  }

  Widget _tabBody(ClassDetailTab tab) {
    switch (tab) {
      case ClassDetailTab.activity:
        return ActivityFeedScreen(classId: widget.classId);
      case ClassDetailTab.assignments:
        return AssignmentsListScreen(classId: widget.classId);
      case ClassDetailTab.submissions:
        return SubmissionsHubScreen(classId: widget.classId);
      case ClassDetailTab.documents:
        return DocumentsScreen(classId: widget.classId);
      case ClassDetailTab.grades:
        return GradesScreen(classId: widget.classId);
      case ClassDetailTab.members:
        return MembersScreen(classId: widget.classId);
      case ClassDetailTab.settings:
        return ClassSettingsScreen(classId: widget.classId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(classroomSessionProvider(widget.classId));

    return session.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Class')),
        body: ClassroomErrorView(
          error: e,
          onRetry: () => ref.invalidate(classroomSessionProvider(widget.classId)),
        ),
      ),
      data: (data) {
        _visibleTabs = ClassDetailTab.values.where((tab) {
          if (tab == ClassDetailTab.settings) return data.isTeacher;
          return true;
        }).toList();
        _ensureTabController(_visibleTabs.length);
        final controller = _tabController!;

        return Scaffold(
          appBar: AppBar(
            title: Text(data.classroom.name),
            flexibleSpace: Container(
              decoration: const BoxDecoration(
                gradient: VirtualClassTheme.primaryGradient,
              ),
            ),
            bottom: TabBar(
              controller: controller,
              isScrollable: true,
              tabs: _visibleTabs
                  .map((t) => Tab(icon: Icon(t.icon), text: t.label))
                  .toList(),
            ),
          ),
          body: TabBarView(
            controller: controller,
            children: _visibleTabs.map(_tabBody).toList(),
          ),
        );
      },
    );
  }
}
