import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../models/user.dart';
import '../../widgets/header_gradient.dart';
import '../../services/api_service.dart';
import '../../widgets/virtual_class_card.dart';

class OrganizationAdminScreen extends StatefulWidget {
  const OrganizationAdminScreen({super.key, required this.user});

  final User user;

  @override
  State<OrganizationAdminScreen> createState() => _OrganizationAdminScreenState();
}

class _OrganizationAdminScreenState extends State<OrganizationAdminScreen> {
  final api = ApiService();
  List<dynamic> departments = [];
  List<dynamic> sessions = [];
  List<dynamic> members = [];
  bool loading = true;

  String? get orgId => widget.user.organizationId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = orgId;
    if (id == null) {
      if (mounted) setState(() => loading = false);
      return;
    }
    try {
      if (!loading) setState(() => loading = true);
      final results = await Future.wait([
        api.getDepartments(id),
        api.getAcademicSessions(id),
        api.getOrganizationMembers(),
      ]);
      if (!mounted) return;
      setState(() {
        departments = results[0];
        sessions = results[1];
        members = results[2];
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      _showError(e);
    }
  }

  Future<void> _registerOrg() async {
    final nameCtrl = TextEditingController();
    final domainCtrl = TextEditingController();
    final saved = await _simpleDialog(
      title: 'Register Organization',
      fields: [
        _DialogField('Name', nameCtrl),
        _DialogField('Domain (e.g. university.edu)', domainCtrl),
      ],
    );
    if (!saved) return;
    try {
      setState(() => loading = true);
      await api.registerOrganization(name: nameCtrl.text, domain: domainCtrl.text);
      // Refresh user profile to get new orgId
      final me = await api.getMe();
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Organization registered')));
      
      // Update local state with new user info
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => OrganizationAdminScreen(user: User.fromJson(me))),
      );
    } catch (e) {
      if (mounted) setState(() => loading = false);
      _showError(e);
    }
  }

  Future<void> _invite() async {
    final emailCtrl = TextEditingController();
    String role = 'STUDENT';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Invite User'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
              DropdownButtonFormField<String>(
                value: role,
                items: const [
                  DropdownMenuItem(value: 'STUDENT', child: Text('Student')),
                  DropdownMenuItem(value: 'TEACHER', child: Text('Teacher')),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => role = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Invite')),
          ],
        ),
      ),
    );
    if (saved != true) return;
    try {
      await api.inviteOrganizationUser(email: emailCtrl.text, role: role);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invitation sent')));
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _createDepartment() async {
    final id = orgId;
    if (id == null) return;
    final nameCtrl = TextEditingController();
    final saved = await _simpleDialog(
      title: 'New Department',
      fields: [_DialogField('Name', nameCtrl)],
    );
    if (!saved) return;
    try {
      await api.createDepartment(organizationId: id, name: nameCtrl.text);
      await _load();
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _editDepartment(Map<String, dynamic> dept) async {
    final id = orgId;
    if (id == null) return;
    final nameCtrl = TextEditingController(text: dept['name']);
    final saved = await _simpleDialog(
      title: 'Edit Department',
      fields: [_DialogField('Name', nameCtrl)],
    );
    if (!saved) return;
    try {
      await api.updateDepartment(
        organizationId: id,
        departmentId: dept['id'].toString(),
        name: nameCtrl.text,
      );
      await _load();
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _deleteDepartment(Map<String, dynamic> dept) async {
    final id = orgId;
    if (id == null) return;
    final confirm = await _confirmDialog('Delete Department', 'Are you sure you want to delete ${dept['name']}?');
    if (confirm != true) return;
    try {
      await api.deleteDepartment(organizationId: id, departmentId: dept['id'].toString());
      await _load();
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _createSession() async {
    final id = orgId;
    if (id == null) return;
    final nameCtrl = TextEditingController();
    DateTime start = DateTime.now();
    DateTime end = DateTime.now().add(const Duration(days: 365));

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Academic Session'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Session Name (e.g. Fall 2026)')),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Start Date'),
                subtitle: Text(DateFormat('yyyy-MM-dd').format(start)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: start,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setDialogState(() => start = picked);
                },
              ),
              ListTile(
                title: const Text('End Date'),
                subtitle: Text(DateFormat('yyyy-MM-dd').format(end)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: end,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setDialogState(() => end = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
          ],
        ),
      ),
    );

    if (saved != true) return;
    try {
      await api.createAcademicSession(
        organizationId: id,
        name: nameCtrl.text,
        startDate: start,
        endDate: end,
      );
      await _load();
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _editSession(Map<String, dynamic> session) async {
    final id = orgId;
    if (id == null) return;
    final nameCtrl = TextEditingController(text: session['name']);
    DateTime start = DateTime.parse(session['start_date']);
    DateTime end = DateTime.parse(session['end_date']);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Academic Session'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Session Name')),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Start Date'),
                subtitle: Text(DateFormat('yyyy-MM-dd').format(start)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: start,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setDialogState(() => start = picked);
                },
              ),
              ListTile(
                title: const Text('End Date'),
                subtitle: Text(DateFormat('yyyy-MM-dd').format(end)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: end,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setDialogState(() => end = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
          ],
        ),
      ),
    );

    if (saved != true) return;
    try {
      await api.updateAcademicSession(
        organizationId: id,
        sessionId: session['id'].toString(),
        name: nameCtrl.text,
        startDate: start,
        endDate: end,
      );
      await _load();
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _deleteSession(Map<String, dynamic> session) async {
    final id = orgId;
    if (id == null) return;
    final confirm = await _confirmDialog('Delete Session', 'Are you sure you want to delete ${session['name']}?');
    if (confirm != true) return;
    try {
      await api.deleteAcademicSession(organizationId: id, sessionId: session['id'].toString());
      await _load();
    } catch (e) {
      _showError(e);
    }
  }

  Future<bool?> _confirmDialog(String title, String body) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<bool> _simpleDialog({
    required String title,
    required List<_DialogField> fields,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final field in fields)
                  TextField(
                    controller: field.controller,
                    decoration: InputDecoration(labelText: field.label),
                  ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
            ],
          ),
        ) ??
        false;
  }

  void _showError(Object error) {
    final message = error is ApiException ? error.message : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final id = orgId;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Organization Admin'),
        flexibleSpace: const HeaderGradient(),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (id == null)
                  VirtualClassCard(
                    child: ListTile(
                      leading: const Icon(Icons.business_outlined),
                      title: const Text('Register an organization'),
                      onTap: _registerOrg,
                    ),
                  )
                else ...[
                  VirtualClassCard(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.mail_outline),
                          title: const Text('Invite user'),
                          onTap: _invite,
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.account_tree_outlined),
                          title: const Text('Create department'),
                          onTap: _createDepartment,
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.school_outlined),
                          title: const Text('Create academic session'),
                          onTap: _createSession,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _section(
                    title: 'Departments',
                    items: departments,
                    onEdit: (item) => _editDepartment(Map<String, dynamic>.from(item as Map)),
                    onDelete: (item) => _deleteDepartment(Map<String, dynamic>.from(item as Map)),
                    icon: Icons.account_tree_outlined,
                  ),
                  const SizedBox(height: 16),
                  _section(
                    title: 'Academic Sessions',
                    items: sessions,
                    onEdit: (item) => _editSession(Map<String, dynamic>.from(item as Map)),
                    onDelete: (item) => _deleteSession(Map<String, dynamic>.from(item as Map)),
                    icon: Icons.calendar_month_outlined,
                    subtitleBuilder: (item) => '${(item as Map)['start_date']} to ${item['end_date']}',
                  ),
                  const SizedBox(height: 16),
                  _membersSection(),
                  const SizedBox(height: 32),
                ],
              ],
            ),
    );
  }

  Widget _section({
    required String title,
    required List<dynamic> items,
    required Function(dynamic) onEdit,
    required Function(dynamic) onDelete,
    required IconData icon,
    String Function(dynamic)? subtitleBuilder,
  }) {
    return VirtualClassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
            ],
          ),
          const Divider(),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('No $title found.', style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)),
            )
          else
            for (final item in items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text((item as Map)['name']?.toString() ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: subtitleBuilder != null ? Text(subtitleBuilder(item)) : null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => onEdit(item)),
                    IconButton(icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent), onPressed: () => onDelete(item)),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _membersSection() {
    final theme = Theme.of(context);
    return VirtualClassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Organization Members', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              Text('${members.length} total', style: theme.textTheme.bodySmall),
            ],
          ),
          const Divider(),
          if (members.isEmpty)
            const Text('No members found.')
          else
            for (final member in members.take(10))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text((member as Map)['full_name']?.toString()[0] ?? 'U'),
                ),
                title: Text(member['full_name'] ?? 'Unknown'),
                subtitle: Text('${member['email']} • ${member['role']}'),
              ),
          if (members.length > 10)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('...and ${members.length - 10} more', style: theme.textTheme.bodySmall),
            ),
        ],
      ),
    );
  }
}

class _DialogField {
  final String label;
  final TextEditingController controller;

  _DialogField(this.label, this.controller);
}
