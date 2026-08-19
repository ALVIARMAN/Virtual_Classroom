import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../widgets/header_gradient.dart';
import '../../../models/user.dart';
import '../../../services/api_service.dart';
import '../data/chat_repository.dart';
import '../widgets/chat_avatar.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final api = ApiService();
  final chatRepo = ChatRepository();
  final nameCtrl = TextEditingController();
  final searchCtrl = TextEditingController();
  Timer? _debounce;
  List<User> users = [];
  final Map<String, User> selectedUsers = {};
  bool loading = true;
  bool creating = false;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    nameCtrl.dispose();
    searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _loadUsers());
  }

  Future<void> _loadUsers() async {
    setState(() => loading = true);
    try {
      final res = await api.searchUsers(query: searchCtrl.text);
      if (!mounted) return;
      setState(() {
        users = res
            .map((item) => User.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      _showError(e);
    }
  }

  void _toggleUser(User user) {
    setState(() {
      if (selectedUsers.containsKey(user.id)) {
        selectedUsers.remove(user.id);
      } else {
        selectedUsers[user.id] = user;
      }
    });
  }

  Future<void> _createGroup() async {
    final name = nameCtrl.text.trim();
    if (name.isEmpty) {
      _showError('Enter a group name');
      return;
    }
    if (selectedUsers.isEmpty) {
      _showError('Select at least one participant');
      return;
    }
    setState(() => creating = true);
    try {
      final conversation = await chatRepo.createConversation(
        type: 'GROUP',
        name: name,
        participantIds: selectedUsers.keys.map(int.parse).toList(),
      );
      if (!mounted) return;
      Navigator.pop(context, conversation);
    } catch (e) {
      if (!mounted) return;
      setState(() => creating = false);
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
        title: const Text('New group'),
        flexibleSpace: const HeaderGradient(),
        actions: [
          TextButton(
            onPressed: creating || selectedUsers.isEmpty ? null : _createGroup,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
            ),
            child: creating
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
                : const Text('Create', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: 'Group name',
                hintText: 'Enter group name',
                prefixIcon: const Icon(Icons.groups_rounded),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          if (selectedUsers.isNotEmpty)
            Container(
              height: 90,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: selectedUsers.values
                    .map(
                      (user) => Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: Column(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                ChatAvatar(
                                  name: user.fullName,
                                  imageUrl: user.avatarUrl,
                                  radius: 24,
                                ),
                                Positioned(
                                  right: -2,
                                  top: -2,
                                  child: GestureDetector(
                                    onTap: () => _toggleUser(user),
                                    child: CircleAvatar(
                                      radius: 10,
                                      backgroundColor: theme.colorScheme.error,
                                      foregroundColor: theme.colorScheme.onError,
                                      child: const Icon(Icons.close_rounded, size: 12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: 60,
                              child: Text(
                                user.fullName.split(' ').first,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SearchBar(
              controller: searchCtrl,
              hintText: 'Search participants',
              leading: const Icon(Icons.search_rounded),
              elevation: const WidgetStatePropertyAll(0),
              backgroundColor: WidgetStatePropertyAll(theme.colorScheme.surfaceContainerHigh),
              padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16)),
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final user = users[index];
                      final isSelected = selectedUsers.containsKey(user.id);
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                        child: CheckboxListTile(
                          value: isSelected,
                          onChanged: (_) => _toggleUser(user),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          secondary: ChatAvatar(
                            name: user.fullName,
                            imageUrl: user.avatarUrl,
                            radius: 20,
                          ),
                          title: Text(
                            user.fullName,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(user.email, style: const TextStyle(fontSize: 12)),
                          controlAffinity: ListTileControlAffinity.trailing,
                          activeColor: theme.colorScheme.primary,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
