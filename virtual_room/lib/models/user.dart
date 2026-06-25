class User {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String role;
  final String? username;
  final String? avatarUrl;
  final String? organizationId;

  User({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
    this.username,
    this.avatarUrl,
    this.organizationId,
  });

  String get fullName => '$firstName $lastName'.trim();

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'].toString(),
        firstName: json['first_name'] ?? '',
        lastName: json['last_name'] ?? '',
        email: json['email'] ?? '',
        role: json['role'] ?? 'STUDENT',
        username: json['username'],
        avatarUrl: json['avatar_url'],
        organizationId: json['organization_id']?.toString(),
      );
}
