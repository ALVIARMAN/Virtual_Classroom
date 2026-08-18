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
  final double maxPoints;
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
        maxPoints: _toDouble(json['max_points'], 100.0),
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
  final double? pointsAwarded;
  final double? maxPoints;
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
    this.maxPoints,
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
        pointsAwarded: json['points_awarded'] != null ? _toDouble(json['points_awarded']) : null,
        maxPoints: json['max_points'] != null ? _toDouble(json['max_points']) : null,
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
  final String? userAvatarUrl;
  final String role;
  final String status;

  Enrollment({
    required this.id,
    required this.userName,
    required this.userEmail,
    this.userAvatarUrl,
    required this.role,
    required this.status,
  });

  factory Enrollment.fromJson(Map<String, dynamic> json) => Enrollment(
        id: json['id'].toString(),
        userName: json['user_name'] ?? '',
        userEmail: json['user_email'] ?? '',
        userAvatarUrl: json['user_avatar_url'],
        role: json['role'] ?? '',
        status: json['status'] ?? '',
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
    final points = _toDouble(json['value'] ?? json['points_awarded']);
    final maxPoints = _toDouble(json['max_points'], 100.0);
    final percentage = json['percentage'] != null
        ? _toDouble(json['percentage'])
        : (maxPoints > 0 ? (points / maxPoints) * 100 : 0.0);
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

double _toDouble(dynamic value, [double defaultValue = 0.0]) {
  if (value == null) return defaultValue;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? defaultValue;
  return defaultValue;
}

DateTime? _date(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
