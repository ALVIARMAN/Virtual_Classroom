import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/app_config.dart';
import '../network/dio_client.dart';
import 'notification_service.dart';

Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      isForegroundMode: false, // Changed to false to reduce performance impact and "sticky" notification
      notificationChannelId: 'virtual_classroom_notifications',
      initialNotificationTitle: 'Virtual Classroom',
      initialNotificationContent: 'Ready for notifications',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: true,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );

  service.startService();
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });

    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  // Background WebSocket logic
  _startBackgroundWebSocket(service);
}

void _startBackgroundWebSocket(ServiceInstance service) async {
  WebSocketChannel? channel;
  StreamSubscription? subscription;
  Timer? reconnectTimer;

  void connect() async {
    try {
      final token = await DioClient.instance.getAccessToken();
      if (token == null || token.isEmpty) return;

      final uri = Uri.parse('$wsStreamUrl?token=$token');
      channel = WebSocketChannel.connect(uri);

      subscription = channel!.stream.listen(
        (data) {
          try {
            final event = jsonDecode(data as String) as Map<String, dynamic>;
            if (event['event'] == 'notification') {
              final notificationData = event['notification'] as Map<String, dynamic>?;
              if (notificationData != null) {
                NotificationService.instance.showNotification(
                  title: notificationData['title'] ?? 'New Notification',
                  body: notificationData['body'] ?? '',
                  payload: jsonEncode(notificationData),
                );
              }
            }
          } catch (_) {}
        },
        onDone: () {
          reconnectTimer?.cancel();
          reconnectTimer = Timer(const Duration(seconds: 10), connect);
        },
        onError: (_) {
          reconnectTimer?.cancel();
          reconnectTimer = Timer(const Duration(seconds: 10), connect);
        },
      );
    } catch (_) {
      reconnectTimer?.cancel();
      reconnectTimer = Timer(const Duration(seconds: 10), connect);
    }
  }

  connect();
}
