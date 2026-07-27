import 'package:file_picker/file_picker.dart';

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
    String subheading = '',
    required String content,
    String bannerColor = '#5A61C6',
    PlatformFile? bannerImage,
    List<PlatformFile> files = const [],
  }) =>
      _api.createAnnouncement(
        classroomId: classroomId,
        title: title,
        subheading: subheading,
        content: content,
        bannerColor: bannerColor,
        bannerImage: bannerImage,
        files: files,
      );

  Future<void> updateAnnouncement({
    required String announcementId,
    String? title,
    String? subheading,
    String? content,
    String? bannerColor,
    PlatformFile? bannerImage,
    List<PlatformFile> files = const [],
  }) =>
      _api.updateAnnouncement(
        announcementId: announcementId,
        title: title,
        subheading: subheading,
        content: content,
        bannerColor: bannerColor,
        bannerImage: bannerImage,
        files: files,
      );

  Future<void> deleteAnnouncement(String announcementId) =>
      _api.deleteAnnouncement(announcementId);

  Future<void> commentAnnouncement({
    required String announcementId,
    required String content,
    List<PlatformFile> files = const [],
  }) =>
      _api.commentAnnouncement(
        announcementId: announcementId,
        content: content,
        files: files,
      );

  Future<void> updateComment({
    required String commentId,
    required String content,
    List<PlatformFile> files = const [],
  }) =>
      _api.updateComment(
        commentId: commentId,
        content: content,
        files: files,
      );

  Future<void> deleteComment(String commentId) =>
      _api.deleteComment(commentId);

  Future<void> reactAnnouncement(String announcementId) =>
      _api.reactAnnouncement(announcementId: announcementId);
}
