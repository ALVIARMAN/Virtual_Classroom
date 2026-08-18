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
        averagePercentage: _toDouble(json['average_percentage']),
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
  final double maxPoints;
  final String status;

  factory PendingGradeItem.fromJson(Map<String, dynamic> json) => PendingGradeItem(
        submissionId: json['submission_id'].toString(),
        studentName: json['student_name'] ?? '',
        assignmentTitle: json['assignment_title'] ?? '',
        assignmentId: json['assignment_id'].toString(),
        maxPoints: _toDouble(json['max_points'], 100.0),
        status: json['status'] ?? '',
      );
}

class StudentMark {
  const StudentMark({
    required this.studentName,
    required this.points,
    required this.percentage,
  });

  final String studentName;
  final double points;
  final double percentage;

  factory StudentMark.fromJson(Map<String, dynamic> json) => StudentMark(
        studentName: json['student_name'] ?? '',
        points: _toDouble(json['points']),
        percentage: _toDouble(json['percentage']),
      );
}

class AssignmentStats {
  const AssignmentStats({
    required this.assignmentId,
    required this.assignmentTitle,
    required this.average,
    required this.maxPoints,
    required this.averagePercentage,
    required this.high,
    required this.low,
    required this.studentMarks,
  });

  final String assignmentId;
  final String assignmentTitle;
  final double? average;
  final double maxPoints;
  final double averagePercentage;
  final double? high;
  final double? low;
  final List<StudentMark> studentMarks;

  factory AssignmentStats.fromJson(Map<String, dynamic> json) => AssignmentStats(
        assignmentId: json['assignment_id'].toString(),
        assignmentTitle: json['assignment_title'] ?? '',
        average: json['average'] != null ? _toDouble(json['average']) : null,
        maxPoints: _toDouble(json['max_points'], 100.0),
        averagePercentage: _toDouble(json['average_percentage']),
        high: json['high'] != null ? _toDouble(json['high']) : null,
        low: json['low'] != null ? _toDouble(json['low']) : null,
        studentMarks: (json['student_marks'] as List? ?? [])
            .map((e) => StudentMark.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class GradeDashboard {
  const GradeDashboard({
    required this.averagePercentage,
    required this.topPerformers,
    required this.lowestPerformers,
    required this.distribution,
    required this.missingSubmissions,
    required this.perAssignmentStats,
    required this.pendingCount,
    this.pendingItems = const [],
  });

  final double averagePercentage;
  final List<StudentPerformer> topPerformers;
  final List<StudentPerformer> lowestPerformers;
  final List<GradeDistributionBucket> distribution;
  final List<MissingSubmission> missingSubmissions;
  final List<AssignmentStats> perAssignmentStats;
  final int pendingCount;
  final List<PendingGradeItem> pendingItems;

  factory GradeDashboard.fromJson(Map<String, dynamic> json) => GradeDashboard(
        averagePercentage: _toDouble(json['average_percentage']),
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
        perAssignmentStats: (json['per_assignment_stats'] as List? ?? [])
            .map((e) => AssignmentStats.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        pendingCount: json['pending_count'] is int ? json['pending_count'] as int : 0,
        pendingItems: (json['pending_items'] as List? ?? [])
            .map((e) => PendingGradeItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

double _toDouble(dynamic value, [double defaultValue = 0.0]) {
  if (value == null) return defaultValue;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? defaultValue;
  return defaultValue;
}

