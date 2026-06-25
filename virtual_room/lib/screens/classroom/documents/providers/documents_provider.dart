import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/app_models.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../models/document_category.dart';
import '../repositories/documents_repository.dart';

final documentsRepositoryProvider = Provider<DocumentsRepository>((ref) {
  return DocumentsRepository(ref.watch(apiServiceProvider));
});

final documentCategoryFilterProvider =
    StateProvider.family<DocumentCategory?, String>((ref, classId) => null);

/// Current folder id; null = classroom root.
final documentFolderProvider = StateProvider.family<String?, String>((ref, classId) => null);

class DocumentsNotifier extends FamilyAsyncNotifier<List<ClassroomResource>, String> {
  String _query = '';

  @override
  Future<List<ClassroomResource>> build(String classId) async {
    final category = ref.watch(documentCategoryFilterProvider(classId));
    final parentId = ref.watch(documentFolderProvider(classId));
    final docs = await ref.read(documentsRepositoryProvider).getDocuments(
          classId,
          category: category?.apiValue,
          parentId: parentId,
        );
    return _filter(docs);
  }

  List<ClassroomResource> _filter(List<ClassroomResource> docs) {
    if (_query.isEmpty) return docs;
    return docs.where((d) => d.name.toLowerCase().contains(_query.toLowerCase())).toList();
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

final documentsProvider =
    AsyncNotifierProvider.family<DocumentsNotifier, List<ClassroomResource>, String>(
  DocumentsNotifier.new,
);
