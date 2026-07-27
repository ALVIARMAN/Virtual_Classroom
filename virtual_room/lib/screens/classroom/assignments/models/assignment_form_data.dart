class AssignmentFormData {
  const AssignmentFormData({
    required this.title,
    required this.instructions,
    required this.deadline,
    required this.maxPoints,
    required this.status,
    this.assignToAll = true,
    this.selectedStudentIds = const [],
  });

  final String title;
  final String instructions;
  final DateTime deadline;
  final int maxPoints;
  final String status;
  final bool assignToAll;
  final List<String> selectedStudentIds;

  bool get isDraft => status == 'DRAFT';
  bool get isPublished => status == 'PUBLISHED';
}

enum StudentAssignmentBucket { pending, submitted, overdue }

StudentAssignmentBucket bucketForAssignment({
  required DateTime? deadline,
  required bool hasSubmission,
}) {
  if (hasSubmission) return StudentAssignmentBucket.submitted;
  if (deadline != null && DateTime.now().isAfter(deadline)) {
    return StudentAssignmentBucket.overdue;
  }
  return StudentAssignmentBucket.pending;
}
