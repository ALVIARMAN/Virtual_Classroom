import '../../../../models/post.dart';
import '../../../../services/api_service.dart';

class ActivityRepository {
  ActivityRepository(this._api);

  final ApiService _api;

  Future<List<Post>> getAnnouncements(String classroomId) async {
    final res = await _api.getAnnouncements(classroomId);
    return res
        .map((p) => Post.fromJson(Map<String, dynamic>.from(p as Map)))
        .toList();
  }

  Future<void> createAnnouncement({
    required String classroomId,
    required String title,
    required String content,
  }) =>
      _api.createAnnouncement(
        classroomId: classroomId,
        title: title,
        content: content,
      );

  Future<void> commentAnnouncement({
    required String announcementId,
    required String content,
  }) =>
      _api.commentAnnouncement(announcementId: announcementId, content: content);

  Future<void> reactAnnouncement(String announcementId) =>
      _api.reactAnnouncement(announcementId: announcementId);
}
