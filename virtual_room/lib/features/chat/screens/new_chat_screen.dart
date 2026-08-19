import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/style/virtual_class_theme.dart';
import '../../../widgets/header_gradient.dart';
import '../../../models/user.dart';
import '../../../services/api_service.dart';
import '../models/chat_models.dart';
import '../data/chat_repository.dart';
import 'create_group_screen.dart';
import '../widgets/chat_avatar.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final api = ApiService();
  final chatRepo = ChatRepository();
  final searchCtrl = TextEditingController();
  Timer? _debounce;
  List<User> users = [];
  bool loading = true;
  bool startingChat = false;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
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

  Future<void> _startDirectChat(User user) async {
    if (startingChat) return;
    setState(() => startingChat = true);
    try {
      final conversation = await chatRepo.createConversation(
        type: 'DIRECT',
        participantIds: [int.parse(user.id)],
      );
      if (!mounted) return;
      Navigator.pop(context, conversation);
    } catch (e) {
      if (!mounted) return;
      setState(() => startingChat = false);
      _showError(e);
    }
  }

  Future<void> _openCreateGroup() async {
    final conversation = await Navigator.push<Conversation>(
      context,
      MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
    );
    if (!mounted || conversation == null) return;
    Navigator.pop(context, conversation);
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
        title: const Text('New Chat'),
        flexibleSpace: const HeaderGradient(),
        actions: [
          TextButton.icon(
            onPressed: startingChat ? null : _openCreateGroup,
            icon: const Icon(Icons.group_add_rounded, color: Colors.white),
            label: const Text('New group', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: SearchBar(
              controller: searchCtrl,
              hintText: 'Search name or email',
              leading: const Icon(Icons.search_rounded, size: 22),
              elevation: const WidgetStatePropertyAll(0),
              backgroundColor: WidgetStatePropertyAll(theme.colorScheme.surfaceContainerHigh),
              padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16)),
              trailing: searchCtrl.text.isNotEmpty
                  ? [
                      IconButton(
                        onPressed: () {
                          searchCtrl.clear();
                          _loadUsers();
                        },
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ]
                  : null,
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : users.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.person_search_rounded,
                                size: 64, color: theme.colorScheme.outlineVariant),
                            const SizedBox(height: 16),
                            Text(
                              'No contacts found',
                              style: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final user = users[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                            child: ListTile(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              leading: ChatAvatar(
                                name: user.fullName,
                                imageUrl: user.avatarUrl,
                                radius: 26,
                              ),
                              title: Text(
                                user.fullName,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(user.email),
                              onTap: startingChat ? null : () => _startDirectChat(user),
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
