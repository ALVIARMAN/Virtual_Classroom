import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/style/virtual_class_theme.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/websocket_service.dart';
import '../../models/app_models.dart';
import '../../models/user.dart';
import '../../widgets/header_gradient.dart';
import '../../widgets/app_bar_action.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/virtual_class_avatar.dart';
import '../../widgets/virtual_class_card.dart';
import '../auth/login_screen.dart';
import '../calendar/calendar_screen.dart';
import '../organization/organization_admin_screen.dart';
import '../classroom/all_classes_screen.dart';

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
  bool updatingAvatar = false;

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
      ]).timeout(const Duration(seconds: 10));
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
    // Sign out from both Django and Supabase
    await AuthService().signOut();
    await api.logout();
    
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _pickAndUploadAvatar() async {
    final current = user;
    if (current == null || updatingAvatar) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    setState(() => updatingAvatar = true);
    try {
      await api.updateMe(
        fullName: current.fullName,
        username: current.username,
        avatarFile: result.files.first,
      );
      await _load();
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => updatingAvatar = false);
    }
  }

  Future<void> _editProfile() async {
    final current = user;
    if (current == null) return;
    final fullNameCtrl = TextEditingController(text: current.fullName);
    final usernameCtrl = TextEditingController(text: current.username ?? '');

    final result = await showDialog<dynamic>(
      context: context,
      useRootNavigator: true,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: fullNameCtrl,
                  decoration: const InputDecoration(labelText: 'Full name')),
              TextField(
                  controller: usernameCtrl,
                  decoration: const InputDecoration(labelText: 'Username')),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context, rootNavigator: true).pop('PICK_AVATAR'),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Change Avatar'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
              child: const Text('Save')),
        ],
      ),
    );

    if (result == 'PICK_AVATAR') {
      // Ensure dialog is definitely closed before starting picker
      await Future.delayed(const Duration(milliseconds: 100));
      await _pickAndUploadAvatar();
      return;
    }

    if (result != true) {
      if (mounted) setState(() => loading = false);
      return;
    }

    setState(() => loading = true);
    try {
      await api.updateMe(
        fullName: fullNameCtrl.text,
        username: usernameCtrl.text,
      );
    } catch (e) {
      _showError(e);
    } finally {
      await _load();
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _joinOrganization() async {
    final ctrl = TextEditingController();
    final domain = await showDialog<String>(
      context: context,
      useRootNavigator: true,
      builder: (context) => AlertDialog(
        title: const Text('Join Organization'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Organization domain'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context, rootNavigator: true).pop(), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context, rootNavigator: true).pop(ctrl.text), child: const Text('Join')),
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

  Future<void> _changeRole() async {
    final current = user;
    if (current == null) return;

    final selectedRole = await showDialog<String>(
      context: context,
      useRootNavigator: true,
      builder: (context) => AlertDialog(
        title: const Text('Change User Role'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Student'),
              leading: Radio<String>(
                value: 'STUDENT',
                groupValue: current.role,
                onChanged: (val) => Navigator.of(context, rootNavigator: true).pop(val),
              ),
              onTap: () => Navigator.of(context, rootNavigator: true).pop('STUDENT'),
            ),
            ListTile(
              title: const Text('Teacher'),
              leading: Radio<String>(
                value: 'TEACHER',
                groupValue: current.role,
                onChanged: (val) => Navigator.of(context, rootNavigator: true).pop(val),
              ),
              onTap: () => Navigator.of(context, rootNavigator: true).pop('TEACHER'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (selectedRole == null || selectedRole == current.role) return;

    setState(() => loading = true);
    try {
      await api.updateMe(
        fullName: current.fullName,
        role: selectedRole,
      );
      await _load();
    } catch (e) {
      _showError(e);
      if (mounted) setState(() => loading = false);
    }
  }

  void _showError(Object error) {
    final message = error is ApiException ? error.message : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final current = user;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Profile'),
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
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Header Section
                  VirtualClassCard(
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: theme.colorScheme.primary.withOpacity(0.2),
                                  width: 2,
                                ),
                              ),
                              child: VirtualClassAvatar(
                                radius: 50,
                                name: current?.fullName ?? 'User',
                                imageUrl: current?.avatarUrl,
                                loading: updatingAvatar,
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Material(
                                color: theme.colorScheme.primary,
                                shape: const CircleBorder(),
                                elevation: 4,
                                child: InkWell(
                                  onTap: _pickAndUploadAvatar,
                                  customBorder: const CircleBorder(),
                                  child: const Padding(
                                    padding: EdgeInsets.all(8),
                                    child: Icon(Icons.camera_alt, size: 20, color: Colors.white),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          current?.fullName.isNotEmpty == true ? current!.fullName : current?.email ?? '',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          current?.username != null ? '@${current!.username}' : 'No username set',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            current?.role ?? 'STUDENT',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Account Settings
                  Text(
                    'Account Settings',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  VirtualClassCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: const Text('Edit Profile Information'),
                          subtitle: const Text('Update your name and username'),
                          trailing: const Icon(Icons.chevron_right, size: 20),
                          onTap: _editProfile,
                        ),
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: const Icon(Icons.badge_outlined),
                          title: const Text('User Role'),
                          subtitle: Text('Current: ${current?.role ?? 'STUDENT'}'),
                          trailing: const Icon(Icons.chevron_right, size: 20),
                          onTap: _changeRole,
                        ),
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: const Icon(Icons.business_outlined),
                          title: const Text('Organization'),
                          subtitle: Text(current?.organizationId == null
                              ? 'Join your school or work'
                              : 'Connected to organization'),
                          trailing: const Icon(Icons.chevron_right, size: 20),
                          onTap: _joinOrganization,
                        ),
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: const Icon(Icons.calendar_month_outlined),
                          title: const Text('Schedule & Calendar'),
                          subtitle: const Text('View your classes and deadlines'),
                          trailing: const Icon(Icons.chevron_right, size: 20),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CalendarScreen()),
                          ),
                        ),
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: const Icon(Icons.list_alt_outlined),
                          title: const Text('All Classes'),
                          subtitle: const Text('Browse and enroll in available classes'),
                          trailing: const Icon(Icons.chevron_right, size: 20),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const AllClassesScreen()),
                          ),
                        ),
                        if (canAdminOrg || current?.organizationId == null) ...[
                          const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: Icon(Icons.admin_panel_settings_outlined, color: theme.colorScheme.secondary),
                            title: Text(current?.organizationId == null
                                ? 'Register Organization'
                                : 'Organization Admin'),
                            subtitle: Text(current?.organizationId == null
                                ? 'Create a workspace for your team'
                                : 'Manage your organization'),
                            trailing: const Icon(Icons.chevron_right, size: 20),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => OrganizationAdminScreen(user: current!)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Performance Section
                  Text(
                    'Academic Performance',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  VirtualClassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.trending_up, size: 20, color: theme.colorScheme.primary),
                            const SizedBox(width: 8),
                            Text('Grade Trend', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (gradeTrend.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Text(
                                'No grade data available yet.',
                                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                              ),
                            ),
                          )
                        else
                          ...gradeTrend.take(5).map((point) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        point.label.isEmpty ? 'Assignment' : point.label,
                                        style: const TextStyle(fontWeight: FontWeight.w500),
                                      ),
                                      const SizedBox(height: 4),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: point.percentage / 100,
                                          backgroundColor: theme.colorScheme.outlineVariant,
                                          minHeight: 6,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Text(
                                  '${point.value}/${point.maxPoints}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Sign Out
                  VirtualClassCard(
                    backgroundColor: theme.colorScheme.errorContainer.withOpacity(0.1),
                    onTap: () => _logout(context),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout, color: theme.colorScheme.error),
                        const SizedBox(width: 12),
                        Text(
                          'Sign Out',
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}
