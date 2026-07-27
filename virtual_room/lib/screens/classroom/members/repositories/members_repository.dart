import '../../../../models/app_models.dart';
import '../../../../services/api_service.dart';

class MembersRepository {
  MembersRepository(this._api);

  final ApiService _api;

  Future<List<Enrollment>> getEnrollments(String classroomId) async {
    final res = await _api.getEnrollments(classroomId);
    return res
        .map((item) => Enrollment.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> approveEnrollment({
    required String classroomId,
    required String enrollmentId,
    required bool approve,
  }) =>
      _api.approveEnrollment(
        classroomId: classroomId,
        enrollmentId: enrollmentId,
        approve: approve,
      );
}
