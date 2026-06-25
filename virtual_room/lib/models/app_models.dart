class AssignmentAttachment {
  final String id;
  final String fileName;
  final String fileUrl;
  final int fileSize;

  AssignmentAttachment({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    this.fileSize = 0,
  });

  factory AssignmentAttachment.fromJson(Map<String, dynamic> json) => AssignmentAttachment(
        id: json['id'].toString(),
        fileName: json['file_name'] ?? 'Attachment',
        fileUrl: json['file_url'] ?? '',
        fileSize: json['file_size'] is int ? json['file_size'] as int : 0,
      );
}

class Assignment {
  final String id;
  final String classroomId;
  final String title;
  final String description;
  final int maxPoints;
  final DateTime? deadline;
  final String status;
  final String authorName;
  final List<AssignmentAttachment> attachments;

  Assignment({
    required this.id,
    required this.classroomId,
    required this.title,
    required this.description,
    required this.maxPoints,
    required this.deadline,
    required this.status,
    required this.authorName,
    this.attachments = const [],
  });

  factory Assignment.fromJson(Map<String, dynamic> json) => Assignment(
        id: json['id'].toString(),
        classroomId: json['classroom'].toString(),
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        maxPoints: json['max_points'] is int ? json['max_points'] as int : 100,
        deadline: _date(json['deadline']),
        status: json['status'] ?? 'PUBLISHED',
        authorName: json['author_name'] ?? '',
        attachments: (json['attachments'] as List? ?? [])
            .map((item) => AssignmentAttachment.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList(),
      );
}

class Submission {
  final String id;
  final String assignmentId;
  final String studentName;
  final String status;
  final int? pointsAwarded;
  final String feedback;
  final String gradeStatus;
  final DateTime? submittedAt;
  final List<SubmissionFile> files;

  Submission({
    required this.id,
    required this.assignmentId,
    required this.studentName,
    required this.status,
    required this.pointsAwarded,
    required this.feedback,
    required this.gradeStatus,
    this.submittedAt,
    required this.files,
  });

  factory Submission.fromJson(Map<String, dynamic> json) => Submission(
        id: json['id'].toString(),
        assignmentId: json['assignment'].toString(),
        studentName: json['student_name'] ?? '',
        status: json['status'] ?? '',
        pointsAwarded: json['points_awarded'] is int
            ? json['points_awarded'] as int
            : null,
        feedback: json['feedback'] ?? '',
        gradeStatus: json['grade_status'] ?? '',
        submittedAt: _date(json['submitted_at']),
        files: (json['files'] as List? ?? [])
            .map((item) => SubmissionFile.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList(),
      );
}

class SubmissionFile {
  final String id;
  final String fileName;
  final String fileUrl;

  SubmissionFile({
    required this.id,
    required this.fileName,
    required this.fileUrl,
  });

  factory SubmissionFile.fromJson(Map<String, dynamic> json) => SubmissionFile(
        id: json['id'].toString(),
        fileName: json['file_name'] ?? 'Attachment',
        fileUrl: json['file_url'] ?? '',
      );
}

class ClassroomResource {
  final String id;
  final String name;
  final String type;
  final String category;
  final String? parentId;
  final String fileUrl;
  final String linkUrl;

  ClassroomResource({
    required this.id,
    required this.name,
    required this.type,
    this.category = '',
    this.parentId,
    required this.fileUrl,
    required this.linkUrl,
  });

  bool get isFolder => type == 'FOLDER';

  factory ClassroomResource.fromJson(Map<String, dynamic> json) => ClassroomResource(
        id: json['id'].toString(),
        name: json['name'] ?? '',
        type: json['type'] ?? 'LINK',
        category: json['category'] ?? '',
        parentId: json['parent']?.toString(),
        fileUrl: json['file_url'] ?? '',
        linkUrl: json['link_url'] ?? '',
      );
}

class Enrollment {
  final String id;
  final String userName;
  final String userEmail;
  final String role;
  final String status;

  Enrollment({
    required this.id,
    required this.userName,
    required this.userEmail,
    required this.role,
    required this.status,
  });

  factory Enrollment.fromJson(Map<String, dynamic> json) => Enrollment(
        id: json['id'].toString(),
        userName: json['user_name'] ?? '',
        userEmail: json['user_email'] ?? '',
        role: json['role'] ?? '',
        status: json['status'] ?? '',
      );
}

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
        createdAt: _date(json['created_at']),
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

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String type;
  final String relativeLink;
  final bool isRead;
  final DateTime? createdAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.relativeLink,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json['id'].toString(),
        title: json['title'] ?? '',
        body: json['body'] ?? '',
        type: json['type'] ?? '',
        relativeLink: json['relative_link'] ?? '',
        isRead: json['is_read'] == true,
        createdAt: _date(json['created_at']),
      );
}

class CalendarItem {
  final String id;
  final String type;
  final String title;
  final DateTime? startAt;
  final DateTime? endAt;
  final String videoLink;
  final String? classroomId;

  CalendarItem({
    required this.id,
    required this.type,
    required this.title,
    required this.startAt,
    required this.endAt,
    required this.videoLink,
    required this.classroomId,
  });

  factory CalendarItem.fromJson(Map<String, dynamic> json) => CalendarItem(
        id: json['id'].toString(),
        type: json['type'] ?? json['event_type'] ?? 'event',
        title: json['title'] ?? '',
        startAt: _date(json['start_at']),
        endAt: _date(json['end_at']),
        videoLink: json['video_link'] ?? '',
        classroomId: json['classroom_id']?.toString(),
      );
}

class GradeTrendPoint {
  final String label;
  final num value;
  final num maxPoints;
  final num percentage;

  GradeTrendPoint({
    required this.label,
    required this.value,
    this.maxPoints = 100,
    this.percentage = 0,
  });

  factory GradeTrendPoint.fromJson(Map<String, dynamic> json) {
    final points = json['value'] is num
        ? json['value'] as num
        : (json['points_awarded'] is num ? json['points_awarded'] as num : 0);
    final maxPoints = json['max_points'] is num ? json['max_points'] as num : 100;
    final percentage = json['percentage'] is num
        ? json['percentage'] as num
        : (maxPoints > 0 ? (points / maxPoints) * 100 : 0);
    return GradeTrendPoint(
      label: (json['label'] ??
              json['title'] ??
              json['assignment_title'] ??
              json['assignment'] ??
              '')
          .toString(),
      value: points,
      maxPoints: maxPoints,
      percentage: percentage,
    );
  }
}

DateTime? _date(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
