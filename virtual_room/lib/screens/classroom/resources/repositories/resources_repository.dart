import 'package:file_picker/file_picker.dart';

import '../../../../models/app_models.dart';
import '../../../../services/api_service.dart';

class ResourcesRepository {
  ResourcesRepository(this._api);

  final ApiService _api;

  Future<List<ClassroomResource>> getResources(String classroomId) async {
    final res = await _api.getResources(classroomId);
    return res
        .map((item) => ClassroomResource.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> addLink({
    required String classroomId,
    required String name,
    required String linkUrl,
  }) =>
      _api.createLinkResource(classroomId: classroomId, name: name, linkUrl: linkUrl);

  Future<void> uploadFile({
    required String classroomId,
    required String name,
    required PlatformFile file,
  }) =>
      _api.uploadResource(classroomId: classroomId, name: name, file: file);

  Future<void> deleteResource(String resourceId) => _api.deleteResource(resourceId);
}
