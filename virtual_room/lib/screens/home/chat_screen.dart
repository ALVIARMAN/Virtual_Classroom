import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../core/network/websocket_service.dart';
import '../../models/app_models.dart';
import '../../models/user.dart';
import '../../services/api_service.dart';
import 'new_chat_screen.dart';
import 'widgets/chat_avatar.dart';
import 'widgets/chat_message_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final api = ApiService();
  final messageCtrl = TextEditingController();
  final scrollCtrl = ScrollController();
  final conversationSearchCtrl = TextEditingController();

  List<Conversation> conversations = [];
  List<ChatMessage> messages = [];
  User? me;
  Conversation? selected;
  bool loadingConversations = true;
  bool loadingMessages = false;
  bool sending = false;
  bool uploading = false;
  String typingText = '';
  String conversationFilter = '';

  @override
  void initState() {
    super.initState();
    WebSocketService.instance.connect();
    WebSocketService.instance.addEventListener('new_message', _onWsEvent);
    WebSocketService.instance.addEventListener('user_typing', _onWsEvent);
    conversationSearchCtrl.addListener(() {
      setState(() => conversationFilter = conversationSearchCtrl.text.trim().toLowerCase());
    });
    _load();
  }

  @override
  void dispose() {
    WebSocketService.instance.removeEventListener('new_message', _onWsEvent);
    WebSocketService.instance.removeEventListener('user_typing', _onWsEvent);
    messageCtrl.dispose();
    scrollCtrl.dispose();
    conversationSearchCtrl.dispose();
    super.dispose();
  }

  List<Conversation> get _filteredConversations {
    if (conversationFilter.isEmpty) return conversations;
    return conversations
        .where((conversation) => conversation.title.toLowerCase().contains(conversationFilter))
        .toList();
  }

  void _upsertMessage(ChatMessage message) {
    if (messages.any((item) => item.id == message.id)) return;
    setState(() {
      messages = [...messages, message]
        ..sort((a, b) {
          final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          // Flips order to descending (newest first)
          return bTime.compareTo(aTime);
        });
    });
    _scrollToNewest(); // Updated method call
  }

  void _onWsEvent(String event, Map<String, dynamic> payload) {
    if (!mounted) return;
    final conversationId = payload['conversation_id']?.toString();
    if (event == 'new_message' && payload['message'] is Map) {
      final message = ChatMessage.fromJson(
        Map<String, dynamic>.from(payload['message'] as Map),
      );
      if (selected?.id == conversationId) {
        _upsertMessage(message);
        _markLastRead();
      }
      _loadConversations();
      return;
    }
    if (selected == null || conversationId != selected!.id) return;
    if (event == 'user_typing') {
      final isTyping = payload['is_typing'] == true;
      setState(() => typingText = isTyping ? 'typing...' : '');
    }
  }

  Future<void> _load() async {
    try {
      final currentUser = User.fromJson(await api.getMe());
      if (!mounted) return;
      setState(() => me = currentUser);
      await _loadConversations();
    } catch (e) {
      _showError(e);
      if (mounted) setState(() => loadingConversations = false);
    }
  }

  Future<void> _loadConversations() async {
    try {
      final res = await api.getConversations();
      if (!mounted) return;
      final parsed = res
          .map((item) => Conversation.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      setState(() {
        conversations = parsed;
        loadingConversations = false;
        if (selected != null) {
          final match = parsed.where((c) => c.id == selected!.id).toList();
          if (match.isNotEmpty) selected = match.first;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loadingConversations = false);
      _showError(e);
    }
  }

  Future<void> _selectConversation(Conversation conversation) async {
    setState(() {
      selected = conversation;
      loadingMessages = true;
      typingText = '';
      messages = [];
    });
    try {
      final res = await api.getMessages(conversation.id);
      if (!mounted) return;
      setState(() {
        messages = res
            .map((item) => ChatMessage.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList()
          ..sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime); // Sorts initial load newest first
          });
        loadingMessages = false;
      });
      _markLastRead();
      _scrollToNewest(); // Updated method call
      await _loadConversations();
    } catch (e) {
      if (!mounted) return;
      setState(() => loadingMessages = false);
      _showError(e);
    }
  }

  Future<void> _openNewChat() async {
    final conversation = await Navigator.push<Conversation>(
      context,
      MaterialPageRoute(builder: (_) => const NewChatScreen()),
    );
    if (!mounted || conversation == null) return;
    await _loadConversations();
    await _selectConversation(conversation);
  }

  Future<void> _send({PlatformFile? file}) async {
    final conversation = selected;
    final content = messageCtrl.text.trim();
    if (conversation == null || sending || uploading) return;
    if (file == null && content.isEmpty) return;

    if (file == null) messageCtrl.clear();
    setState(() => file == null ? sending = true : uploading = true);

    try {
      final data = await api.sendMessageRest(
        conversationId: conversation.id,
        content: content,
        file: file,
      );
      if (!mounted) return;
      _upsertMessage(ChatMessage.fromJson(data));
      await _loadConversations();
      _markLastRead();
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) {
        setState(() {
          sending = false;
          uploading = false;
        });
      }
    }
  }

  Future<void> _pickAttachment() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'xls', 'xlsx', 'png', 'jpg', 'jpeg', 'gif', 'webp', 'txt', 'zip'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    await _send(file: result.files.first);
  }

  void _typing() {
    final conversation = selected;
    if (conversation == null) return;
    WebSocketService.instance.sendTyping(conversationId: conversation.id, isTyping: true);
  }

  void _markLastRead() {
    final conversation = selected;
    if (conversation == null || messages.isEmpty) return;
    WebSocketService.instance.markRead(
      conversationId: conversation.id,
      messageId: messages.first.id, // Changed from messages.last.id
    );
  }

  void _scrollToNewest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollCtrl.hasClients) return;
      scrollCtrl.animateTo(
        0.0, // Because of reverse: true, 0.0 is the bottom (WhatsApp style)
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  void _showError(Object error) {
    final message = error is ApiException ? error.message : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _lastMessagePreview(Conversation conversation) {
    final last = conversation.lastMessage;
    if (last == null) return 'No messages yet';
    final prefix = last.senderId == me?.id ? 'You: ' : '';
    return '$prefix${last.listPreview}';
  }

  String _formatListTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    final local = dateTime.toLocal();
    final now = DateTime.now();
    if (local.year == now.year && local.month == now.month && local.day == now.day) {
      return DateFormat('h:mm a').format(local);
    }
    if (now.difference(local).inDays < 7) {
      return DateFormat('EEE').format(local);
    }
    return DateFormat('dd/MM/yy').format(local);
  }

  bool _showDateHeader(int index) {
    // In a reversed list, the oldest message is at the maximum index (top of the screen)
    if (index == messages.length - 1) return true;

    final current = messages[index].createdAt;
    final older = messages[index + 1].createdAt; // index + 1 is older and sits visually above it
    if (current == null || older == null) return false;

    final currentDay = DateTime(current.year, current.month, current.day);
    final olderDay = DateTime(older.year, older.month, older.day);
    return currentDay != olderDay;
  }

  String _formatDateHeader(DateTime dateTime) {
    final local = dateTime.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDay = DateTime(local.year, local.month, local.day);
    if (messageDay == today) return 'Today';
    if (messageDay == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('MMMM d, yyyy').format(local);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 760;
    return PopScope(
      canPop: selected == null || isWide,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (selected != null) {
          setState(() => selected = null);
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: loadingConversations
            ? const Center(child: CircularProgressIndicator())
            : isWide
                ? Row(
                    children: [
                      _conversationPane(),
                      const VerticalDivider(width: 1),
                      Expanded(child: _threadPane()),
                    ],
                  )
                : selected == null
                    ? _conversationPane(showAppBar: true)
                    : _threadPane(showBack: true),
      ),
    );
  }

  Widget _conversationPane({bool showAppBar = false}) {
    final filtered = _filteredConversations;
    final theme = Theme.of(context);

    return ColoredBox(
      color: theme.colorScheme.surface,
      child: SizedBox(
        width: showAppBar ? double.infinity : 360,
        child: Column(
          children: [
            if (showAppBar)
              AppBar(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                title: const Text('Chats'),
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(onPressed: _openNewChat, icon: const Icon(Icons.edit_outlined)),
                  IconButton(onPressed: _loadConversations, icon: const Icon(Icons.refresh)),
                ],
              )
            else
              Container(
                color: theme.colorScheme.primary,
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Chats',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _openNewChat,
                      icon: const Icon(Icons.edit_outlined, color: Colors.white),
                    ),
                    IconButton(
                      onPressed: _loadConversations,
                      icon: const Icon(Icons.refresh, color: Colors.white),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: SearchBar(
                controller: conversationSearchCtrl,
                hintText: 'Search chats',
                leading: const Icon(Icons.search),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        conversations.isEmpty
                            ? 'No chats yet.\nTap + to start messaging.'
                            : 'No matching chats',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => Divider(height: 1, indent: 72, color: theme.colorScheme.outline.withValues(alpha: 0.1)),
                      itemBuilder: (context, index) {
                        final conversation = filtered[index];
                        final active = conversation.id == selected?.id;
                        return ListTile(
                          selected: active,
                          selectedTileColor: theme.colorScheme.primary.withValues(alpha: 0.05),
                          leading: ChatAvatar(
                            name: conversation.title,
                            imageUrl: conversation.avatarUrl,
                            isGroup: conversation.type == 'GROUP',
                          ),
                          title: Text(
                            conversation.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontWeight: conversation.unreadCount > 0
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            _lastMessagePreview(conversation),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _formatListTime(conversation.lastMessage?.createdAt),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: conversation.unreadCount > 0
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (conversation.unreadCount > 0) ...[
                                const SizedBox(height: 4),
                                CircleAvatar(
                                  radius: 10,
                                  backgroundColor: theme.colorScheme.primary,
                                  child: Text(
                                    conversation.unreadCount > 9
                                        ? '9+'
                                        : conversation.unreadCount.toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          onTap: () => _selectConversation(conversation),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _threadPane({bool showBack = false}) {
    final conversation = selected;
    final theme = Theme.of(context);

    if (conversation == null) {
      return ColoredBox(
        color: theme.colorScheme.surface,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.forum_outlined, size: 72, color: theme.colorScheme.outline.withValues(alpha: 0.3)),
              const SizedBox(height: 16),
              Text(
                'Virtual Room Chat',
                style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Select a conversation to start messaging',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Material(
          color: theme.colorScheme.primary,
          child: SafeArea(
            bottom: false,
            child: ListTile(
              leading: showBack
                  ? IconButton(
                      onPressed: () => setState(() => selected = null),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    )
                  : ChatAvatar(
                      name: conversation.title,
                      imageUrl: conversation.avatarUrl,
                      isGroup: conversation.type == 'GROUP',
                    ),
              title: Text(
                conversation.title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                typingText.isNotEmpty
                    ? typingText
                    : conversation.type == 'GROUP'
                        ? 'Group chat'
                        : 'Tap for contact info',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              trailing: IconButton(
                onPressed: _loadConversations,
                icon: const Icon(Icons.more_vert, color: Colors.white),
              ),
            ),
          ),
        ),
        Expanded(
          child: Container(
            color: theme.colorScheme.surface,
            child: loadingMessages
                ? const Center(child: CircularProgressIndicator())
                : messages.isEmpty
                    ? Center(
                        child: Text(
                          'No messages yet.\nSay hello!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollCtrl,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final isMe = message.senderId == me?.id;
                          final isWideScreen = MediaQuery.of(context).size.width >= 500;
                          return Column(
                            children: [
                              if (_showDateHeader(index) && message.createdAt != null)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surface.withValues(alpha: 0.9),
                                      borderRadius: BorderRadius.circular(8),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.04),
                                          blurRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      _formatDateHeader(message.createdAt!),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.colorScheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              Align(
                                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: isWideScreen
                                        ? 550
                                        : MediaQuery.of(context).size.width * 0.75,
                                  ),
                                  child: ChatMessageBubble(
                                    message: message,
                                    isMe: isMe,
                                    showSenderName: !isMe && conversation.type == 'GROUP',
                                    sentColor: theme.colorScheme.primaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
          ),
        ),
        if (uploading)
          LinearProgressIndicator(minHeight: 2, color: theme.colorScheme.primary),
        Material(
          color: theme.colorScheme.surface,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: uploading || sending ? null : _pickAttachment,
                    icon: const Icon(Icons.attach_file),
                    color: theme.colorScheme.primary,
                    tooltip: 'Attach file',
                  ),
                  Expanded(
                    child: TextField(
                      controller: messageCtrl,
                      enabled: !sending && !uploading,
                      maxLines: 4,
                      minLines: 1,
                      onChanged: (_) => _typing(),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Type a message',
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.primary,
                    child: IconButton(
                      onPressed: sending || uploading ? null : () => _send(),
                      icon: sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
