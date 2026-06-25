class Post {
  final String id;
  final String title;
  final String content;
  final String authorName;
  final DateTime? createdAt;
  final int reactionCount;
  final int commentCount;

  Post({
    required this.id,
    required this.title,
    required this.content,
    required this.authorName,
    this.createdAt,
    this.reactionCount = 0,
    this.commentCount = 0,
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
      );
}
