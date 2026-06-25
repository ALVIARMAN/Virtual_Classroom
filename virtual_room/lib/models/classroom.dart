class Classroom {
  final String id;
  final String name;
  final String code;
  final String? description;
  final String? status;
  final bool requiresApproval;
  final String? videoLink;
  final String? createdByName;

  Classroom({
    required this.id,
    required this.name,
    required this.code,
    this.description,
    this.status,
    this.requiresApproval = false,
    this.videoLink,
    this.createdByName,
  });

  factory Classroom.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    if (rawId == null) {
      throw FormatException('Classroom response is missing id.');
    }
    return Classroom(
        id: rawId.toString(),
        name: json['name'] ?? '',
        code: json['code'] ?? '',
        description: json['description'],
        status: json['status'],
        requiresApproval: json['requires_approval'] == true,
        videoLink: json['video_link'],
        createdByName: json['created_by_name'],
      );
  }
}
