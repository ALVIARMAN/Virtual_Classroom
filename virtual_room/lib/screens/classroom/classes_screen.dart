import 'package:flutter/material.dart';
import '../../widgets/header_gradient.dart';
import '../../services/api_service.dart';
import '../../core/network/websocket_service.dart';
import '../../models/classroom.dart';
import '../../widgets/virtual_class_card.dart';
import '../../widgets/virtual_class_button.dart';
import '../../widgets/glass_card.dart';
import 'class_detail_screen.dart';
import 'create_class_screen.dart';
import 'join_class_screen.dart';
import '../../widgets/virtual_class_avatar.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  final api = ApiService();
  List<Classroom> classes = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadClasses();
    WebSocketService.instance.addEventListener('classroom_updated', _onClassroomUpdated);
  }

  @override
  void dispose() {
    WebSocketService.instance.removeEventListener('classroom_updated', _onClassroomUpdated);
    super.dispose();
  }

  void _onClassroomUpdated(String event, Map<String, dynamic> payload) {
    if (mounted) {
      _loadClasses();
    }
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
    final theme = Theme.of(context);
    final isWide = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Classes'),
        flexibleSpace: const HeaderGradient(),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () {
              // TODO: Implement search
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
              theme.colorScheme.primary.withValues(alpha: 0.1),
              theme.colorScheme.surface,
            ],
          ),
        ),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () async => _loadClasses(),
                child: classes.isEmpty
                    ? CustomScrollView(
                        slivers: [
                          SliverFillRemaining(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(32),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.class_rounded,
                                      size: 80,
                                      color: theme.colorScheme.primary.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                    'No classes yet',
                                    style: theme.textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Create or join a class to get started',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                                    ),
                                  ),
                                  const SizedBox(height: 40),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 40),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: VirtualClassButton(
                                            text: 'Create',
                                            icon: Icons.add_rounded,
                                            onPressed: () => Navigator.push(
                                              context,
                                              MaterialPageRoute(builder: (_) => const CreateClassScreen()),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: VirtualClassButton(
                                            text: 'Join',
                                            icon: Icons.group_add_rounded,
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
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : GridView.builder(
                        padding: EdgeInsets.fromLTRB(
                          16, 
                          MediaQuery.of(context).padding.top + kToolbarHeight + 16, 
                          16, 
                          100
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: MediaQuery.of(context).size.width > 900
                              ? 4
                              : isWide
                                  ? 3
                                  : 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.95,
                        ),
                        itemCount: classes.length,
                        itemBuilder: (context, index) {
                          final classroom = classes[index];
                          return GlassCard(
                            padding: EdgeInsets.zero,
                            borderRadius: BorderRadius.circular(24),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ClassDetailScreen(classId: classroom.id),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: theme.colorScheme.primary.withValues(alpha: 0.2),
                                      width: 2,
                                    ),
                                  ),
                                  child: VirtualClassAvatar(
                                    name: classroom.name,
                                    imageUrl: classroom.logoUrl,
                                    radius: 32,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    classroom.name,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    classroom.code,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.primary,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 72),
        child: FloatingActionButton.extended(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              builder: (context) => Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VirtualClassButton(
                      text: 'Create Class',
                      icon: Icons.add,
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CreateClassScreen()),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    VirtualClassButton(
                      text: 'Join Class',
                      icon: Icons.group_add,
                      isSecondary: true,
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const JoinClassScreen()),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Add Class'),
        ),
      ),
    );
  }
}
