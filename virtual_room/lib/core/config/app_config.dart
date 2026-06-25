import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:io' show Platform;

/// Resolve API host per platform (Django default: port 8000).
/*
String get apiHost {
  if (kIsWeb) {
    return 'http://localhost:8000';
  }
  if (!kIsWeb && Platform.isAndroid) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://127.0.0.1:8000';
}

String get apiBaseUrl => '$apiHost/api/v1';

String get wsStreamUrl {
  final wsHost = apiHost.replaceFirst('http://', 'ws://');
  return '$wsHost/ws/stream/';
}

const int apiTimeoutSeconds = 30;
*/
///

import 'package:flutter/foundation.dart' show kIsWeb;

/// Ngrok tunnel URL — update when you restart `ngrok http 8000`.
const String ngrokHost = 'https://phony-multiple-manned.ngrok-free.dev';

String get apiHost {
  return ngrokHost;
}

/// Required for ngrok free tier; without it Flutter Web GETs get an HTML
/// interstitial with no CORS headers and Dio reports a connection error.
Map<String, String> get apiExtraHeaders {
  if (apiHost.contains('ngrok')) {
    return const {'ngrok-skip-browser-warning': 'true'};
  }
  return const {};
}

String get apiBaseUrl => '$apiHost/api/v1';

String get wsStreamUrl {
  return apiHost.replaceFirst('https://', 'wss://') + '/ws/stream/';
}

const int apiTimeoutSeconds = 30;
