class Post {
  final String id;
  final String title;
  final String subheading;
  final String content;
  final String authorId;
  final String authorName;
  final String? authorAvatarUrl;
  final String bannerColor;
  final String? bannerImageUrl;
  final DateTime? createdAt;
  final int reactionCount;
  final int commentCount;
  final List<PostComment> comments;
  final List<AnnouncementAttachment> attachments;

  Post({
    required this.id,
    required this.title,
    this.subheading = '',
    required this.content,
    required this.authorId,
    required this.authorName,
    this.authorAvatarUrl,
    this.bannerColor = '#5A61C6',
    this.bannerImageUrl,
    this.createdAt,
    this.reactionCount = 0,
    this.commentCount = 0,
    this.comments = const [],
    this.attachments = const [],
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
        id: json['id'].toString(),
        title: json['title'] ?? '',
        subheading: json['subheading'] ?? '',
        content: json['content'] ?? '',
        authorId: json['author'].toString(),
        authorName: json['author_name'] ?? '',
        authorAvatarUrl: json['author_avatar_url'],
        bannerColor: json['banner_color'] ?? '#5A61C6',
        bannerImageUrl: json['banner_image'],
        createdAt: json['created_at'] == null
            ? null
            : DateTime.tryParse(json['created_at'].toString()),
        reactionCount:
            json['reaction_count'] is int ? json['reaction_count'] as int : 0,
        commentCount:
            json['comment_count'] is int ? json['comment_count'] as int : 0,
        comments: (json['comments'] as List? ?? [])
            .map((e) => PostComment.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        attachments: (json['attachments'] as List? ?? [])
            .map((e) => AnnouncementAttachment.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class PostComment {
  final String id;
  final String authorId;
  final String authorName;
  final String? authorAvatarUrl;
  final String content;
  final DateTime? createdAt;
  final List<CommentAttachment> attachments;

  PostComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.content,
    this.createdAt,
    this.attachments = const [],
  });

  factory PostComment.fromJson(Map<String, dynamic> json) => PostComment(
        id: json['id'].toString(),
        authorId: json['author'].toString(),
        authorName: json['author_name'] ?? '',
        authorAvatarUrl: json['author_avatar_url'],
        content: json['content'] ?? '',
        createdAt: json['created_at'] == null
            ? null
            : DateTime.tryParse(json['created_at'].toString()),
        attachments: (json['attachments'] as List? ?? [])
            .map((e) => CommentAttachment.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class AnnouncementAttachment {
  final String id;
  final String fileName;
  final String fileUrl;
  final int fileSize;
  final DateTime? uploadedAt;

  AnnouncementAttachment({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    required this.fileSize,
    this.uploadedAt,
  });

  factory AnnouncementAttachment.fromJson(Map<String, dynamic> json) => AnnouncementAttachment(
        id: json['id'].toString(),
        fileName: json['file_name'] ?? 'Attachment',
        fileUrl: json['file_url'] ?? '',
        fileSize: json['file_size'] is int ? json['file_size'] as int : 0,
        uploadedAt: json['uploaded_at'] == null
            ? null
            : DateTime.tryParse(json['uploaded_at'].toString()),
      );
}

class CommentAttachment {
  final String id;
  final String fileName;
  final String fileUrl;
  final int fileSize;
  final DateTime? uploadedAt;

  CommentAttachment({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    required this.fileSize,
    this.uploadedAt,
  });

  factory CommentAttachment.fromJson(Map<String, dynamic> json) => CommentAttachment(
        id: json['id'].toString(),
        fileName: json['file_name'] ?? 'Attachment',
        fileUrl: json['file_url'] ?? '',
        fileSize: json['file_size'] is int ? json['file_size'] as int : 0,
        uploadedAt: json['uploaded_at'] == null
            ? null
            : DateTime.tryParse(json['uploaded_at'].toString()),
      );
}
