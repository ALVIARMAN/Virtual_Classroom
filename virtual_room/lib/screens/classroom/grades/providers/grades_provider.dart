import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/app_models.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../models/grade_dashboard.dart';
import '../repositories/grades_repository.dart';

final gradesRepositoryProvider = Provider<GradesRepository>((ref) {
  return GradesRepository(ref.watch(apiServiceProvider));
});

class TeacherGradeDashboardNotifier extends FamilyAsyncNotifier<GradeDashboard, String> {
  @override
  Future<GradeDashboard> build(String classId) async {
    return ref.read(gradesRepositoryProvider).getDashboard(classId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }
}

class StudentClassGradesNotifier extends FamilyAsyncNotifier<List<GradeTrendPoint>, String> {
  @override
  Future<List<GradeTrendPoint>> build(String classId) async {
    return ref.read(gradesRepositoryProvider).getClassroomTrend(classId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }
}

final teacherGradeDashboardProvider =
    AsyncNotifierProvider.family<TeacherGradeDashboardNotifier, GradeDashboard, String>(
  TeacherGradeDashboardNotifier.new,
);

final studentClassGradesProvider =
    AsyncNotifierProvider.family<StudentClassGradesNotifier, List<GradeTrendPoint>, String>(
  StudentClassGradesNotifier.new,
);
