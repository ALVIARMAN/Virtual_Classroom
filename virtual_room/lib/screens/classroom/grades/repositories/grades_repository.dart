import '../../../../models/app_models.dart';
import '../../../../services/api_service.dart';
import '../models/grade_dashboard.dart';

class GradesRepository {
  GradesRepository(this._api);

  final ApiService _api;

  Future<Map<String, dynamic>> getClassStats(String classroomId) =>
      _api.getClassGradeStats(classroomId);

  Future<GradeDashboard> getDashboard(String classroomId) async {
    final res = await _api.getClassGradeDashboard(classroomId);
    return GradeDashboard.fromJson(res);
  }

  Future<List<int>> exportGradesCsv(String classroomId) =>
      _api.exportClassGradesCsv(classroomId);

  Future<List<GradeTrendPoint>> getClassroomTrend(String classroomId) async {
    final res = await _api.getClassroomGradeTrend(classroomId);
    return res
        .map((item) => GradeTrendPoint.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<List<GradeTrendPoint>> getMyTrend() async {
    final res = await _api.getMyGradeTrend();
    return res
        .map((item) => GradeTrendPoint.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }
}
