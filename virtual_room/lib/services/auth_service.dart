import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:virtual_room/core/network/dio_client.dart';
import 'package:virtual_room/core/network/websocket_service.dart';
import 'package:virtual_room/services/api_service.dart';
import 'package:virtual_room/core/notifications/fcm_manager.dart';

class AuthService {
  final _supabase = Supabase.instance.client;

  Future<bool> signInWithGoogle() async {
    try {
      // 1. Trigger Supabase OAuth flow
      final response = await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : 'com.alvi.virtualroom://login-callback',
      );

      return response;
    } catch (e) {
      debugPrint('Supabase Google Sign-In Error: $e');
      return false;
    }
  }

  Future<void> handleAuthCallback(String accessToken) async {
    try {
      // 2. Send Supabase access token to Django backend (removed extra /accounts prefix)
      final response = await DioClient.instance.dio.post(
        '/auth/google-supabase/',
        data: {'access_token': accessToken},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        
        // 3. Save Django tokens
        await DioClient.instance.saveTokens(
          data['access'],
          data['refresh'],
        );

        // 4. Initialize services
        await ApiService().getMe();
        WebSocketService.instance.connect();
        
        if (!kIsWeb) {
          FCMManager.instance.syncToken();
          FCMManager.instance.setupInteractions();
        }
      }
    } catch (e) {
      debugPrint('Django Auth Callback Error: $e');
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
    await DioClient.instance.clearTokens();
    WebSocketService.instance.disconnect();
  }
}
