import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../models/chat_models.dart';

class ChatRepository {
  final Dio _dio = DioClient.instance.dio;

  Future<List<Conversation>> getConversations() async {
    try {
      final res = await _dio.get('/chat/conversations/');
      final list = _unwrapList(res.data);
      return list.map((item) => Conversation.fromJson(Map<String, dynamic>.from(item as Map))).toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Conversation> createConversation({
    required String type,
    String name = '',
    List<int> participantIds = const [],
  }) async {
    try {
      final res = await _dio.post('/chat/conversations/', data: {
        'type': type,
        'name': name.trim(),
        'participant_ids': participantIds,
      });
      return Conversation.fromJson(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<ChatMessage>> getMessages(String conversationId) async {
    try {
      final res = await _dio.get('/chat/conversations/$conversationId/messages/');
      final list = _unwrapList(res.data);
      return list.map((item) => ChatMessage.fromJson(Map<String, dynamic>.from(item as Map))).toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String content,
    PlatformFile? file,
  }) async {
    try {
      final trimmed = content.trim();
      if (file != null) {
        final multipart = await _multipartFromPlatformFile(file);
        if (multipart == null) {
          throw ApiException('Could not read selected file.');
        }
        final res = await _dio.post(
          '/chat/conversations/$conversationId/messages/',
          data: FormData.fromMap({
            if (trimmed.isNotEmpty) 'content': trimmed,
            'file': multipart,
          }),
        );
        return ChatMessage.fromJson(Map<String, dynamic>.from(res.data as Map));
      }

      final res = await _dio.post('/chat/conversations/$conversationId/messages/', data: {
        'content': trimmed,
        'type': 'TEXT',
      });
      return ChatMessage.fromJson(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ChatMessage> editMessage(String messageId, String newContent) async {
    try {
      final res = await _dio.patch('/chat/messages/$messageId/', data: {
        'content': newContent.trim(),
      });
      return ChatMessage.fromJson(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteMessage(String messageId) async {
    try {
      await _dio.delete('/chat/messages/$messageId/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Conversation> renameConversation(String id, String newName) async {
    try {
      final res = await _dio.patch('/chat/conversations/$id/', data: {
        'name': newName.trim(),
      });
      return Conversation.fromJson(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteConversation(String id) async {
    try {
      await _dio.delete('/chat/conversations/$id/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Conversation> addMembers(String id, List<int> participantIds) async {
    try {
      final res = await _dio.post('/chat/conversations/$id/members/', data: {
        'participant_ids': participantIds,
      });
      return Conversation.fromJson(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> removeMember(String id, String userId) async {
    try {
      await _dio.delete('/chat/conversations/$id/members/$userId/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> leaveConversation(String id) async {
    try {
      await _dio.delete('/chat/conversations/$id/members/');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ChatMessage> toggleReaction(String messageId, String emoji) async {
    try {
      final res = await _dio.post('/chat/messages/$messageId/react/', data: {
        'emoji': emoji,
      });
      return ChatMessage.fromJson(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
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
}
