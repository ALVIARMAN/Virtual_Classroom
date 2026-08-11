import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;

/// ======================================================
/// PRODUCTION SERVERS (RENDER)
/// ======================================================

const String renderHost = 'https://virtual-classroom-backend-ripw.onrender.com';

/// ======================================================
/// NGROK SERVERS (FOR DEV)
/// ======================================================

const String ngrokServer1 =
    'https://laborer-pulverize-resale.ngrok-free.dev';

const String ngrokServer2 =
    'https://phony-multiple-manned.ngrok-free.dev';

/// Switch this to renderHost for production
const String activeHost = renderHost;

/// ======================================================
/// API CONFIG
/// ======================================================

String get apiHost {
  if (activeHost.contains('ngrok') && activeHost.startsWith('http://')) {
    return activeHost.replaceFirst('http://', 'https://');
  }
  return activeHost;
}

String get apiBaseUrl => '$apiHost/api/v1';

String get wsStreamUrl {
  if (apiHost.startsWith('https://')) {
    return '${apiHost.replaceFirst('https://', 'wss://')}/ws/stream/';
  }

  return '${apiHost.replaceFirst('http://', 'ws://')}/ws/stream/';
}

/// ======================================================
/// ROBUST LIVEKIT CLOUD CONFIG (V2)
/// ======================================================

String get liveKitUrl {
  // LiveKit Cloud WSS URL (No more local tunnels needed!)
  return 'wss://virtualclassroom-h5abesn6.livekit.cloud';
}

/// ======================================================
/// SUPABASE AUTH CONFIG
/// ======================================================

const String supabaseUrl = 'https://brtxqiqjxexwbhtgwktk.supabase.co';
const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJydHhxaXFqeGV4d2JodGd3a3RrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODYzNzg3NjgsImV4cCI6MjEwMTk1NDc2OH0.mycOpBRipQC9Sb3GRhGJ96MCtBFl6Q4qnhq_9uFkXas';

/// Extra headers required by ngrok free tier
Map<String, String> get apiExtraHeaders {
  if (apiHost.contains('ngrok')) {
    return const {
      'ngrok-skip-browser-warning': 'any_value',
      'User-Agent': 'virtual_classroom_app',
    };
  }
  return const {};
}

const int apiTimeoutSeconds = 30;

/// ======================================================
/// LOCAL DEVELOPMENT (Optional)
/// ======================================================

String get localApiHost {
  if (kIsWeb) {
    return 'http://localhost:8000';
  }

  if (!kIsWeb && Platform.isAndroid) {
    return 'http://10.0.2.2:8000';
  }

  return 'http://127.0.0.1:8000';
}
