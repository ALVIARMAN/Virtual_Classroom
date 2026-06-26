import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/virtual_class_theme.dart';
import 'core/network/dio_client.dart';
import 'core/network/websocket_service.dart';
import 'services/api_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: ClassroomApp()));
}

class ClassroomApp extends StatelessWidget {
  const ClassroomApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Virtual Room',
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
