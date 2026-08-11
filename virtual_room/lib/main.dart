import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:virtual_room/screens/home/main_screen.dart';

import 'core/style/virtual_class_theme.dart';
import 'core/network/dio_client.dart';
import 'core/network/websocket_service.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/background_service.dart';
import 'core/notifications/fcm_manager.dart';
import 'core/navigation/navigation_service.dart';
import 'core/config/firebase_options.dart';
import 'core/config/app_config.dart';
import 'services/api_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  // Initialize Firebase
  try {
    if (kIsWeb) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.web,
      );
    } else {
      await Firebase.initializeApp();
    }
  } catch (e) {
    debugPrint("Firebase initialization error: $e");
  }

  try {
    await NotificationService.instance.init();
  } catch (e) {
    debugPrint("NotificationService initialization error: $e");
  }
  
  if (!kIsWeb) {
    try {
      await initializeBackgroundService();
    } catch (e) {
      debugPrint("BackgroundService initialization error: $e");
    }
    
    try {
      await FCMManager.instance.init();
    } catch (e) {
      debugPrint("FCMManager initialization error: $e");
    }
  }
  
  runApp(const ProviderScope(child: ClassroomApp()));
}

class ClassroomApp extends StatelessWidget {
  const ClassroomApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Virtual Room',
      navigatorKey: NavigationService.instance.navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: VirtualClassTheme.lightTheme,
      darkTheme: VirtualClassTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const AuthGate(),
    );
  }
}

/// Restores session if JWT is stored; otherwise shows login.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _checking = true;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final hasToken = await DioClient.instance.hasSession();
    if (hasToken) {
      try {
        await ApiService().getMe();
        WebSocketService.instance.connect();
        
        // Sync FCM token upon session restore
        if (!kIsWeb) {
          FCMManager.instance.syncToken();
          FCMManager.instance.setupInteractions();
        }

        if (mounted) {
          setState(() {
            _loggedIn = true;
            _checking = false;
          });
        }
        return;
      } catch (_) {
        await DioClient.instance.clearTokens();
      }
    }
    if (mounted) {
      setState(() {
        _loggedIn = false;
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return _loggedIn ? const HomeScreen() : const LoginScreen();
  }
}
