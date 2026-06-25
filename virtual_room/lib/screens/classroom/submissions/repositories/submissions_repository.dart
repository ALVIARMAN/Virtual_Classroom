import '../../../../models/app_models.dart';
import '../../../../services/api_service.dart';

class SubmissionsRepository {
  SubmissionsRepository(this._api);

  final ApiService _api;

  Future<List<Submission>> getSubmissions(String assignmentId) async {
    final res = await _api.getSubmissions(assignmentId);
    return res
        .map((item) => Submission.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Submission?> getMySubmission(String assignmentId) async {
    final res = await _api.getMySubmission(assignmentId);
    if (res == null) return null;
    return Submission.fromJson(res);
  }

  Future<void> gradeSubmission({
    required String submissionId,
    required int pointsAwarded,
    String feedback = '',
    bool publish = true,
  }) =>
      _api.gradeSubmission(
        submissionId: submissionId,
        pointsAwarded: pointsAwarded,
        feedback: feedback,
        publish: publish,
      );
}
