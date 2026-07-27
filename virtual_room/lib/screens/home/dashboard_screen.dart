import 'package:flutter/material.dart';
import '../../core/style/virtual_class_theme.dart';
import '../../widgets/header_gradient.dart';
import '../../widgets/app_bar_action.dart';
import '../../services/api_service.dart';
import '../../core/network/websocket_service.dart';
import '../../models/classroom.dart';
import '../../widgets/virtual_class_card.dart';
import '../../widgets/virtual_class_button.dart';
import '../classroom/class_detail_screen.dart';
import '../classroom/create_class_screen.dart';
import '../classroom/join_class_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final api = ApiService();
  List<Classroom> classes = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadClasses();
    _setupWs();
  }

  void _setupWs() {
    WebSocketService.instance.addEventListener('classroom_updated', _onClassroomUpdated);
  }

  void _onClassroomUpdated(String event, Map<String, dynamic> payload) {
    if (mounted) {
      _loadClasses();
    }
  }

  @override
  void dispose() {
    WebSocketService.instance.removeEventListener('classroom_updated', _onClassroomUpdated);
    super.dispose();
  }

  void _loadClasses() async {
    try {
      final res = await api.getClassrooms();
      setState(() {
        classes = res.map<Classroom>((c) => Classroom.fromJson(c)).toList();
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Virtual Room'),
        flexibleSpace: const HeaderGradient(),
        elevation: 0,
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
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async => _loadClasses(),
              child: CustomScrollView(
                slivers: [
                  // Welcome Section
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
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
                            child: VirtualClassButton(
                              text: 'Create Class',
                              icon: Icons.add,
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const CreateClassScreen()),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: VirtualClassButton(
                              text: 'Join Class',
                              icon: Icons.group_add,
                              isSecondary: true,
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const JoinClassScreen()),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),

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
                                  child: VirtualClassCard(
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ClassDetailScreen(classId: classroom.id),
                                      ),
                                    ),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: Theme.of(context).colorScheme.primary,
                                        child: Text(
                                          classroom.name[0].toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        classroom.name,
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                      subtitle: Text('Code: ${classroom.code}'),
                                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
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

                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: VirtualClassCard(
                        child: Column(
                          children: [
                            ListTile(
                              leading: Icon(
                                Icons.assignment_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              title: const Text('Welcome to Virtual Class'),
                              subtitle: const Text('Get started by creating your first class'),
                              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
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
