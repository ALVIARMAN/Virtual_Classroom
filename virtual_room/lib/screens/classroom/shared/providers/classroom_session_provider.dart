import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/permissions/permission_service.dart';
import '../../../../models/classroom.dart';
import '../../../../models/user.dart';
import '../../../../services/api_service.dart';
import '../repositories/classroom_repository.dart';

class ClassroomSession {
  const ClassroomSession({
    required this.classroom,
    required this.user,
    required this.permissionService,
  });

  final Classroom classroom;
  final User user;
  final PermissionService permissionService;

  bool get isTeacher => permissionService.isTeacher(user);
}

class ClassroomSessionNotifier extends FamilyAsyncNotifier<ClassroomSession, String> {
  @override
  Future<ClassroomSession> build(String classId) async {
    final api = ref.read(apiServiceProvider);
    final results = await Future.wait([
      api.getMe(),
      api.getClassroom(classId),
    ]);
    return ClassroomSession(
      classroom: Classroom.fromJson(results[1]),
      user: User.fromJson(results[0]),
      permissionService: const PermissionService(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }
}

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

final classroomRepositoryProvider = Provider<ClassroomRepository>((ref) {
  return ClassroomRepository(ref.watch(apiServiceProvider));
});

final classroomSessionProvider =
    AsyncNotifierProvider.family<ClassroomSessionNotifier, ClassroomSession, String>(
  ClassroomSessionNotifier.new,
);

final activeMeetingProvider = FutureProvider.family<Map<String, dynamic>?, String>((ref, classId) async {
  final api = ref.read(apiServiceProvider);
  
  // Refresh this provider every 5 seconds to detect new meetings promptly
  final link = ref.keepAlive();
  final timer = Timer(const Duration(seconds: 5), () {
    ref.invalidateSelf();
  });
  ref.onDispose(() => timer.cancel());

  return api.getActiveMeeting(classId);
});
