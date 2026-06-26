import 'package:flutter/material.dart';

import '../../config/virtual_class_theme.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/websocket_service.dart';
import '../../models/app_models.dart';
import '../../models/user.dart';
import '../../services/api_service.dart';
import '../../widgets/virtual_class_card.dart';
import '../auth/login_screen.dart';
import '../calendar/calendar_screen.dart';
import '../organization/organization_admin_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final api = ApiService();
  User? user;
  List<GradeTrendPoint> gradeTrend = [];
  bool loading = true;

  bool get canAdminOrg =>
      user?.role == 'ORG_ADMIN' || user?.role == 'SUPER_ADMIN';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        api.getMe(),
        api.getMyGradeTrend().catchError((_) => <dynamic>[]),
      ]);
      if (!mounted) return;
      setState(() {
        user = User.fromJson(results[0] as Map<String, dynamic>);
        gradeTrend = (results[1] as List)
            .map((item) => GradeTrendPoint.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      _showError(e);
    }
  }

  Future<void> _logout(BuildContext context) async {
    await api.logout();
    await WebSocketService.instance.disconnect();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _editProfile() async {
    final current = user;
    if (current == null) return;
    final fullNameCtrl = TextEditingController(text: current.fullName);
    final usernameCtrl = TextEditingController(text: current.username ?? '');
    final avatarCtrl = TextEditingController(text: current.avatarUrl ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: fullNameCtrl, decoration: const InputDecoration(labelText: 'Full name')),
              TextField(controller: usernameCtrl, decoration: const InputDecoration(labelText: 'Username')),
              TextField(controller: avatarCtrl, decoration: const InputDecoration(labelText: 'Avatar URL')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved != true) return;
    try {
      await api.updateMe(
        fullName: fullNameCtrl.text,
        username: usernameCtrl.text,
        avatarUrl: avatarCtrl.text,
      );
      await _load();
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _joinOrganization() async {
    final ctrl = TextEditingController();
    final domain = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Join Organization'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Organization domain'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text), child: const Text('Join')),
        ],
      ),
    );
    if (domain == null || domain.trim().isEmpty) return;
    try {
      await api.joinOrganization(domain);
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
    final current = user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: VirtualClassTheme.primaryGradient,
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  VirtualClassCard(
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 44,
                          backgroundImage: current?.avatarUrl?.isNotEmpty == true
                              ? NetworkImage(current!.avatarUrl!)
                              : null,
                          child: current?.avatarUrl?.isNotEmpty == true
                              ? null
                              : const Icon(Icons.person, size: 44),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          current?.fullName.isNotEmpty == true ? current!.fullName : current?.email ?? '',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          '${current?.role ?? ''} • ${current?.email ?? ''}',
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  VirtualClassCard(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: const Text('Edit Profile'),
                          onTap: _editProfile,
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.business_outlined),
                          title: const Text('Join Organization'),
                          subtitle: Text(current?.organizationId == null
                              ? 'No organization'
                              : 'Organization ${current!.organizationId}'),
                          onTap: _joinOrganization,
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.calendar_month_outlined),
                          title: const Text('Calendar'),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CalendarScreen()),
                          ),
                        ),
                        if (canAdminOrg || current?.organizationId == null) ...[
                          const Divider(),
                          ListTile(
                            leading: const Icon(Icons.admin_panel_settings_outlined),
                            title: Text(current?.organizationId == null
                                ? 'Register Organization'
                                : 'Organization Admin'),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => OrganizationAdminScreen(user: current!)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  VirtualClassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Grade Trend', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        if (gradeTrend.isEmpty)
                          const Text('No grade data yet')
                        else
                          for (final point in gradeTrend.take(5))
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(point.label.isEmpty ? 'Grade' : point.label),
                              trailing: Text(point.value.toString()),
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  VirtualClassCard(
                    child: ListTile(
                      leading: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
                      title: Text('Sign Out', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      onTap: () => _logout(context),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
