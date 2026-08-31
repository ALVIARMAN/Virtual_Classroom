import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../models/user.dart';
import '../../../services/api_service.dart';
import '../../../widgets/header_gradient.dart';
import '../data/chat_repository.dart';
import '../models/chat_models.dart';
import '../widgets/chat_avatar.dart';

class GroupSettingsScreen extends ConsumerStatefulWidget {
  final Conversation conversation;
  final User? me;

  const GroupSettingsScreen({
    super.key,
    required this.conversation,
    required this.me,
  });

  @override
  ConsumerState<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends ConsumerState<GroupSettingsScreen> {
  final chatRepo = ChatRepository();
  final api = ApiService();
  late TextEditingController _nameCtrl;
  late Conversation _conv;
  bool _savingName = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _conv = widget.conversation;
    _nameCtrl = TextEditingController(text: _conv.name);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _rename() async {
    final newName = _nameCtrl.text.trim();
    if (newName.isEmpty || newName == _conv.name) return;

    setState(() => _savingName = true);
    try {
      final updated = await chatRepo.renameConversation(_conv.id, newName);
      setState(() {
        _conv = updated;
        _savingName = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Group renamed successfully')),
      );
    } catch (e) {
      setState(() => _savingName = false);
      _showError(e);
    }
  }

  Future<void> _removeMember(User user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text('Are you sure you want to remove ${user.fullName} from the group?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _loading = true);
    try {
      await chatRepo.removeMember(_conv.id, user.id);
      // Refresh conversation to get updated member list
      final all = await chatRepo.getConversations();
      final updated = all.firstWhere((c) => c.id == _conv.id);
      setState(() {
        _conv = updated;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      _showError(e);
    }
  }

  Future<void> _addMembers() async {
    final List<User>? result = await showModalBottomSheet<List<User>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AddMembersSheet(existingIds: _conv.participants.map((p) => p.id).toList()),
    );

    if (result == null || result.isEmpty) return;

    setState(() => _loading = true);
    try {
      final updated = await chatRepo.addMembers(
        _conv.id,
        result.map((u) => int.parse(u.id)).toList(),
      );
      setState(() {
        _conv = updated;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      _showError(e);
    }
  }

  Future<void> _leaveGroup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Group'),
        content: const Text('Are you sure you want to leave this group?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _loading = true);
    try {
      await chatRepo.leaveConversation(_conv.id);
      if (mounted) Navigator.pop(context, 'left');
    } catch (e) {
      setState(() => _loading = false);
      _showError(e);
    }
  }

  Future<void> _deleteGroup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Group'),
        content: const Text('Are you sure you want to delete this group for everyone?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _loading = true);
    try {
      await chatRepo.deleteConversation(_conv.id);
      if (mounted) Navigator.pop(context, 'deleted');
    } catch (e) {
      setState(() => _loading = false);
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
      appBar: AppBar(
        title: const Text('Group Settings'),
        flexibleSpace: const HeaderGradient(),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context, _conv),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: ChatAvatar(
                    name: _conv.title,
                    imageUrl: _conv.avatarUrl,
                    isGroup: true,
                    radius: 50,
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Group Name',
                    suffixIcon: _savingName
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : IconButton(
                            icon: const Icon(Icons.check),
                            onPressed: _rename,
                          ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Members (${_conv.participants.length})',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    TextButton.icon(
                      onPressed: _addMembers,
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Card(
                  elevation: 0,
                  color: theme.colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _conv.participants.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, indent: 70),
                    itemBuilder: (context, index) {
                      final user = _conv.participants[index];
                      final isMe = user.id == widget.me?.id;
                      return ListTile(
                        leading: ChatAvatar(
                          name: user.fullName,
                          imageUrl: user.avatarUrl,
                          radius: 20,
                        ),
                        title: Text(
                          user.fullName + (isMe ? ' (You)' : ''),
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        subtitle: Text(user.email, style: const TextStyle(fontSize: 12)),
                        trailing: isMe
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.person_remove_outlined, size: 20),
                                color: theme.colorScheme.error,
                                onPressed: () => _removeMember(user),
                              ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 40),
                ElevatedButton.icon(
                  onPressed: _leaveGroup,
                  icon: const Icon(Icons.logout),
                  label: const Text('Leave Group'),
                  style: ElevatedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    backgroundColor: theme.colorScheme.errorContainer,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _deleteGroup,
                  icon: const Icon(Icons.delete_forever),
                  label: const Text('Delete Group for Everyone'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(color: theme.colorScheme.error),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
    );
  }
}

class _AddMembersSheet extends StatefulWidget {
  final List<String> existingIds;
  const _AddMembersSheet({required this.existingIds});

  @override
  State<_AddMembersSheet> createState() => _AddMembersSheetState();
}

class _AddMembersSheetState extends State<_AddMembersSheet> {
  final api = ApiService();
  final searchCtrl = TextEditingController();
  List<User> users = [];
  final Map<String, User> selectedUsers = {};
  bool loading = false;
  
  @override
  void initState() {
    super.initState();
    _search('');
  }

  Future<void> _search(String query) async {
    setState(() => loading = true);
    try {
      final res = await api.searchUsers(query: query);
      setState(() {
        users = res
            .map((item) => User.fromJson(Map<String, dynamic>.from(item as Map)))
            .where((u) => !widget.existingIds.contains(u.id))
            .toList();
        loading = false;
      });
    } catch (_) {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Text('Add Members', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  TextButton(
                    onPressed: selectedUsers.isEmpty ? null : () => Navigator.pop(context, selectedUsers.values.toList()),
                    child: const Text('Add Selected'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: searchCtrl,
                decoration: const InputDecoration(
                  hintText: 'Search people...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: _search,
              ),
            ),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final selected = selectedUsers.containsKey(user.id);
                        return CheckboxListTile(
                          value: selected,
                          onChanged: (_) {
                            setState(() {
                              if (selected) {
                                selectedUsers.remove(user.id);
                              } else {
                                selectedUsers[user.id] = user;
                              }
                            });
                          },
                          title: Text(user.fullName),
                          subtitle: Text(user.email),
                          secondary: ChatAvatar(name: user.fullName, imageUrl: user.avatarUrl, radius: 18),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
