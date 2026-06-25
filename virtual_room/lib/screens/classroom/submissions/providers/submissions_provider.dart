import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/app_models.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../repositories/submissions_repository.dart';

final submissionsRepositoryProvider = Provider<SubmissionsRepository>((ref) {
  return SubmissionsRepository(ref.watch(apiServiceProvider));
});

class SubmissionsNotifier extends FamilyAsyncNotifier<List<Submission>, String> {
  @override
  Future<List<Submission>> build(String assignmentId) async {
    return ref.read(submissionsRepositoryProvider).getSubmissions(assignmentId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }
}

final submissionsProvider =
    AsyncNotifierProvider.family<SubmissionsNotifier, List<Submission>, String>(
  SubmissionsNotifier.new,
);
