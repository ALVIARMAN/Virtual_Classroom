import 'package:file_picker/file_picker.dart';

import '../../../../models/app_models.dart';
import '../../../../services/api_service.dart';

class DocumentsRepository {
  DocumentsRepository(this._api);

  final ApiService _api;

  Future<List<ClassroomResource>> getDocuments(
    String classroomId, {
    String? category,
    String? parentId,
  }) async {
    final res = await _api.getResources(
      classroomId,
      type: null,
      category: category,
      parentId: parentId,
    );
    return res
        .map((item) => ClassroomResource.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> uploadDocument({
    required String classroomId,
    required PlatformFile file,
    required String category,
    String? parentId,
    String? name,
  }) =>
      _api.uploadResource(
        classroomId: classroomId,
        name: name ?? file.name,
        file: file,
        category: category,
        parentId: parentId,
      );

  Future<void> createFolder({
    required String classroomId,
    required String name,
    String? parentId,
    String? category,
  }) =>
      _api.createFolderResource(
        classroomId: classroomId,
        name: name,
        parentId: parentId,
        category: category,
      );

  Future<void> deleteDocument(String resourceId) => _api.deleteResource(resourceId);
}
