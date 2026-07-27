import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;

/// ======================================================
/// NGROK SERVERS
/// ======================================================

const String ngrokServer1 =
    'https://laborer-pulverize-resale.ngrok-free.dev';

const String ngrokServer2 =
    'https://phony-multiple-manned.ngrok-free.dev';

/// Change this line to switch servers
const String ngrokHost = ngrokServer2;

/// ======================================================
/// API CONFIG
/// ======================================================

String get apiHost {
  // Ensure ngrok always uses https to avoid redirects during CORS preflight
  if (ngrokHost.contains('ngrok') && ngrokHost.startsWith('http://')) {
    return ngrokHost.replaceFirst('http://', 'https://');
  }
  return ngrokHost;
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
