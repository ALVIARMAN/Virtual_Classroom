class Classroom {
  final String id;
  final String name;
  final String code;
  final String? status;
  final bool requiresApproval;
  final String? videoLink;
  final String? logoUrl;
  final String? createdById;
  final String? createdByName;
  final String? organizationName;
  final String? myEnrollmentStatus;

  Classroom({
    required this.id,
    required this.name,
    required this.code,
    this.status,
    this.requiresApproval = false,
    this.videoLink,
    this.logoUrl,
    this.createdById,
    this.createdByName,
    this.organizationName,
    this.myEnrollmentStatus,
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
        status: json['status'],
        requiresApproval: json['requires_approval'] == true,
        videoLink: json['video_link'],
        logoUrl: json['logo_url'],
        createdById: json['created_by']?.toString(),
        createdByName: json['created_by_name'],
        organizationName: json['organization_name'],
        myEnrollmentStatus: json['my_enrollment_status'],
      );
  }
}
