import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/app_config.dart';
import '../notifications/notification_service.dart';
import 'dio_client.dart';

typedef WsEventHandler = void Function(Map<String, dynamic> event);
typedef TypedWsEventHandler = void Function(String event, Map<String, dynamic> payload);

class WebSocketService {
  WebSocketService._();

  static final WebSocketService instance = WebSocketService._();

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final _handlers = <WsEventHandler>[];
  final _typedHandlers = <String, List<TypedWsEventHandler>>{};
  Timer? _heartbeatTimer;
  bool _connecting = false;

  bool get isConnected => _channel != null;

  void addListener(WsEventHandler handler) => _handlers.add(handler);

  void removeListener(WsEventHandler handler) => _handlers.remove(handler);

  void addEventListener(String event, TypedWsEventHandler handler) {
    _typedHandlers.putIfAbsent(event, () => []).add(handler);
  }

  void removeEventListener(String event, TypedWsEventHandler handler) {
    _typedHandlers[event]?.remove(handler);
  }

  Future<void> connect() async {
    if (_connecting || _channel != null) return;
    _connecting = true;
    try {
      final token = await DioClient.instance.getAccessToken();
      if (token == null || token.isEmpty) return;

      await disconnect();
      final uri = Uri.parse(wsStreamUrl).replace(
        queryParameters: {
          'ngrok-skip-browser-warning': 'true',
          'token': token,
        },
      );
      _channel = WebSocketChannel.connect(uri);
      _subscription = _channel!.stream.listen(
        (data) {
          try {
            final event = jsonDecode(data as String) as Map<String, dynamic>;
            final eventName = event['event']?.toString();
            for (final handler in List<WsEventHandler>.from(_handlers)) {
              handler(event);
            }
            if (eventName != null) {
              if (eventName == 'notification') {
                final notificationData = event['notification'] as Map<String, dynamic>?;
                if (notificationData != null) {
                  NotificationService.instance.showNotification(
                    title: notificationData['title'] ?? 'New Notification',
                    body: notificationData['body'] ?? '',
                    payload: jsonEncode(notificationData),
                  );
                }
              }
              for (final handler
                  in List<TypedWsEventHandler>.from(_typedHandlers[eventName] ?? [])) {
                handler(eventName, event);
              }
            }
          } catch (_) {}
        },
        onDone: _scheduleReconnect,
        onError: (_) => _scheduleReconnect,
      );
      _heartbeatTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => send({'action': 'heartbeat'}),
      );
    } finally {
      _connecting = false;
    }
  }

  void _scheduleReconnect() {
    disconnect();
    Future.delayed(const Duration(seconds: 3), connect);
  }

  void send(Map<String, dynamic> payload) {
    if (_channel == null) return;
    _channel!.sink.add(jsonEncode(payload));
  }

  void sendMessage({
    required String conversationId,
    required String content,
  }) {
    send({
      'action': 'send_message',
      'conversation_id': int.tryParse(conversationId) ?? conversationId,
      'content': content,
      'type': 'TEXT',
    });
  }

  void sendTyping({
    required String conversationId,
    bool isTyping = true,
  }) {
    send({
      'action': 'typing_indicator',
      'conversation_id': int.tryParse(conversationId) ?? conversationId,
      'is_typing': isTyping,
    });
  }

  void markRead({
    required String conversationId,
    required String messageId,
  }) {
    send({
      'action': 'mark_read',
      'conversation_id': int.tryParse(conversationId) ?? conversationId,
      'message_id': int.tryParse(messageId) ?? messageId,
    });
  }

  void sendCallInvite({
    required String conversationId,
    required int meetingId,
    String? callerId,
    bool video = true,
  }) {
    send({
      'action': 'call_invite',
      'conversation_id': int.tryParse(conversationId) ?? conversationId,
      'meeting_id': meetingId,
      'caller_id': callerId,
      'video': video,
    });
  }

  void sendCallResponse({
    required String conversationId,
    required int meetingId,
    required bool accepted,
  }) {
    send({
      'action': 'call_response',
      'conversation_id': int.tryParse(conversationId) ?? conversationId,
      'meeting_id': meetingId,
      'accepted': accepted,
    });
  }

  Future<void> disconnect() async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    await _subscription?.cancel();
    _subscription = null;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }
}
