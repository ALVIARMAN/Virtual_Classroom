import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/style/activity_styles.dart';
import '../../widgets/header_gradient.dart';
import '../../widgets/app_bar_action.dart';
import '../../services/api_service.dart';
import '../../core/network/websocket_service.dart';
import '../../models/classroom.dart';
import '../../models/app_models.dart';
import '../../widgets/virtual_class_card.dart';
import '../../widgets/virtual_class_button.dart';
import '../../widgets/glass_card.dart';
import '../classroom/class_detail_screen.dart';
import '../classroom/create_class_screen.dart';
import '../classroom/join_class_screen.dart';
import '../classroom/assignments/screens/assignment_detail_screen.dart';
import '../classroom/submissions/screens/submission_detail_screen.dart';
import '../classroom/submissions/screens/teacher_submission_list_screen.dart';
import '../../widgets/virtual_class_avatar.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final api = ApiService();
  List<Classroom> classes = [];
  List<AppNotification> recentActivities = [];
  bool isLoading = true;
  bool isLoadingActivity = true;

  @override
  void initState() {
    super.initState();
    _loadData();
    _setupWs();
  }

  void _setupWs() {
    WebSocketService.instance.addEventListener('classroom_updated', _onClassroomUpdated);
    WebSocketService.instance.addEventListener('notification', _onNotification);
  }

  void _onClassroomUpdated(String event, Map<String, dynamic> payload) {
    if (mounted) {
      _loadClasses();
    }
  }

  void _onNotification(String event, Map<String, dynamic> payload) {
    if (mounted) {
      _loadRecentActivity();
    }
  }

  @override
  void dispose() {
    WebSocketService.instance.removeEventListener('classroom_updated', _onClassroomUpdated);
    WebSocketService.instance.removeEventListener('notification', _onNotification);
    super.dispose();
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadClasses(),
      _loadRecentActivity(),
    ]);
  }

  Future<void> _loadClasses() async {
    try {
      final res = await api.getClassrooms();
      if (mounted) {
        setState(() {
          classes = res.map<Classroom>((c) => Classroom.fromJson(c)).toList();
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _loadRecentActivity() async {
    try {
      final res = await api.getNotifications();
      if (mounted) {
        setState(() {
          recentActivities = (res as List)
              .map((item) => AppNotification.fromJson(Map<String, dynamic>.from(item as Map)))
              .take(5)
              .toList();
          isLoadingActivity = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoadingActivity = false);
    }
  }

  Future<void> _handleActivityTap(AppNotification notification) async {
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
          if (!mounted) return;
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TeacherSubmissionListScreen(assignment: assignment),
            ),
          );
        } else {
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
      _loadRecentActivity();
    } catch (e) {
      debugPrint("Error handling activity tap: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Virtual Room'),
        flexibleSpace: const HeaderGradient(),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          AppBarAction(
            icon: Icons.search,
            onPressed: () {
              // TODO: Implement search
            },
          ),
          AppBarAction(
            icon: Icons.more_vert,
            onPressed: () {
              // TODO: Implement menu
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.surface,
            ],
          ),
        ),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () async => _loadData(),
                child: CustomScrollView(
                  slivers: [
                    // Welcome Section
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          16, 
                          MediaQuery.of(context).padding.top + kToolbarHeight + 24, 
                          16, 
                          24
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Good ${_getGreeting()}!',
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Here\'s what\'s happening in your classes',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Quick Actions
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: GlassCard(
                                padding: EdgeInsets.zero,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const CreateClassScreen()),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  child: Column(
                                    children: [
                                      Icon(Icons.add_circle_outline, 
                                        color: Theme.of(context).colorScheme.primary, size: 28),
                                      const SizedBox(height: 8),
                                      const Text('Create Class', 
                                        style: TextStyle(fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: GlassCard(
                                padding: EdgeInsets.zero,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const JoinClassScreen()),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  child: Column(
                                    children: [
                                      Icon(Icons.group_add_outlined, 
                                        color: Theme.of(context).colorScheme.secondary, size: 28),
                                      const SizedBox(height: 8),
                                      const Text('Join Class', 
                                        style: TextStyle(fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 32)),

                    // Classes Section
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Your Classes',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                // TODO: Navigate to all classes
                              },
                              child: const Text('View All'),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Classes List
                    classes.isEmpty
                        ? SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.class_outlined,
                                    size: 64,
                                    color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No classes yet',
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Create or join a class to get started',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final classroom = classes[index];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: GlassCard(
                                      padding: EdgeInsets.zero,
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ClassDetailScreen(classId: classroom.id),
                                        ),
                                      ),
                                      child: ListTile(
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        leading: VirtualClassAvatar(
                                          name: classroom.name,
                                          imageUrl: classroom.logoUrl,
                                          radius: 24,
                                        ),
                                        title: Text(
                                          classroom.name,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                        subtitle: Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Text('Code: ${classroom.code}', 
                                            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.7))),
                                        ),
                                        trailing: Icon(Icons.arrow_forward_ios, 
                                          size: 14, color: Theme.of(context).colorScheme.primary),
                                      ),
                                    ),
                                  );
                                },
                                childCount: classes.length,
                              ),
                            ),
                          ),

                    const SliverToBoxAdapter(child: SizedBox(height: 24)),

                    // Recent Activity Section
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Recent Activity',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    isLoadingActivity
                        ? const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(32),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          )
                        : recentActivities.isEmpty
                            ? SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.notifications_none_rounded,
                                        size: 48,
                                        color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'No recent activity',
                                        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : SliverPadding(
                                padding: const EdgeInsets.all(16),
                                sliver: SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final notification = recentActivities[index];
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: GlassCard(
                                          padding: EdgeInsets.zero,
                                          onTap: () => _handleActivityTap(notification),
                                          child: ListTile(
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            subtitle: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  notification.body,
                                                  style: ActivityStyles.getBodyStyle(context),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                if (notification.createdAt != null)
                                                  Text(
                                                    DateFormat('MMM d, h:mm a').format(notification.createdAt!.toLocal()),
                                                    style: ActivityStyles.getDateStyle(context),
                                                  ),
                                              ],
                                            ),
                                            trailing: const Icon(Icons.arrow_forward_ios, size: 12),
                                          ),
                                        ),
                                      );
                                    },
                                    childCount: recentActivities.length,
                                  ),
                                ),
                              ),
                    const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  ],
                ),
              ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }
}
