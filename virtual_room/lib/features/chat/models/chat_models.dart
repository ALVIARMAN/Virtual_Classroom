class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String content;
  final String type;
  final String fileName;
  final String fileUrl;
  final DateTime? createdAt;

  ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.content,
    this.type = 'TEXT',
    this.fileName = '',
    this.fileUrl = '',
    required this.createdAt,
  });

  bool get isText => type == 'TEXT';
  bool get isImage => type == 'IMAGE';
  bool get isFile => type == 'FILE';
  bool get hasAttachment => fileUrl.isNotEmpty;

  String get listPreview {
    if (isImage) return '📷 Photo';
    if (isFile) return '📎 ${fileName.isNotEmpty ? fileName : 'File'}';
    return content;
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'].toString(),
        conversationId: json['conversation'].toString(),
        senderId: json['sender'].toString(),
        senderName: json['sender_name'] ?? '',
        content: json['content'] ?? '',
        type: json['type'] ?? 'TEXT',
        fileName: json['file_name'] ?? '',
        fileUrl: json['file_url'] ?? '',
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      );
}

class Conversation {
  final String id;
  final String type;
  final String name;
  final String displayName;
  final String avatarUrl;
  final ChatMessage? lastMessage;
  final int unreadCount;

  Conversation({
    required this.id,
    required this.type,
    required this.name,
    this.displayName = '',
    this.avatarUrl = '',
    required this.lastMessage,
    required this.unreadCount,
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
      );
}
