import '../../../models/user.dart';

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String content;
  final String type;
  final String fileName;
  final String fileUrl;
  final bool isEdited;
  final bool isDeleted;
  final Map<String, int> reactions;
  final List<String> myReactions;
  final DateTime? createdAt;

  ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    this.senderAvatarUrl,
    required this.content,
    this.type = 'TEXT',
    this.fileName = '',
    this.fileUrl = '',
    this.isEdited = false,
    this.isDeleted = false,
    this.reactions = const {},
    this.myReactions = const [],
    required this.createdAt,
  });

  bool get isText => type == 'TEXT';
  bool get isImage => type == 'IMAGE';
  bool get isFile => type == 'FILE';
  bool get hasAttachment => fileUrl.isNotEmpty;

  String get listPreview {
    if (isDeleted) return '🚫 This message was deleted';
    if (isImage) return '📷 Photo';
    if (isFile) return '📎 ${fileName.isNotEmpty ? fileName : 'File'}';
    return content;
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final reactionsData = json['reactions'] as Map<String, dynamic>? ?? {};
    final summary = reactionsData['summary'] as Map<String, dynamic>? ?? {};
    final userReactions = (reactionsData['user_reactions'] as List?)?.map((e) => e.toString()).toList() ?? [];

    return ChatMessage(
      id: json['id'].toString(),
      conversationId: json['conversation'].toString(),
      senderId: json['sender'].toString(),
      senderName: json['sender_name'] ?? '',
      senderAvatarUrl: json['sender_avatar_url'],
      content: json['content'] ?? '',
      type: json['type'] ?? 'TEXT',
      fileName: json['file_name'] ?? '',
      fileUrl: json['file_url'] ?? '',
      isEdited: json['is_edited'] ?? false,
      isDeleted: json['is_deleted'] ?? false,
      reactions: summary.map((key, value) => MapEntry(key, value as int)),
      myReactions: userReactions,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  ChatMessage copyWith({
    String? content,
    bool? isEdited,
    bool? isDeleted,
    Map<String, int>? reactions,
    List<String>? myReactions,
  }) {
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      content: content ?? this.content,
      type: type,
      fileName: fileName,
      fileUrl: fileUrl,
      isEdited: isEdited ?? this.isEdited,
      isDeleted: isDeleted ?? this.isDeleted,
      reactions: reactions ?? this.reactions,
      myReactions: myReactions ?? this.myReactions,
      createdAt: createdAt,
    );
  }
}

class Conversation {
  final String id;
  final String type;
  final String name;
  final String displayName;
  final String avatarUrl;
  final ChatMessage? lastMessage;
  final int unreadCount;
  final List<User> participants;

  Conversation({
    required this.id,
    required this.type,
    required this.name,
    this.displayName = '',
    this.avatarUrl = '',
    required this.lastMessage,
    required this.unreadCount,
    this.participants = const [],
  });

  String get title {
    if (displayName.isNotEmpty) return displayName;
    if (name.isNotEmpty) return name;
    if (type == 'DIRECT') return 'Chat';
    return 'Group chat';
  }

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
        id: json['id'].toString(),
        type: json['type'] ?? '',
        name: json['name'] ?? '',
        displayName: json['display_name'] ?? '',
        avatarUrl: json['avatar_url'] ?? '',
        lastMessage: json['last_message'] is Map
            ? ChatMessage.fromJson(Map<String, dynamic>.from(json['last_message'] as Map))
            : null,
        unreadCount: json['unread_count'] is int ? json['unread_count'] as int : 0,
        participants: json['participants'] is List
            ? (json['participants'] as List)
                .map((p) => User.fromJson(Map<String, dynamic>.from(p as Map)))
                .toList()
            : [],
      );
}
