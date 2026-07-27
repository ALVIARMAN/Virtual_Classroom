import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/style/activity_styles.dart';
import '../../core/style/virtual_class_theme.dart';
import '../../widgets/header_gradient.dart';
import '../../widgets/app_bar_action.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/websocket_service.dart';
import '../../models/app_models.dart';
import '../../services/api_service.dart';
import '../../widgets/virtual_class_card.dart';
import '../classroom/assignments/screens/assignment_detail_screen.dart';
import '../classroom/submissions/screens/submission_detail_screen.dart';
import '../classroom/submissions/screens/teacher_submission_list_screen.dart';
import '../classroom/class_detail_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final api = ApiService();
  List<AppNotification> notifications = [];
  int unreadCount = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    WebSocketService.instance.addEventListener('notification', _onNotification);
    _load();
  }

  @override
  void dispose() {
    WebSocketService.instance.removeEventListener('notification', _onNotification);
    super.dispose();
  }

  void _onNotification(String event, Map<String, dynamic> payload) {
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        api.getNotifications(),
        api.getUnreadNotificationCount(),
      ]);
      if (!mounted) return;
      setState(() {
        notifications = (results[0] as List)
            .map((item) => AppNotification.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
        unreadCount = results[1] as int;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      _showError(e);
    }
  }

  Future<void> _open(AppNotification notification) async {
    try {
      if (!notification.isRead) {
        await api.markNotificationRead(notification.id);
      }
      if (!mounted) return;

      final link = notification.relativeLink;
      final assignmentMatch = RegExp(r'assignments/(\d+)').firstMatch(link);
      final submissionMatch = RegExp(r'submissions/(\d+)').firstMatch(link);
      final classroomMatch = RegExp(r'class(?:rooms)?/(\d+)').firstMatch(link);

      final classId = classroomMatch?.group(1);
      final assignmentId = assignmentMatch?.group(1);
      final submissionId = submissionMatch?.group(1);

      if (submissionId != null && assignmentId != null) {
        final me = await api.getMe();
        final isTeacher = me['role'] == 'TEACHER' || me['role'] == 'ORG_ADMIN';

        if (isTeacher) {
          final assignmentData = await api.getAssignment(assignmentId);
          final assignment = Assignment.fromJson(assignmentData);
          // For now, navigating to the list of submissions for that assignment is safer 
          // as we need to fetch the full submission object to show details.
          if (!mounted) return;
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TeacherSubmissionListScreen(assignment: assignment),
            ),
          );
        } else {
          // If a student gets a submission notification (unlikely based on current logic but possible), 
          // go to their submission detail.
          final assignmentData = await api.getAssignment(assignmentId);
          final assignment = Assignment.fromJson(assignmentData);
          final submissionData = await api.getMySubmission(assignmentId);
          if (submissionData != null && mounted) {
            final submission = Submission.fromJson(submissionData);
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SubmissionDetailScreen(
                  assignment: assignment,
                  submission: submission,
                  classId: assignment.classroomId,
                  isTeacher: false,
                ),
              ),
            );
          }
        }
      } else if (assignmentId != null) {
        final me = await api.getMe();
        final isTeacher = me['role'] == 'TEACHER' || me['role'] == 'ORG_ADMIN';
        final assignmentData = await api.getAssignment(assignmentId);
        final assignment = Assignment.fromJson(assignmentData);

        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AssignmentDetailScreen(
              assignment: assignment,
              classId: assignment.classroomId,
              isTeacher: isTeacher,
            ),
          ),
        );
      } else if (classId != null) {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ClassDetailScreen(classId: classId)),
        );
      }

      await _load();
    } catch (e) {
      _showError(e);
    }
  }

  void _showError(Object error) {
    final message = error is ApiException ? error.message : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(unreadCount > 0 ? 'Activity ($unreadCount)' : 'Activity'),
        flexibleSpace: const HeaderGradient(),
        actions: [
          AppBarAction(
            onPressed: _load,
            icon: Icons.refresh,
            tooltip: 'Refresh',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: notifications.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 180),
                        Icon(Icons.notifications_outlined, size: 72),
                        SizedBox(height: 16),
                        Center(child: Text('No activity yet')),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: notifications.length,
                      itemBuilder: (context, index) {
                        final notification = notifications[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: VirtualClassCard(
                            padding: EdgeInsets.zero,
                            onTap: () => _open(notification),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: ActivityStyles.getTypeColor(notification.type, context).withAlpha(25),
                                child: Icon(
                                  ActivityStyles.getTypeIcon(notification.type),
                                  color: ActivityStyles.getTypeColor(notification.type, context),
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                notification.title,
                                style: ActivityStyles.getTitleStyle(context, isRead: notification.isRead),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 2),
                                  Text(
                                    notification.body,
                                    style: ActivityStyles.getBodyStyle(context),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (notification.createdAt != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      DateFormat('MMM d, h:mm a').format(notification.createdAt!.toLocal()),
                                      style: ActivityStyles.getDateStyle(context),
                                    ),
                                  ],
                                ],
                              ),
                              isThreeLine: true,
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
