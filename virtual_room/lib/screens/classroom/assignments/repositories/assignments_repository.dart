import 'package:file_picker/file_picker.dart';

import '../../../../models/app_models.dart';
import '../../../../services/api_service.dart';

class AssignmentsRepository {
  AssignmentsRepository(this._api);

  final ApiService _api;

  Future<List<Assignment>> getAssignments(String classroomId, {String? status}) async {
    final res = await _api.getAssignments(classroomId, status: status);
    return res
        .map((item) => Assignment.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Assignment> getAssignment(String assignmentId) async {
    final res = await _api.getAssignment(assignmentId);
    return Assignment.fromJson(res);
  }

  Future<Assignment> createAssignment({
    required String classroomId,
    required String title,
    required String description,
    required DateTime deadline,
    int maxPoints = 100,
    String status = 'PUBLISHED',
  }) async {
    final res = await _api.createAssignment(
      classroomId: classroomId,
      title: title,
      description: description,
      deadline: deadline,
      maxPoints: maxPoints,
      status: status,
    );
    return Assignment.fromJson(res);
  }

  Future<Assignment> updateAssignment({
    required String assignmentId,
    String? title,
    String? description,
    DateTime? deadline,
    int? maxPoints,
    String? status,
  }) async {
    final res = await _api.updateAssignment(
      assignmentId: assignmentId,
      title: title,
      description: description,
      deadline: deadline,
      maxPoints: maxPoints,
      status: status,
    );
    return Assignment.fromJson(res);
  }

  Future<void> deleteAssignment(String assignmentId) =>
      _api.deleteAssignment(assignmentId);

  Future<List<AssignmentAttachment>> uploadAttachments({
    required String assignmentId,
    required List<PlatformFile> files,
  }) async {
    final res = await _api.uploadAssignmentAttachments(
      assignmentId: assignmentId,
      files: files,
    );
    return res
        .map((item) => AssignmentAttachment.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> deleteAttachment(String attachmentId) =>
      _api.deleteAssignmentAttachment(attachmentId);

  Future<void> submitAssignment({
    required String assignmentId,
    required List<PlatformFile> files,
  }) =>
      _api.submitAssignment(assignmentId: assignmentId, files: files);

  Future<void> deleteSubmission(String assignmentId) =>
      _api.deleteSubmission(assignmentId);
}
