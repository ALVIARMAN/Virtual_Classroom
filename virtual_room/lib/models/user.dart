class User {
  final String id;
  final String fullName;
  final String email;
  final String role;
  final String? username;
  final String? avatarUrl;
  final String? organizationId;

  User({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.username,
    this.avatarUrl,
    this.organizationId,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'].toString(),
        fullName: json['full_name'] ?? '',
        email: json['email'] ?? '',
        role: json['role'] ?? 'STUDENT',
        username: json['username'],
        avatarUrl: json['avatar_url'],
        organizationId: json['organization_id']?.toString(),
      );
}
