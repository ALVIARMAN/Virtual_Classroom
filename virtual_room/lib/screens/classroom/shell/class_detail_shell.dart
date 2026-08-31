import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/style/virtual_class_theme.dart';
import '../../../widgets/header_gradient.dart';
import '../../../widgets/app_bar_action.dart';
import '../activity/screens/activity_feed_screen.dart';
import '../assignments/screens/assignments_list_screen.dart';
import '../documents/screens/documents_screen.dart';
import '../grades/screens/grades_screen.dart';
import '../members/screens/members_screen.dart';
import '../settings/screens/class_settings_screen.dart';
import '../shared/providers/classroom_session_provider.dart';
import '../shared/widgets/classroom_error_view.dart';
import '../submissions/screens/submissions_hub_screen.dart';
import 'package:virtual_room/core/config/app_config.dart';
import '../../../services/api_service.dart';
import '../../meeting/call_screen.dart';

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

  Future<void> _startClassMeeting() async {
    try {
      final api = ApiService();
      final meeting = await api.createMeeting(
        type: 'CLASSROOM',
        classroomId: widget.classId,
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CallScreen(
              roomUrl: liveKitUrl,
              token: meeting['token'],
              roomName: meeting['room_name'],
              meetingId: meeting['id'],
              isTeacher: true,
            ),
          ),
        );
      }
      // Refresh active meeting provider
      ref.invalidate(activeMeetingProvider(widget.classId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _joinClassMeeting(Map<String, dynamic> meeting) async {
    try {
      final api = ApiService();
      final session = ref.read(classroomSessionProvider(widget.classId)).value;
      await api.joinMeeting(meeting['id']);

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CallScreen(
              roomUrl: liveKitUrl,
              token: meeting['token'],
              roomName: meeting['room_name'],
              meetingId: meeting['id'],
              isTeacher: session?.isTeacher ?? false,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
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
    final theme = Theme.of(context);
    final session = ref.watch(classroomSessionProvider(widget.classId));
    final activeMeeting = ref.watch(activeMeetingProvider(widget.classId));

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
            title: Text(
              data.classroom.name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            foregroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            flexibleSpace: const HeaderGradient(),
            actions: [
              activeMeeting.when(
                data: (meeting) {
                  if (meeting != null) {
                    return AppBarAction(
                      onPressed: () => _joinClassMeeting(meeting),
                      icon: Icons.video_call_rounded,
                      tooltip: 'Join Meeting',
                      color: Colors.greenAccent,
                    );
                  }
                  if (data.isTeacher) {
                    return AppBarAction(
                      onPressed: _startClassMeeting,
                      icon: Icons.video_call_rounded,
                      tooltip: 'Start Meeting',
                    );
                  }
                  return const SizedBox.shrink();
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.only(right: 16.0),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                error: (_, __) => const SizedBox.shrink(),
              ),
              const SizedBox(width: 8),
            ],
            bottom: TabBar(
              controller: controller,
              isScrollable: true,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
              indicator: UnderlineTabIndicator(
                borderSide: const BorderSide(
                  color: Colors.white,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              tabs: _visibleTabs
                  .map(
                    (t) => Tab(
                      icon: Icon(t.icon),
                      text: t.label,
                    ),
                  )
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
