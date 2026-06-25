import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/app_models.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../repositories/members_repository.dart';

final membersRepositoryProvider = Provider<MembersRepository>((ref) {
  return MembersRepository(ref.watch(apiServiceProvider));
});

class MembersNotifier extends FamilyAsyncNotifier<List<Enrollment>, String> {
  @override
  Future<List<Enrollment>> build(String classId) async {
    return ref.read(membersRepositoryProvider).getEnrollments(classId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }
}

final membersProvider =
    AsyncNotifierProvider.family<MembersNotifier, List<Enrollment>, String>(
  MembersNotifier.new,
);
