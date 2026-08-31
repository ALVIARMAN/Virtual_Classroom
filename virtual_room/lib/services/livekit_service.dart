import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:permission_handler/permission_handler.dart';

class LiveKitService extends ChangeNotifier {
  Room? _room;
  EventsListener<RoomEvent>? _listener;
  bool _isConnecting = false;
  String? _lastError;

  // Metadata for navigation persistence
  String? _currentRoomName;
  String? _currentToken;
  bool _currentIsVideo = true;

  Room? get room => _room;
  bool get isConnecting => _isConnecting;
  String? get lastError => _lastError;
  String? get currentRoomName => _currentRoomName;
  String? get currentToken => _currentToken;
  bool get currentIsVideo => _currentIsVideo;

  Future<void> connect(String url, String token, {bool video = true}) async {
    if (_room != null) {
      await disconnect();
    }

    _isConnecting = true;
    _lastError = null;
    _currentToken = token;
    _currentIsVideo = video;
    notifyListeners();

    try {
      if (!kIsWeb) {
        final permissions = [Permission.microphone];
        if (video) permissions.add(Permission.camera);
        final statuses = await permissions.request();
        if (statuses[Permission.microphone] != PermissionStatus.granted) {
          throw Exception("Microphone permission denied.");
        }
      }

      _room = Room(
        roomOptions: const RoomOptions(
          adaptiveStream: true,
          dynacast: true,
          defaultVideoPublishOptions: VideoPublishOptions(simulcast: true),
          defaultAudioCaptureOptions: AudioCaptureOptions(
            echoCancellation: true,
            noiseSuppression: true,
            autoGainControl: true,
          ),
        ),
      );

      _listener = _room!.createListener();
      _setupRoomListeners();

      await _room!.connect(url, token);
      _currentRoomName = _room!.name;

      // Engage hardware AEC and speakerphone for video calls
      if (!kIsWeb) {
        await Hardware.instance.setSpeakerphoneOn(true);
      }

      await _room!.localParticipant?.setMicrophoneEnabled(true);
      await _room!.localParticipant?.setCameraEnabled(video);

      _isConnecting = false;
      notifyListeners();
    } catch (e) {
      _isConnecting = false;
      _room = null;
      _currentRoomName = null;
      _lastError = "Connection Failed: $e";
      notifyListeners();
      debugPrint('LiveKit Cloud error: $e');
    }
  }

  void _setupRoomListeners() {
    if (_listener == null) return;

    _listener!
      ..on<RoomDisconnectedEvent>((event) {
        debugPrint('Room disconnected: ${event.reason}');
        _cleanup();
      })
      ..on<ParticipantConnectedEvent>((event) => notifyListeners())
      ..on<ParticipantDisconnectedEvent>((event) {
        debugPrint('Participant disconnected: ${event.participant.identity}');
        // In 1:1 calls, if the other person leaves, we close the room for ourselves too
        if (_room != null && _room!.remoteParticipants.isEmpty) {
          debugPrint('Last remote participant left, ending call...');
          disconnect();
        } else {
          notifyListeners();
        }
      })
      ..on<TrackPublishedEvent>((event) => notifyListeners())
      ..on<TrackUnpublishedEvent>((event) => notifyListeners())
      ..on<TrackSubscribedEvent>((event) => notifyListeners())
      ..on<TrackUnsubscribedEvent>((event) => notifyListeners())
      ..on<TrackMutedEvent>((event) => notifyListeners())
      ..on<TrackUnmutedEvent>((event) => notifyListeners());
  }

  void _cleanup() {
    _room = null;
    _listener = null;
    _currentRoomName = null;
    _currentToken = null;
    _isConnecting = false;
    notifyListeners();
  }

  Future<void> disconnect() async {
    try {
      await _room?.disconnect();
    } catch (e) {
      debugPrint('Error during disconnect: $e');
    } finally {
      _cleanup();
    }
  }

  Future<void> toggleCamera() async {
    if (_room?.localParticipant != null) {
      final enabled = _room!.localParticipant!.isCameraEnabled();
      await _room!.localParticipant!.setCameraEnabled(!enabled);
      notifyListeners();
    }
  }

  Future<void> toggleMicrophone() async {
    if (_room?.localParticipant != null) {
      final enabled = _room!.localParticipant!.isMicrophoneEnabled();
      await _room!.localParticipant!.setMicrophoneEnabled(!enabled);
      notifyListeners();
    }
  }

  Future<void> toggleScreenShare() async {
    if (_room?.localParticipant != null) {
      try {
        final enabled = _room!.localParticipant!.isScreenShareEnabled();
        await _room!.localParticipant!.setScreenShareEnabled(!enabled);
        notifyListeners();
      } catch (e) {
        debugPrint('Error toggling screen share: $e');
      }
    }
  }
}

final liveKitProvider = ChangeNotifierProvider<LiveKitService>((ref) {
  return LiveKitService();
});
