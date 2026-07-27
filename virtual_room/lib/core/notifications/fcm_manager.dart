import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../screens/meeting/incoming_call_screen.dart';
import '../navigation/navigation_service.dart';
import '../../services/api_service.dart';
import 'notification_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  
  // Ensure NotificationService is ready
  await NotificationService.instance.init();

  print("Handling a background message: ${message.messageId}");
  
  if (message.data.isNotEmpty) {
     final event = message.data['event'];
     if (event == 'call_invite') {
       NotificationService.instance.showNotification(
         title: "Incoming Call",
         body: "${message.data['caller_name']} is calling...",
         payload: jsonEncode(message.data),
         isCall: true,
       );
     }
  }
}

class FCMManager {
  FCMManager._();
  static final FCMManager instance = FCMManager._();

  FirebaseMessaging messaging = FirebaseMessaging.instance;

  Future<void> init() async {
    // Request permissions for Android 13+
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await Permission.notification.request();
    }

    // Request permissions (iOS/Web)
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    print('User permission status: ${settings.authorizationStatus}');

    // Set background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Sync token
    await syncToken();
  }

  Future<void> setupInteractions() async {
    // Foreground listener
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      debugPrint('FCM Foreground Message received: ${message.messageId}');
      debugPrint('Message data: ${message.data}');

      if (message.notification != null) {
        await NotificationService.instance.showNotification(
          title: message.notification!.title ?? 'New Notification',
          body: message.notification!.body ?? '',
          payload: jsonEncode(message.data),
        );
      } else if (message.data.isNotEmpty) {
        final event = message.data['event'];
        NotificationService.instance.showNotification(
          title: event == 'call_invite' ? "Incoming Call" : "New Update",
          body: event == 'call_invite' ? "${message.data['caller_name']} is calling..." : "",
          payload: jsonEncode(message.data),
          isCall: event == 'call_invite',
        );
      }
    });

    // Handle interaction when app is opened from notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('A new onMessageOpenedApp event was published!');
      _handleMessageTap(message.data);
    });

    // Check if app was opened from a terminated state
    RemoteMessage? initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageTap(initialMessage.data);
    }
  }

  Future<void> syncToken() async {
    try {
      String? token = await messaging.getToken();
      if (token != null) {
        print("FCM Token: $token");
        await ApiService().registerFCMToken(token);
      }
    } catch (e) {
      print("Error syncing FCM token: $e");
    }
  }

  void _handleMessageTap(Map<String, dynamic> data) {
    debugPrint("Notification tapped with data: $data");
    final event = data['event'];
    if (event == 'call_invite') {
      NavigationService.instance.navigateTo(IncomingCallScreen(payload: data));
    }
  }
}
