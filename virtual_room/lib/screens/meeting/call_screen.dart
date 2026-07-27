import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import '../../core/navigation/navigation_service.dart';
import '../../widgets/header_gradient.dart';
import '../../services/livekit_service.dart';

class CallScreen extends ConsumerStatefulWidget {
  final String roomUrl;
  final String token;
  final String roomName;
  final bool video;

  const CallScreen({
    super.key,
    required this.roomUrl,
    required this.token,
    required this.roomName,
    this.video = true,
  });

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final service = ref.read(liveKitProvider);
      // Only connect if not already in this room
      if (service.room == null || service.currentRoomName != widget.roomName) {
        service.connect(widget.roomUrl, widget.token, video: widget.video);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(liveKitProvider);

    // Auto-exit if the room was disconnected
    // We only pop if we HAD a room or were connecting, and now we are not.
    // Or if there's an error and we want to allow the user to see it before they manually close.
    if (service.room == null && !service.isConnecting && service.lastError == null && service.currentRoomName != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) {
          NavigationService.instance.goBack();
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Meeting: ${widget.roomName}'),
        flexibleSpace: const HeaderGradient(),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            // We just pop; we don't disconnect here so the call stays alive in background
            NavigationService.instance.goBack();
          },
        ),
      ),
      body: Builder(
        builder: (context) {
          if (service.isConnecting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (service.lastError != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(
                      'Connection Error:\n${service.lastError}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => ref.read(liveKitProvider).connect(widget.roomUrl, widget.token, video: widget.video),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (service.room == null) {
            return const Center(child: Text('Not connected'));
          }

          return Column(
            children: [
              Expanded(
                child: _buildParticipantGrid(service.room!),
              ),
              _buildControlBar(service),
            ],
          );
        },
      ),
    );
  }

  Widget _buildParticipantGrid(Room room) {
    final participants = [
      if (room.localParticipant != null) room.localParticipant!,
      ...room.remoteParticipants.values,
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: participants.length,
      itemBuilder: (context, index) {
        return _ParticipantTile(participant: participants[index]);
      },
    );
  }

  Widget _buildControlBar(LiveKitService service) {
    final lp = service.room?.localParticipant;
    if (lp == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      color: Colors.black87,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: Icon(
              lp.isMicrophoneEnabled() ? Icons.mic : Icons.mic_off,
              color: Colors.white,
            ),
            onPressed: () => service.toggleMicrophone(),
          ),
          IconButton(
            icon: Icon(
              lp.isCameraEnabled() ? Icons.videocam : Icons.videocam_off,
              color: Colors.white,
            ),
            onPressed: () => service.toggleCamera(),
          ),
          IconButton(
            icon: const Icon(Icons.screen_share, color: Colors.white),
            onPressed: () => service.toggleScreenShare(),
          ),
          FloatingActionButton(
            backgroundColor: Colors.red,
            child: const Icon(Icons.call_end),
            onPressed: () {
              service.disconnect(); // This actually ends the session
              NavigationService.instance.goBack();
            },
          ),
        ],
      ),
    );
  }
}

class _ParticipantTile extends StatelessWidget {
  final dynamic participant;

  const _ParticipantTile({required this.participant});

  @override
  Widget build(BuildContext context) {
    final List<dynamic> publications = participant.videoTrackPublications;
    final videoTracks = publications
        .where((pub) => pub.track != null && pub.track is VideoTrack)
        .map((pub) => pub.track as VideoTrack)
        .toList();

    return Container(
      color: Colors.grey[900],
      child: Stack(
        children: [
          if (videoTracks.isNotEmpty)
            VideoTrackRenderer(videoTracks.first)
          else
            const Center(
              child: Icon(Icons.person, size: 64, color: Colors.white54),
            ),
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              color: Colors.black54,
              child: Text(
                participant.name ?? participant.identity,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
