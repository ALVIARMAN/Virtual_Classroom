import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/app_models.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../repositories/resources_repository.dart';

final resourcesRepositoryProvider = Provider<ResourcesRepository>((ref) {
  return ResourcesRepository(ref.watch(apiServiceProvider));
});

class ResourcesNotifier extends FamilyAsyncNotifier<List<ClassroomResource>, String> {
  String _query = '';

  @override
  Future<List<ClassroomResource>> build(String classId) async {
    final items = await ref.read(resourcesRepositoryProvider).getResources(classId);
    if (_query.isEmpty) return items;
    return items.where((r) => r.name.toLowerCase().contains(_query.toLowerCase())).toList();
  }

  void setQuery(String query) {
    _query = query;
    ref.invalidateSelf();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }
}

final resourcesProvider =
    AsyncNotifierProvider.family<ResourcesNotifier, List<ClassroomResource>, String>(
  ResourcesNotifier.new,
);
