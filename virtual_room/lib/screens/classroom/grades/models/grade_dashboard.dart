class GradeDistributionBucket {
  const GradeDistributionBucket({required this.bucket, required this.count});

  final String bucket;
  final int count;

  factory GradeDistributionBucket.fromJson(Map<String, dynamic> json) =>
      GradeDistributionBucket(
        bucket: json['bucket'] ?? '',
        count: json['count'] is int ? json['count'] as int : 0,
      );
}

class StudentPerformer {
  const StudentPerformer({
    required this.studentId,
    required this.studentName,
    required this.averagePercentage,
    required this.gradedCount,
  });

  final String studentId;
  final String studentName;
  final double averagePercentage;
  final int gradedCount;

  factory StudentPerformer.fromJson(Map<String, dynamic> json) => StudentPerformer(
        studentId: json['student_id'].toString(),
        studentName: json['student_name'] ?? '',
        averagePercentage: json['average_percentage'] is num
            ? (json['average_percentage'] as num).toDouble()
            : 0,
        gradedCount: json['graded_count'] is int ? json['graded_count'] as int : 0,
      );
}

class MissingSubmission {
  const MissingSubmission({
    required this.studentId,
    required this.studentName,
    required this.assignmentId,
    required this.assignmentTitle,
  });

  final String studentId;
  final String studentName;
  final String assignmentId;
  final String assignmentTitle;

  factory MissingSubmission.fromJson(Map<String, dynamic> json) => MissingSubmission(
        studentId: json['student_id'].toString(),
        studentName: json['student_name'] ?? '',
        assignmentId: json['assignment_id'].toString(),
        assignmentTitle: json['assignment_title'] ?? '',
      );
}

class PendingGradeItem {
  const PendingGradeItem({
    required this.submissionId,
    required this.studentName,
    required this.assignmentTitle,
    required this.assignmentId,
    required this.maxPoints,
    required this.status,
  });

  final String submissionId;
  final String studentName;
  final String assignmentTitle;
  final String assignmentId;
  final int maxPoints;
  final String status;

  factory PendingGradeItem.fromJson(Map<String, dynamic> json) => PendingGradeItem(
        submissionId: json['submission_id'].toString(),
        studentName: json['student_name'] ?? '',
        assignmentTitle: json['assignment_title'] ?? '',
        assignmentId: json['assignment_id'].toString(),
        maxPoints: json['max_points'] is int ? json['max_points'] as int : 100,
        status: json['status'] ?? '',
      );
}

class GradeDashboard {
  const GradeDashboard({
    required this.average,
    required this.high,
    required this.low,
    required this.topPerformers,
    required this.lowestPerformers,
    required this.distribution,
    required this.missingSubmissions,
    required this.pendingGrading,
  });

  final double? average;
  final int? high;
  final int? low;
  final List<StudentPerformer> topPerformers;
  final List<StudentPerformer> lowestPerformers;
  final List<GradeDistributionBucket> distribution;
  final List<MissingSubmission> missingSubmissions;
  final List<PendingGradeItem> pendingGrading;

  factory GradeDashboard.fromJson(Map<String, dynamic> json) => GradeDashboard(
        average: json['average'] is num ? (json['average'] as num).toDouble() : null,
        high: json['high'] is int ? json['high'] as int : null,
        low: json['low'] is int ? json['low'] as int : null,
        topPerformers: (json['top_performers'] as List? ?? [])
            .map((e) => StudentPerformer.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        lowestPerformers: (json['lowest_performers'] as List? ?? [])
            .map((e) => StudentPerformer.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        distribution: (json['grade_distribution'] as List? ?? [])
            .map((e) => GradeDistributionBucket.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        missingSubmissions: (json['missing_submissions'] as List? ?? [])
            .map((e) => MissingSubmission.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        pendingGrading: (json['pending_grading'] as List? ?? [])
            .map((e) => PendingGradeItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}
