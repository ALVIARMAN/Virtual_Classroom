import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/config/app_config.dart';
import '../../../core/style/virtual_class_theme.dart';
import '../../../screens/meeting/call_screen.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/websocket_service.dart';
import '../../../models/user.dart';
import '../../../services/api_service.dart';
import '../../../services/livekit_service.dart';
import '../../../core/navigation/navigation_service.dart';
import '../../../widgets/header_gradient.dart';
import '../../../widgets/app_bar_action.dart';
import '../models/chat_models.dart';
import '../data/chat_repository.dart';
import 'new_chat_screen.dart';
import '../widgets/chat_avatar.dart';
import '../widgets/chat_message_bubble.dart';
import 'group_settings_screen.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final api = ApiService();
  final chatRepo = ChatRepository();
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

  ChatMessage? editingMessage;

  // New state for global user search
  List<User> searchUsersResult = [];
  bool searchingUsers = false;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WebSocketService.instance.connect();
    WebSocketService.instance.addEventListener('new_message', _onWsEvent);
    WebSocketService.instance.addEventListener('message_updated', _onWsEvent);
    WebSocketService.instance.addEventListener('message_deleted', _onWsEvent);
    WebSocketService.instance.addEventListener('reaction_changed', _onWsEvent);
    WebSocketService.instance.addEventListener('user_typing', _onWsEvent);
    WebSocketService.instance.addEventListener('call_response', _onWsEvent);
    conversationSearchCtrl.addListener(_onSearchChanged);
    _load();
  }

  @override
  void dispose() {
    WebSocketService.instance.removeEventListener('new_message', _onWsEvent);
    WebSocketService.instance.removeEventListener('message_updated', _onWsEvent);
    WebSocketService.instance.removeEventListener('message_deleted', _onWsEvent);
    WebSocketService.instance.removeEventListener('reaction_changed', _onWsEvent);
    WebSocketService.instance.removeEventListener('user_typing', _onWsEvent);
    WebSocketService.instance.removeEventListener('call_response', _onWsEvent);
    messageCtrl.dispose();
    scrollCtrl.dispose();
    conversationSearchCtrl.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = conversationSearchCtrl.text.trim().toLowerCase();
    setState(() => conversationFilter = query);

    _searchDebounce?.cancel();
    if (query.isNotEmpty) {
      _searchDebounce = Timer(const Duration(milliseconds: 500), () => _performGlobalSearch(query));
    } else {
      setState(() {
        searchUsersResult = [];
        searchingUsers = false;
      });
    }
  }

  Future<void> _performGlobalSearch(String query) async {
    if (query.isEmpty) return;
    setState(() => searchingUsers = true);
    try {
      final res = await api.searchUsers(query: query);
      if (!mounted) return;
      setState(() {
        searchUsersResult = res
            .map((item) => User.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
        searchingUsers = false;
      });
    } catch (_) {
      if (mounted) setState(() => searchingUsers = false);
    }
  }

  Future<void> _startDirectChat(User user) async {
    // Check if we already have a conversation with this user
    final existing = conversations.where((c) {
      if (c.type != 'DIRECT') return false;
      return c.title.toLowerCase().contains(user.fullName.toLowerCase()) || 
             c.title.toLowerCase().contains(user.email.toLowerCase());
    }).toList();

    if (existing.isNotEmpty) {
      _selectConversation(existing.first);
      conversationSearchCtrl.clear();
      return;
    }

    setState(() => loadingMessages = true);
    try {
      final conversation = await chatRepo.createConversation(
        type: 'DIRECT',
        participantIds: [int.parse(user.id)],
      );
      await _loadConversations();
      _selectConversation(conversation);
      conversationSearchCtrl.clear();
    } catch (e) {
      _showError(e);
      if (mounted) setState(() => loadingMessages = false);
    }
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
          return bTime.compareTo(aTime);
        });
    });
    _scrollToNewest();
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

    if (event == 'message_updated' && payload['message'] is Map) {
      final message = ChatMessage.fromJson(
        Map<String, dynamic>.from(payload['message'] as Map),
      );
      if (selected?.id == conversationId) {
        setState(() {
          final index = messages.indexWhere((m) => m.id == message.id);
          if (index != -1) {
            messages[index] = message;
          }
        });
      }
      _loadConversations();
      return;
    }

    if (event == 'message_deleted') {
      final messageId = payload['message_id'].toString();
      if (selected?.id == conversationId) {
        setState(() {
          final index = messages.indexWhere((m) => m.id == messageId);
          if (index != -1) {
            messages[index] = messages[index].copyWith(isDeleted: true);
          }
        });
      }
      _loadConversations();
      return;
    }

    if (event == 'reaction_changed') {
      final messageId = payload['message_id'].toString();
      final reactionsData = payload['reactions'] as Map<String, dynamic>? ?? {};
      final summary = reactionsData['summary'] as Map<String, dynamic>? ?? {};
      final userReactions = (reactionsData['user_reactions'] as List?)?.map((e) => e.toString()).toList() ?? [];

      if (selected?.id == conversationId) {
        setState(() {
          final index = messages.indexWhere((m) => m.id == messageId);
          if (index != -1) {
            messages[index] = messages[index].copyWith(
              reactions: summary.map((key, value) => MapEntry(key, value as int)),
              myReactions: userReactions,
            );
          }
        });
      }
      return;
    }

    if (selected == null || conversationId != selected!.id) return;
    if (event == 'user_typing') {
      final isTyping = payload['is_typing'] == true;
      setState(() => typingText = isTyping ? 'typing...' : '');
      return;
    }
    if (event == 'call_response') {
      _handleCallResponse(payload);
      return;
    }
  }

  void _handleCallResponse(Map<String, dynamic> payload) {
    if (!mounted) return;
    final accepted = payload['accepted'] == true;
    if (!accepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Call declined')),
      );
    }
  }

  Future<void> _startCall(bool video) async {
    final conversation = selected;
    if (conversation == null) return;
    
    final lkService = ref.read(liveKitProvider);
    
    if (lkService.room != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CallScreen(
            roomUrl: liveKitUrl,
            token: lkService.currentToken ?? '',
            roomName: lkService.currentRoomName ?? 'Active Call',
            video: lkService.currentIsVideo,
          ),
        ),
      );
      return;
    }

    if (lkService.isConnecting) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Call is still connecting...')),
      );
      return;
    }

    try {
      final meeting = await api.createMeeting(
        type: conversation.type.toUpperCase() == 'GROUP' ? 'GROUP' : 'DIRECT',
      );

      WebSocketService.instance.sendCallInvite(
        conversationId: conversation.id,
        meetingId: meeting['id'],
        callerId: me?.id,
        video: video,
      );

      if (mounted) {
        NavigationService.instance.navigateTo(
          CallScreen(
            roomUrl: liveKitUrl,
            token: meeting['token'],
            roomName: meeting['room_name'],
            video: video,
            meetingId: meeting['id'],
            isTeacher: true, // Caller is "teacher" of the call
          ),
        );
      }
    } catch (e) {
      _showError(e);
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
      final parsed = await chatRepo.getConversations();
      if (!mounted) return;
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
      final res = await chatRepo.getMessages(conversation.id);
      if (!mounted) return;
      setState(() {
        messages = res
          ..sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
        loadingMessages = false;
      });
      _markLastRead();
      _scrollToNewest();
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

  Future<void> _openGroupSettings() async {
    final conversation = selected;
    if (conversation == null) return;
    if (conversation.type.toUpperCase() != 'GROUP') return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupSettingsScreen(conversation: conversation, me: me),
      ),
    );

    if (!mounted) return;

    if (result == 'deleted' || result == 'left') {
      setState(() => selected = null);
      await _loadConversations();
    } else if (result is Conversation) {
      setState(() => selected = result);
      await _loadConversations();
    }
  }

  Future<void> _send({PlatformFile? file}) async {
    final conversation = selected;
    final content = messageCtrl.text.trim();
    if (conversation == null || sending || uploading) return;
    if (file == null && content.isEmpty) return;

    if (editingMessage != null) {
      await _saveEdit();
      return;
    }

    if (file == null) messageCtrl.clear();
    setState(() => file == null ? sending = true : uploading = true);

    try {
      final data = await chatRepo.sendMessage(
        conversationId: conversation.id,
        content: content,
        file: file,
      );
      if (!mounted) return;
      _upsertMessage(data);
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

  Future<void> _saveEdit() async {
    final msg = editingMessage;
    final content = messageCtrl.text.trim();
    if (msg == null || content.isEmpty) return;

    setState(() => sending = true);
    try {
      final updated = await chatRepo.editMessage(msg.id, content);
      setState(() {
        final index = messages.indexWhere((m) => m.id == msg.id);
        if (index != -1) messages[index] = updated;
        editingMessage = null;
        messageCtrl.clear();
      });
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  void _startEditing(ChatMessage message) {
    setState(() {
      editingMessage = message;
      messageCtrl.text = message.content;
    });
  }

  Future<void> _deleteMessage(ChatMessage message) async {
    try {
      await chatRepo.deleteMessage(message.id);
      setState(() {
        final index = messages.indexWhere((m) => m.id == message.id);
        if (index != -1) {
          messages[index] = messages[index].copyWith(isDeleted: true);
        }
      });
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _react(ChatMessage message, String emoji) async {
    try {
      final updated = await chatRepo.toggleReaction(message.id, emoji);
      setState(() {
        final index = messages.indexWhere((m) => m.id == message.id);
        if (index != -1) messages[index] = updated;
      });
    } catch (e) {
      _showError(e);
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
      messageId: messages.first.id,
    );
  }

  void _scrollToNewest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollCtrl.hasClients) return;
      scrollCtrl.animateTo(
        0.0,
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
    if (index == messages.length - 1) return true;
    final current = messages[index].createdAt;
    final older = messages[index + 1].createdAt;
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
                      _conversationPane(isWide: isWide),
                      const VerticalDivider(width: 1),
                      Expanded(child: _threadPane()),
                    ],
                  )
                : selected == null
                    ? _conversationPane(showAppBar: true, isWide: isWide)
                    : _threadPane(showBack: true),
      ),
    );
  }

  Widget _conversationPane({bool showAppBar = false, required bool isWide}) {
    final filtered = _filteredConversations;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: isWide ? Border(right: BorderSide(color: theme.colorScheme.outlineVariant, width: 0.5)) : null,
      ),
      child: SizedBox(
        width: showAppBar ? double.infinity : 320,
        child: Column(
          children: [
            if (showAppBar)
              Container(
                height: kToolbarHeight + MediaQuery.of(context).padding.top,
                decoration: BoxDecoration(
                  gradient: VirtualClassTheme.headerGradient,
                ),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      const SizedBox(width: 20),
                      const Expanded(
                        child: Text(
                          'Chats',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                      ),
                      AppBarAction(
                        icon: Icons.add_circle_outline,
                        onPressed: _openNewChat,
                        tooltip: 'New Chat',
                      ),
                      AppBarAction(
                        icon: Icons.refresh,
                        onPressed: _loadConversations,
                        tooltip: 'Refresh',
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Chats',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _openNewChat,
                      icon: const Icon(Icons.add_circle_outline),
                      color: theme.colorScheme.primary,
                    ),
                    IconButton(
                      onPressed: _loadConversations,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SearchBar(
                controller: conversationSearchCtrl,
                hintText: 'Search chats or contacts',
                leading: const Icon(Icons.search, size: 20),
                elevation: const WidgetStatePropertyAll(0),
                backgroundColor: WidgetStatePropertyAll(theme.colorScheme.surfaceContainerHigh),
                padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16)),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 4),
                children: [
                  if (filtered.isEmpty && searchUsersResult.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          children: [
                            Icon(Icons.chat_bubble_outline, size: 48, color: theme.colorScheme.outlineVariant),
                            const SizedBox(height: 16),
                            Text(
                              conversations.isEmpty
                                  ? 'No chats yet.\nTap + to start messaging.'
                                  : 'No matching chats',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  // Existing Chats Section
                  if (filtered.isNotEmpty) ...[
                    ...filtered.map((conversation) {
                      final active = conversation.id == selected?.id;
                      final unread = conversation.unreadCount > 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        child: ListTile(
                          selected: active,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          selectedTileColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                          leading: ChatAvatar(
                            name: conversation.title,
                            imageUrl: conversation.avatarUrl,
                            isGroup: conversation.type.toUpperCase() == 'GROUP',
                            radius: 26,
                          ),
                          title: Text(
                            conversation.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: unread ? FontWeight.bold : FontWeight.w600,
                              fontSize: 15,
                              color: active ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            _lastMessagePreview(conversation),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: unread
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                              fontWeight: unread ? FontWeight.w500 : FontWeight.normal,
                            ),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _formatListTime(conversation.lastMessage?.createdAt),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: unread ? FontWeight.bold : FontWeight.normal,
                                  color: unread
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (unread) ...[
                                const SizedBox(height: 6),
                                Badge(
                                  backgroundColor: theme.colorScheme.primary,
                                  label: Text(
                                    conversation.unreadCount > 99
                                        ? '99+'
                                        : conversation.unreadCount.toString(),
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          onTap: () => _selectConversation(conversation),
                        ),
                      );
                    }),
                  ],

                  // Global Contacts Search Section
                  if (searchUsersResult.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                      child: Text(
                        'Contacts',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    ...searchUsersResult.map((user) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                        child: ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          leading: ChatAvatar(
                            name: user.fullName,
                            imageUrl: user.avatarUrl,
                            radius: 28,
                          ),
                          title: Text(
                            user.fullName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(user.email),
                          onTap: () => _startDirectChat(user),
                        ),
                      );
                    }),
                  ],
                  
                  if (searchingUsers)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                ],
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
      return Container(
        color: theme.colorScheme.surface,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.forum_rounded,
                  size: 80,
                  color: theme.colorScheme.primary.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Virtual Room Chat',
                style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                'Select a conversation to start messaging',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Custom Header with Gradient
        Container(
          height: kToolbarHeight + MediaQuery.of(context).padding.top,
          decoration: BoxDecoration(
            gradient: VirtualClassTheme.headerGradient,
          ),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                if (showBack)
                  AppBarAction(
                    icon: Icons.arrow_back,
                    onPressed: () => setState(() => selected = null),
                  ),
                Expanded(
                  child: InkWell(
                    onTap: conversation.type.toUpperCase() == 'GROUP' ? () => _openGroupSettings() : null,
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        if (!showBack)
                          Padding(
                            padding: const EdgeInsets.only(left: 16, right: 12),
                            child: ChatAvatar(
                              name: conversation.title,
                              imageUrl: conversation.avatarUrl,
                              isGroup: conversation.type.toUpperCase() == 'GROUP',
                              radius: 20,
                            ),
                          ),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                conversation.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontSize: 17,
                                ),
                              ),
                              Text(
                                typingText.isNotEmpty
                                    ? typingText
                                    : conversation.type.toUpperCase() == 'GROUP'
                                        ? 'Group chat'
                                        : 'Online',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontWeight: typingText.isNotEmpty ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AppBarAction(
                  icon: Icons.call_rounded,
                  onPressed: () => _startCall(false),
                  tooltip: 'Audio call',
                ),
                AppBarAction(
                  icon: Icons.videocam_rounded,
                  onPressed: () => _startCall(true),
                  tooltip: 'Video call',
                ),
                AppBarAction(
                  icon: Icons.more_vert_rounded,
                  onPressed: conversation.type.toUpperCase() == 'GROUP' ? () => _openGroupSettings() : () {},
                ),
                const SizedBox(width: 8),
              ],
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.chat_bubble_outline_rounded,
                                size: 64, color: theme.colorScheme.outlineVariant),
                            const SizedBox(height: 16),
                            Text(
                              'No messages yet.\nSay hello!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: scrollCtrl,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final isMe = message.senderId == me?.id;
                          final isWideScreen = MediaQuery.of(context).size.width >= 500;
                          return Column(
                            children: [
                              if (_showDateHeader(index) && message.createdAt != null)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 24),
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _formatDateHeader(message.createdAt!),
                                        style: theme.textTheme.labelMedium?.copyWith(
                                          color: theme.colorScheme.onSurfaceVariant,
                                          fontWeight: FontWeight.bold,
                                        ),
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
                                        : MediaQuery.of(context).size.width * 0.85,
                                  ),
                                  child: ChatMessageBubble(
                                    message: message,
                                    isMe: isMe,
                                    showSenderName: !isMe && conversation.type.toUpperCase() == 'GROUP',
                                    onEdit: () => _startEditing(message),
                                    onDelete: () => _deleteMessage(message),
                                    onReact: (emoji) => _react(message, emoji),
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
          LinearProgressIndicator(
            minHeight: 2,
            backgroundColor: theme.colorScheme.surfaceContainerLow,
            valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
          ),
        if (editingMessage != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
              border: Border(top: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.2))),
            ),
            child: Row(
              children: [
                Icon(Icons.edit_rounded, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Editing: ${editingMessage!.content}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => setState(() {
                    editingMessage = null;
                    messageCtrl.clear();
                  }),
                ),
              ],
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            12,
            8,
            12,
            MediaQuery.of(context).padding.bottom + 12,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                margin: const EdgeInsets.only(bottom: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: IconButton(
                  onPressed: uploading || sending ? null : _pickAttachment,
                  icon: const Icon(Icons.add_rounded),
                  color: theme.colorScheme.primary,
                  tooltip: 'Attach file',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: messageCtrl,
                  enabled: !sending && !uploading,
                  maxLines: 5,
                  minLines: 1,
                  onChanged: (_) => _typing(),
                  decoration: InputDecoration(
                    hintText: 'Type a message...',
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerLow,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.3), width: 1),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                margin: const EdgeInsets.only(bottom: 2),
                child: FloatingActionButton.small(
                  onPressed: sending || uploading ? null : () => _send(),
                  elevation: 2,
                  highlightElevation: 0,
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: sending
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
    );

  }
}
