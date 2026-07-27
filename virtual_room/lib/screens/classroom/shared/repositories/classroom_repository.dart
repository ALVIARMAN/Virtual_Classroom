import '../../../../models/classroom.dart';
import '../../../../services/api_service.dart';

class ClassroomRepository {
  ClassroomRepository(this._api);

  final ApiService _api;

  Future<Classroom> updateClassroom({
    required String classroomId,
    String? name,
    String? description,
    bool? requiresApproval,
    String? videoLink,
  }) async {
    final res = await _api.updateClassroom(
      classroomId: classroomId,
      name: name,
      description: description,
      requiresApproval: requiresApproval,
      videoLink: videoLink,
    );
    return Classroom.fromJson(res);
  }

  Future<void> deleteClassroom(String classroomId) => _api.deleteClassroom(classroomId);
}
