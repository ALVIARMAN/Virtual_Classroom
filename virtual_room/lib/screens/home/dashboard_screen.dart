import 'package:flutter/material.dart';
import '../../widgets/header_gradient.dart';
import '../../widgets/app_bar_action.dart';
import '../../services/api_service.dart';
import '../../core/network/websocket_service.dart';
import '../../models/classroom.dart';
import '../../widgets/virtual_class_card.dart';
import '../../widgets/virtual_class_button.dart';
import '../../widgets/glass_card.dart';
import '../classroom/class_detail_screen.dart';
import '../classroom/create_class_screen.dart';
import '../classroom/join_class_screen.dart';
import '../../widgets/virtual_class_avatar.dart';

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
                onRefresh: () async => _loadClasses(),
                child: CustomScrollView(
                  slivers: [
                    // Welcome Section
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 120, 16, 24),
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

                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: GlassCard(
                          child: Column(
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.assignment_outlined,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                title: const Text('Welcome to Virtual Class', 
                                  style: TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: const Text('Get started by creating your first class'),
                                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                              ),
                            ],
                          ),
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
