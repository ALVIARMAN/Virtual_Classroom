import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/style/virtual_class_theme.dart';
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
                : const Text('Create', style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Group name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.groups_outlined),
              ),
            ),
          ),
          if (selectedUsers.isNotEmpty)
            SizedBox(
              height: 72,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: selectedUsers.values
                    .map(
                      (user) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                ChatAvatar(
                                  name: user.fullName,
                                  imageUrl: user.avatarUrl,
                                  radius: 22,
                                ),
                                Positioned(
                                  right: -4,
                                  top: -4,
                                  child: GestureDetector(
                                    onTap: () => _toggleUser(user),
                                    child: const CircleAvatar(
                                      radius: 10,
                                      child: Icon(Icons.close, size: 12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              width: 56,
                              child: Text(
                                user.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 11),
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchBar(
              controller: searchCtrl,
              hintText: 'Search participants',
              leading: const Icon(Icons.search),
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    itemCount: users.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) {
                      final user = users[index];
                      final selected = selectedUsers.containsKey(user.id);
                      return CheckboxListTile(
                        value: selected,
                        onChanged: (_) => _toggleUser(user),
                        secondary: ChatAvatar(
                          name: user.fullName,
                          imageUrl: user.avatarUrl,
                        ),
                        title: Text(user.fullName),
                        subtitle: Text(user.email),
                        controlAffinity: ListTileControlAffinity.trailing,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
