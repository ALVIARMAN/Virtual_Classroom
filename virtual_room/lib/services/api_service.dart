import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/network/api_exception.dart';
import '../core/network/dio_client.dart';

class ApiService {
  final Dio _dio = DioClient.instance.dio;

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final res = await _dio.post('/auth/login/', data: {
        'email': email.trim().toLowerCase(),
        'password': password,
      });
      return _saveTokensFromResponse(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    String role = 'STUDENT',
  }) async {
    _validatePassword(password);
    try {
      final res = await _dio.post('/auth/register/', data: {
        'full_name': fullName.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
        'role': role,
      });
      return _saveTokensFromResponse(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> logout() async {
    const storage = FlutterSecureStorage();
    final refresh = await storage.read(key: 'refresh');
    try {
      if (refresh != null) {
        await _dio.post('/auth/logout/', data: {'refresh': refresh});
      }
    } catch (_) {}
    await DioClient.instance.clearTokens();
  }

  Future<Map<String, dynamic>> getMe() async {
    try {
      final res = await _dio.get('/users/me/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getOrganizationMembers() async {
    try {
      final res = await _dio.get('/organizations/members/');
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> updateMe({
    required String fullName,
    String? username,
    String? role,
    String? avatarUrl,
    PlatformFile? avatarFile,
  }) async {
    try {
      if (avatarFile != null) {
        final multipart = await _multipartFromPlatformFile(avatarFile);
        if (multipart == null) {
          throw ApiException('Could not read selected file.');
        }
        final res = await _dio.patch('/users/me/', data: FormData.fromMap({
          'full_name': fullName.trim(),
          if (username != null) 'username': username.trim(),
          if (role != null) 'role': role,
          'avatar': multipart,
        }));
        return Map<String, dynamic>.from(res.data as Map);
      }

      final res = await _dio.patch('/users/me/', data: {
        'full_name': fullName.trim(),
        if (username != null) 'username': username.trim(),
        if (role != null) 'role': role,
        if (avatarUrl != null) 'avatar_url': avatarUrl.trim(),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> joinOrganization(String domain) async {
    try {
      final res = await _dio.post('/users/me/join-organization/', data: {
        'domain': domain.trim().toLowerCase(),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getClassrooms() async {
    try {
      final res = await _dio.get('/classrooms/');
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getAvailableClassrooms() async {
    try {
      final res = await _dio.get('/classrooms/available/');
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> createClassroom(
    String name, {
    String? description,
    bool requiresApproval = false,
    String? videoLink,
    PlatformFile? logo,
  }) async {
    try {
      final Map<String, dynamic> data = {
        'name': name.trim(),
        if (description != null && description.isNotEmpty) 'description': description,
        'requires_approval': requiresApproval,
        if (videoLink != null && videoLink.isNotEmpty) 'video_link': videoLink,
      };

      if (logo != null) {
        final m = await _multipartFromPlatformFile(logo);
        if (m != null) data['logo'] = m;
        final res = await _dio.post('/classrooms/', data: FormData.fromMap(data));
        return Map<String, dynamic>.from(res.data as Map);
      }

      final res = await _dio.post('/classrooms/', data: data);
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> joinClassroom(String code) async {
    try {
      final res = await _dio.post('/classrooms/join/', data: {
        'code': code.trim().toUpperCase(),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getAnnouncements(String classroomId) async {
    try {
      final res = await _dio.get('/classrooms/${_classroomPath(classroomId)}/announcements/');
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> getClassroom(String classroomId) async {
    try {
      final res = await _dio.get('/classrooms/${_classroomPath(classroomId)}/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> updateClassroom({
    required String classroomId,
    String? name,
    String? description,
    bool? requiresApproval,
    String? videoLink,
    String? status,
    PlatformFile? logo,
  }) async {
    try {
      final Map<String, dynamic> data = {
        if (name != null) 'name': name.trim(),
        if (description != null) 'description': description.trim(),
        if (requiresApproval != null) 'requires_approval': requiresApproval,
        if (videoLink != null) 'video_link': videoLink.trim(),
        if (status != null) 'status': status,
      };

      if (logo != null) {
        final m = await _multipartFromPlatformFile(logo);
        if (m != null) data['logo'] = m;
        final res = await _dio.patch('/classrooms/${_classroomPath(classroomId)}/', data: FormData.fromMap(data));
        return Map<String, dynamic>.from(res.data as Map);
      }

      final res = await _dio.patch('/classrooms/${_classroomPath(classroomId)}/', data: data);
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteClassroom(String classroomId) async {
    try {
      await _dio.delete('/classrooms/${_classroomPath(classroomId)}/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getEnrollments(String classroomId) async {
    try {
      final res = await _dio.get('/classrooms/${_classroomPath(classroomId)}/enrollments/');
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> approveEnrollment({
    required String classroomId,
    required String enrollmentId,
    required bool approve,
  }) async {
    try {
      final res = await _dio.post(
        '/classrooms/${_classroomPath(classroomId)}/enrollments/$enrollmentId/approve/',
        data: {'action': approve ? 'approve' : 'reject'},
      );
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> createAnnouncement({
    required String classroomId,
    required String title,
    String subheading = '',
    required String content,
    String bannerColor = '#5A61C6',
    PlatformFile? bannerImage,
    List<PlatformFile> files = const [],
  }) async {
    try {
      final Map<String, dynamic> data = {
        'classroom_id': int.parse(_classroomPath(classroomId)),
        'title': title.trim(),
        'subheading': subheading.trim(),
        'content': content.trim(),
        'banner_color': bannerColor,
      };

      if (bannerImage != null || files.isNotEmpty) {
        if (bannerImage != null) {
          final m = await _multipartFromPlatformFile(bannerImage);
          if (m != null) data['banner_image'] = m;
        }
        if (files.isNotEmpty) {
          final List<MultipartFile> multiparts = [];
          for (final f in files) {
            final m = await _multipartFromPlatformFile(f);
            if (m != null) multiparts.add(m);
          }
          data['files'] = multiparts;
        }
        final res = await _dio.post('/announcements/', data: FormData.fromMap(data));
        return Map<String, dynamic>.from(res.data as Map);
      }

      final res = await _dio.post('/announcements/', data: data);
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> updateAnnouncement({
    required String announcementId,
    String? title,
    String? subheading,
    String? content,
    String? bannerColor,
    PlatformFile? bannerImage,
    List<PlatformFile> files = const [],
  }) async {
    try {
      final Map<String, dynamic> data = {};
      if (title != null) data['title'] = title.trim();
      if (subheading != null) data['subheading'] = subheading.trim();
      if (content != null) data['content'] = content.trim();
      if (bannerColor != null) data['banner_color'] = bannerColor;

      if (bannerImage != null || files.isNotEmpty) {
        if (bannerImage != null) {
          final m = await _multipartFromPlatformFile(bannerImage);
          if (m != null) data['banner_image'] = m;
        }
        if (files.isNotEmpty) {
          final List<MultipartFile> multiparts = [];
          for (final f in files) {
            final m = await _multipartFromPlatformFile(f);
            if (m != null) multiparts.add(m);
          }
          data['files'] = multiparts;
        }
        final res = await _dio.patch('/announcements/$announcementId/', data: FormData.fromMap(data));
        return Map<String, dynamic>.from(res.data as Map);
      }

      final res = await _dio.patch('/announcements/$announcementId/', data: data);
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteAnnouncement(String announcementId) async {
    try {
      await _dio.delete('/announcements/$announcementId/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> commentAnnouncement({
    required String announcementId,
    required String content,
    List<PlatformFile> files = const [],
  }) async {
    try {
      if (files.isNotEmpty) {
        final List<MultipartFile> multiparts = [];
        for (final f in files) {
          final m = await _multipartFromPlatformFile(f);
          if (m != null) multiparts.add(m);
        }
        final res = await _dio.post(
          '/announcements/$announcementId/comments/',
          data: FormData.fromMap({
            'content': content.trim(),
            'files': multiparts,
          }),
        );
        return Map<String, dynamic>.from(res.data as Map);
      }

      final res = await _dio.post('/announcements/$announcementId/comments/', data: {
        'content': content.trim(),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> updateComment({
    required String commentId,
    required String content,
    List<PlatformFile> files = const [],
  }) async {
    try {
      final Map<String, dynamic> data = {'content': content.trim()};
      if (files.isNotEmpty) {
        final List<MultipartFile> multiparts = [];
        for (final f in files) {
          final m = await _multipartFromPlatformFile(f);
          if (m != null) multiparts.add(m);
        }
        data['files'] = multiparts;
        final res = await _dio.patch('/comments/$commentId/', data: FormData.fromMap(data));
        return Map<String, dynamic>.from(res.data as Map);
      }
      final res = await _dio.patch('/comments/$commentId/', data: data);
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteComment(String commentId) async {
    try {
      await _dio.delete('/comments/$commentId/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> reactAnnouncement({
    required String announcementId,
    String reactionType = 'LIKE',
  }) async {
    try {
      final res = await _dio.post('/announcements/$announcementId/react/', data: {
        'reaction_type': reactionType,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> removeAnnouncementReaction(String announcementId) async {
    try {
      await _dio.delete('/announcements/$announcementId/react/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getAssignments(String classroomId, {String? status}) async {
    try {
      final res = await _dio.get(
        '/classrooms/${_classroomPath(classroomId)}/assignments/',
        queryParameters: {
          if (status != null && status.isNotEmpty) 'status': status,
        },
      );
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> getAssignment(String assignmentId) async {
    try {
      final res = await _dio.get('/assignments/$assignmentId/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> createAssignment({
    required String classroomId,
    required String title,
    required String description,
    required DateTime deadline,
    num maxPoints = 100,
    String status = 'PUBLISHED',
  }) async {
    try {
      final res = await _dio.post('/assignments/', data: {
        'classroom_id': int.parse(_classroomPath(classroomId)),
        'title': title.trim(),
        'description': description.trim(),
        'deadline': deadline.toIso8601String(),
        'max_points': maxPoints,
        'status': status,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> updateAssignment({
    required String assignmentId,
    String? title,
    String? description,
    DateTime? deadline,
    num? maxPoints,
    String? status,
  }) async {
    try {
      final res = await _dio.patch('/assignments/$assignmentId/', data: {
        if (title != null) 'title': title.trim(),
        if (description != null) 'description': description.trim(),
        if (deadline != null) 'deadline': deadline.toIso8601String(),
        if (maxPoints != null) 'max_points': maxPoints,
        if (status != null) 'status': status,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteAssignment(String assignmentId) async {
    try {
      await _dio.delete('/assignments/$assignmentId/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> uploadAssignmentAttachments({
    required String assignmentId,
    required List<PlatformFile> files,
  }) async {
    try {
      final formData = FormData();
      for (final file in files) {
        final multipart = await _multipartFromPlatformFile(file);
        if (multipart != null) {
          formData.files.add(MapEntry('files', multipart));
        }
      }
      final res = await _dio.post('/assignments/$assignmentId/attachments/', data: formData);
      if (res.data is List) {
        return List<dynamic>.from(res.data as List);
      }
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteAssignmentAttachment(String attachmentId) async {
    try {
      await _dio.delete('/assignment-attachments/$attachmentId/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> submitAssignment({
    required String assignmentId,
    required List<PlatformFile> files,
  }) async {
    try {
      final List<MultipartFile> multipartFiles = [];
      for (final file in files) {
        final multipart = await _multipartFromPlatformFile(file);
        if (multipart != null) {
          multipartFiles.add(multipart);
        }
      }
      
      final formData = FormData.fromMap({
        'files': multipartFiles,
      });

      final res = await _dio.post('/assignments/$assignmentId/submit/', data: formData);
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteSubmission(String assignmentId) async {
    try {
      await _dio.delete('/assignments/$assignmentId/submit/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getSubmissions(String assignmentId) async {
    try {
      final res = await _dio.get('/assignments/$assignmentId/submissions/');
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>?> getMySubmission(String assignmentId) async {
    try {
      final res = await _dio.get('/assignments/$assignmentId/my-submission/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> gradeSubmission({
    required String submissionId,
    required num pointsAwarded,
    String feedback = '',
    String status = 'GRADED',
    bool publish = true,
  }) async {
    try {
      final res = await _dio.post('/submissions/$submissionId/grade/', data: {
        'points_awarded': pointsAwarded,
        'feedback': feedback.trim(),
        'status': status,
        'publish': publish,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getResources(
    String classroomId, {
    String? type,
    String? category,
    String? parentId,
  }) async {
    try {
      final res = await _dio.get(
        '/classrooms/${_classroomPath(classroomId)}/resources/',
        queryParameters: {
          if (type != null && type.isNotEmpty) 'type': type,
          if (category != null && category.isNotEmpty) 'category': category,
          if (parentId != null && parentId.isNotEmpty) 'parent': parentId,
        },
      );
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> createLinkResource({
    required String classroomId,
    required String name,
    required String linkUrl,
  }) async {
    try {
      final res = await _dio.post('/classrooms/${_classroomPath(classroomId)}/resources/', data: FormData.fromMap({
        'name': name.trim(),
        'type': 'LINK',
        'link_url': linkUrl.trim(),
      }));
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> createFolderResource({
    required String classroomId,
    required String name,
    String? parentId,
    String? category,
  }) async {
    try {
      final res = await _dio.post('/classrooms/${_classroomPath(classroomId)}/resources/', data: FormData.fromMap({
        'name': name.trim(),
        'type': 'FOLDER',
        if (parentId != null && parentId.isNotEmpty) 'parent': int.parse(parentId),
        if (category != null && category.isNotEmpty) 'category': category,
      }));
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> uploadResource({
    required String classroomId,
    required String name,
    required PlatformFile file,
    String? category,
    String? parentId,
  }) async {
    try {
      final multipart = await _multipartFromPlatformFile(file);
      if (multipart == null) {
        throw ApiException('Could not read selected file.');
      }
      final res = await _dio.post('/classrooms/${_classroomPath(classroomId)}/resources/', data: FormData.fromMap({
        'name': name.trim().isEmpty ? file.name : name.trim(),
        'type': 'FILE',
        'file': multipart,
        if (category != null && category.isNotEmpty) 'category': category,
        if (parentId != null && parentId.isNotEmpty) 'parent': int.parse(parentId),
      }));
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteResource(String resourceId) async {
    try {
      await _dio.delete('/resources/$resourceId/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> getClassGradeStats(String classroomId) async {
    try {
      final res = await _dio.get('/classrooms/${_classroomPath(classroomId)}/grades/stats/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> getClassGradeDashboard(String classroomId) async {
    try {
      final res = await _dio.get('/classrooms/${_classroomPath(classroomId)}/grades/dashboard/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<int>> exportClassGradesCsv(String classroomId) async {
    try {
      final res = await _dio.get<List<int>>(
        '/classrooms/${_classroomPath(classroomId)}/grades/export/',
        options: Options(responseType: ResponseType.bytes),
      );
      return res.data ?? [];
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getClassroomGradeTrend(String classroomId) async {
    try {
      final res = await _dio.get('/classrooms/${_classroomPath(classroomId)}/grades/my-trend/');
      final data = res.data;
      if (data is Map && data['trend'] is List) {
        return List<dynamic>.from(data['trend'] as List);
      }
      return _unwrapList(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getMyGradeTrend() async {
    try {
      final res = await _dio.get('/users/me/grades/trend/');
      final data = res.data;
      if (data is Map && data['trend'] is List) {
        return List<dynamic>.from(data['trend'] as List);
      }
      return _unwrapList(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getNotifications() async {
    try {
      final res = await _dio.get('/notifications/');
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<int> getUnreadNotificationCount() async {
    try {
      final res = await _dio.get('/notifications/unread-count/');
      final data = Map<String, dynamic>.from(res.data as Map);
      return data['unread_count'] is int ? data['unread_count'] as int : 0;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> markNotificationRead(String notificationId) async {
    try {
      final res = await _dio.post('/notifications/$notificationId/read/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> searchUsers({String query = ''}) async {
    try {
      final res = await _dio.get('/users/search/', queryParameters: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
      });
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getCalendar({DateTime? start, DateTime? end}) async {
    try {
      final res = await _dio.get('/calendar/', queryParameters: {
        if (start != null) 'start': start.toIso8601String(),
        if (end != null) 'end': end.toIso8601String(),
      });
      final data = Map<String, dynamic>.from(res.data as Map);
      return _unwrapList(data['items']);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getEvents() async {
    try {
      final res = await _dio.get('/events/');
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> createEvent({
    required String title,
    required DateTime startAt,
    required DateTime endAt,
    String description = '',
    String eventType = 'CUSTOM',
    String? classroomId,
    String videoLink = '',
  }) async {
    try {
      final res = await _dio.post('/events/', data: {
        'title': title.trim(),
        'description': description.trim(),
        'start_at': startAt.toIso8601String(),
        'end_at': endAt.toIso8601String(),
        'event_type': eventType,
        if (classroomId != null && classroomId.isNotEmpty) 'classroom': int.parse(classroomId),
        if (videoLink.isNotEmpty) 'video_link': videoLink.trim(),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> registerOrganization({
    required String name,
    required String domain,
    String logoUrl = '',
  }) async {
    try {
      final res = await _dio.post('/organizations/register/', data: {
        'name': name.trim(),
        'domain': domain.trim().toLowerCase(),
        'logo_url': logoUrl.trim(),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> inviteOrganizationUser({
    required String email,
    required String role,
  }) async {
    try {
      final res = await _dio.post('/organizations/invite/', data: {
        'email': email.trim().toLowerCase(),
        'role': role,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getDepartments(String organizationId) async {
    try {
      final res = await _dio.get('/organizations/$organizationId/departments/');
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> createDepartment({
    required String organizationId,
    required String name,
  }) async {
    try {
      final res = await _dio.post('/organizations/$organizationId/departments/', data: {
        'name': name.trim(),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> updateDepartment({
    required String organizationId,
    required String departmentId,
    required String name,
  }) async {
    try {
      final res = await _dio.patch('/organizations/$organizationId/departments/$departmentId/', data: {
        'name': name.trim(),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteDepartment({
    required String organizationId,
    required String departmentId,
  }) async {
    try {
      await _dio.delete('/organizations/$organizationId/departments/$departmentId/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<dynamic>> getAcademicSessions(String organizationId) async {
    try {
      final res = await _dio.get('/organizations/$organizationId/academic-sessions/');
      return _unwrapList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> createAcademicSession({
    required String organizationId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final res = await _dio.post('/organizations/$organizationId/academic-sessions/', data: {
        'name': name.trim(),
        'start_date': _dateOnly(startDate),
        'end_date': _dateOnly(endDate),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> updateAcademicSession({
    required String organizationId,
    required String sessionId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final res = await _dio.patch('/organizations/$organizationId/academic-sessions/$sessionId/', data: {
        'name': name.trim(),
        'start_date': _dateOnly(startDate),
        'end_date': _dateOnly(endDate),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteAcademicSession({
    required String organizationId,
    required String sessionId,
  }) async {
    try {
      await _dio.delete('/organizations/$organizationId/academic-sessions/$sessionId/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  // --- Meetings API ---

  Future<Map<String, dynamic>> createMeeting({
    required String type,
    String? classroomId,
    String? organizationId,
  }) async {
    try {
      final res = await _dio.post('/meetings/', data: {
        'type': type,
        if (classroomId != null) 'classroom': int.parse(classroomId),
        if (organizationId != null) 'organization': int.parse(organizationId),
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> joinMeeting(int meetingId) async {
    try {
      final res = await _dio.post('/meetings/$meetingId/join/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> getMeeting(int meetingId) async {
    try {
      final res = await _dio.get('/meetings/$meetingId/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>?> getActiveMeeting(String classroomId) async {
    try {
      final res = await _dio.get(
        '/meetings/active_classroom_meeting/',
        queryParameters: {'classroom_id': classroomId},
      );
      if (res.statusCode == 204 || res.data == null) return null;
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> leaveMeeting(int meetingId) async {
    try {
      final res = await _dio.post('/meetings/$meetingId/leave/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> endMeeting(int meetingId) async {
    try {
      final res = await _dio.post('/meetings/$meetingId/end/');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> registerFCMToken(String token) async {
    try {
      final res = await _dio.post('/notifications/fcm-token/', data: {
        'registration_id': token,
        'device_type': 'android', // You can detect platform here
      });
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Map<String, dynamic> _saveTokensFromResponse(dynamic raw) {
    final data = Map<String, dynamic>.from(raw as Map);
    final access = data['access'] as String?;
    final refresh = data['refresh'] as String?;
    if (access != null && refresh != null) {
      DioClient.instance.saveTokens(access, refresh);
    }
    return data;
  }

  String _classroomPath(String classroomId) {
    final trimmed = classroomId.trim();
    if (trimmed.isEmpty || trimmed == 'null') {
      throw ApiException('Invalid class id.');
    }
    return trimmed;
  }

  List<dynamic> _unwrapList(dynamic data) {
    if (data is Map && data['results'] != null) {
      return List<dynamic>.from(data['results'] as List);
    }
    if (data is List) {
      return List<dynamic>.from(data);
    }
    return [];
  }

  Future<MultipartFile?> _multipartFromPlatformFile(PlatformFile file) async {
    if (file.bytes != null) {
      return MultipartFile.fromBytes(file.bytes!, filename: file.name);
    }
    if (file.path != null) {
      return MultipartFile.fromFile(file.path!, filename: file.name);
    }
    return null;
  }

  String _dateOnly(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  void _validatePassword(String password) {
    if (password.length < 8) {
      throw ApiException('Password must be at least 8 characters.');
    }
  }
}
