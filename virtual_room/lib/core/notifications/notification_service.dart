import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import '../navigation/navigation_service.dart';
import '../../screens/meeting/incoming_call_screen.dart';
import '../../screens/meeting/call_screen.dart';
import '../../services/api_service.dart';
import '../network/websocket_service.dart';
import '../../core/config/app_config.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    // Create the channel explicitly for Android to prevent crashes when starting foreground services
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'virtual_classroom_notifications_v2',
      'Virtual Classroom Notifications',
      description: 'General notifications for Virtual Classroom events',
      importance: Importance.max,
      playSound: true,
    );

    const AndroidNotificationChannel callChannel = AndroidNotificationChannel(
      'call_notifications_v2',
      'Calls',
      description: 'Incoming call notifications',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(callChannel);

    await _notificationsPlugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
      onDidReceiveBackgroundNotificationResponse: _onBackgroundNotificationTapped,
    );

    _initialized = true;
  }

  static void _onBackgroundNotificationTapped(NotificationResponse response) {
    print("Background notification action: ${response.actionId}");
    // Handle accept/decline logic if possible or just open app
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Handle navigation if payload is present
    print("Notification tapped: ${response.payload}, actionId: ${response.actionId}");
    if (response.payload != null) {
      try {
        final data = jsonDecode(response.payload!);
        final event = data['event'];
        if (event == 'call_invite') {
          if (response.actionId == 'accept') {
            _handleAcceptCall(data);
          } else if (response.actionId == 'decline') {
            _handleDeclineCall(data);
          } else {
            NavigationService.instance.navigateTo(IncomingCallScreen(payload: data));
          }
        }
      } catch (e) {
        print("Error handling notification tap: $e");
      }
    }
  }

  Future<void> _handleAcceptCall(Map<String, dynamic> data) async {
    final meetingId = data['meeting_id'];
    final conversationId = data['conversation_id'];
    final isVideo = data['video'] != false;

    WebSocketService.instance.sendCallResponse(
      conversationId: conversationId.toString(),
      meetingId: meetingId,
      accepted: true,
    );

    try {
      final meetingData = await ApiService().getMeeting(meetingId);
      NavigationService.instance.navigateTo(
        CallScreen(
          roomUrl: liveKitUrl,
          token: meetingData['token'],
          roomName: meetingData['room_name'],
          video: isVideo,
          meetingId: meetingData['id'],
          isTeacher: false,
        ),
      );
    } catch (e) {
      print("Error joining meeting from notification: $e");
    }
  }

  void _handleDeclineCall(Map<String, dynamic> data) {
    final meetingId = data['meeting_id'];
    final conversationId = data['conversation_id'];

    WebSocketService.instance.sendCallResponse(
      conversationId: conversationId.toString(),
      meetingId: meetingId,
      accepted: false,
    );
  }

  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
    bool isCall = false,
  }) async {
    print("Showing notification: $title, isCall: $isCall");
    if (!_initialized) {
      print("NotificationService not initialized, initializing now...");
      await init();
    }

    if (!isCall) {
      await _playSound();
    }

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      isCall ? 'call_notifications_v2' : 'virtual_classroom_notifications_v2',
      isCall ? 'Calls' : 'Virtual Classroom Notifications',
      channelDescription: isCall ? 'Incoming call notifications' : 'General notifications for Virtual Classroom events',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: isCall,
      category: isCall ? AndroidNotificationCategory.call : null,
      ongoing: isCall,
      ticker: 'ticker',
      icon: '@mipmap/ic_launcher',
      actions: isCall
          ? [
              const AndroidNotificationAction(
                'accept',
                'Accept',
                titleColor: Colors.green,
                showsUserInterface: true,
              ),
              const AndroidNotificationAction(
                'decline',
                'Decline',
                titleColor: Colors.red,
                showsUserInterface: true,
              ),
            ]
          : null,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      categoryIdentifier: 'CALL_CATEGORY',
    );

    final NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  Future<void> _playSound() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/notification.mp3'));
    } catch (e) {
      print("Error playing sound: $e");
    }
  }
}
