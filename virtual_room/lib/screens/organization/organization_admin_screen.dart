import 'package:flutter/material.dart';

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
      setState(() => loading = false);
      return;
    }
    try {
      final results = await Future.wait([
        api.getDepartments(id),
        api.getAcademicSessions(id),
      ]);
      if (!mounted) return;
      setState(() {
        departments = results[0];
        sessions = results[1];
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
        _DialogField('Domain', domainCtrl),
      ],
    );
    if (!saved) return;
    try {
      await api.registerOrganization(name: nameCtrl.text, domain: domainCtrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Organization registered')));
      Navigator.pop(context);
    } catch (e) {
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

  Future<void> _createSession() async {
    final id = orgId;
    if (id == null) return;
    final nameCtrl = TextEditingController();
    final saved = await _simpleDialog(
      title: 'New Academic Session',
      fields: [_DialogField('Name', nameCtrl)],
    );
    if (!saved) return;
    try {
      await api.createAcademicSession(
        organizationId: id,
        name: nameCtrl.text,
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 365)),
      );
      await _load();
    } catch (e) {
      _showError(e);
    }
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
                  _section('Departments', departments),
                  const SizedBox(height: 16),
                  _section('Academic Sessions', sessions),
                ],
              ],
            ),
    );
  }

  Widget _section(String title, List<dynamic> items) {
    return VirtualClassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (items.isEmpty)
            const Text('No items yet')
          else
            for (final item in items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text((item as Map)['name']?.toString() ?? 'Untitled'),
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
