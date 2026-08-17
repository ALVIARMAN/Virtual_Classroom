import 'package:flutter/material.dart';
import '../../core/network/api_exception.dart';
import '../../models/classroom.dart';
import '../../services/api_service.dart';
import '../../widgets/header_gradient.dart';
import '../../widgets/virtual_class_avatar.dart';
import '../../widgets/virtual_class_button.dart';
import '../../widgets/virtual_class_card.dart';

class AllClassesScreen extends StatefulWidget {
  const AllClassesScreen({super.key});

  @override
  State<AllClassesScreen> createState() => _AllClassesScreenState();
}

class _AllClassesScreenState extends State<AllClassesScreen> {
  final api = ApiService();
  List<Classroom> classrooms = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final res = await api.getAvailableClassrooms();
      if (!mounted) return;
      setState(() {
        classrooms = res.map((c) => Classroom.fromJson(c)).toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      _showError(e);
    }
  }

  Future<void> _enroll(Classroom classroom) async {
    try {
      await api.joinClassroom(classroom.code);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enrollment request sent for ${classroom.name}')),
      );
      _load();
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
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('All Available Classes'),
        flexibleSpace: const HeaderGradient(),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : classrooms.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.class_outlined, size: 64, color: theme.colorScheme.outline),
                      const SizedBox(height: 16),
                      Text(
                        'No classes available at the moment.',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: classrooms.length,
                    itemBuilder: (context, index) {
                      final classroom = classrooms[index];
                      final status = classroom.myEnrollmentStatus;
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: VirtualClassCard(
                          child: Row(
                            children: [
                              VirtualClassAvatar(
                                name: classroom.name,
                                imageUrl: classroom.logoUrl,
                                radius: 24,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      classroom.name,
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Teacher: ${classroom.createdByName ?? "Unknown"}',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    if (classroom.organizationName != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        'Org: ${classroom.organizationName}',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.primary.withOpacity(0.7),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              _buildActionButton(classroom, status, theme),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildActionButton(Classroom classroom, String? status, ThemeData theme) {
    if (status == 'APPROVED') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green.withOpacity(0.5)),
        ),
        child: const Text(
          'Joined',
          style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      );
    } else if (status == 'PENDING') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.orange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.orange.withOpacity(0.5)),
        ),
        child: const Text(
          'Pending',
          style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      );
    } else {
      return VirtualClassButton(
        text: 'Enroll',
        width: 80,
        onPressed: () => _enroll(classroom),
      );
    }
  }
}
