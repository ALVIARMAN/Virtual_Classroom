class Post {
  final String id;
  final String title;
  final String content;
  final String authorName;
  final DateTime? createdAt;
  final int reactionCount;
  final int commentCount;
  final List<PostComment> comments;

  Post({
    required this.id,
    required this.title,
    required this.content,
    required this.authorName,
    this.createdAt,
    this.reactionCount = 0,
    this.commentCount = 0,
    this.comments = const [],
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
        id: json['id'].toString(),
        title: json['title'] ?? '',
        content: json['content'] ?? '',
        authorName: json['author_name'] ?? '',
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
      );
}

class PostComment {
  final String id;
  final String authorName;
  final String content;
  final DateTime? createdAt;

  PostComment({
    required this.id,
    required this.authorName,
    required this.content,
    this.createdAt,
  });

  factory PostComment.fromJson(Map<String, dynamic> json) => PostComment(
        id: json['id'].toString(),
        authorName: json['author_name'] ?? '',
        content: json['content'] ?? '',
        createdAt: json['created_at'] == null
            ? null
            : DateTime.tryParse(json['created_at'].toString()),
      );
}
