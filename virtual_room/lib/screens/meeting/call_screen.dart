import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import '../../core/navigation/navigation_service.dart';
import '../../widgets/header_gradient.dart';
import '../../services/livekit_service.dart';
import '../../services/api_service.dart';

class CallScreen extends ConsumerStatefulWidget {
  final String roomUrl;
  final String token;
  final String roomName;
  final bool video;
  final int? meetingId;
  final bool isTeacher;

  const CallScreen({
    super.key,
    required this.roomUrl,
    required this.token,
    required this.roomName,
    this.video = true,
    this.meetingId,
    this.isTeacher = false,
  });

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  bool _isSwapped = false;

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
                child: _buildCallLayout(service.room!),
              ),
              _buildControlBar(service),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCallLayout(Room room) {
    final List<Participant> participants = [
      if (room.localParticipant != null) room.localParticipant!,
      ...room.remoteParticipants.values,
    ];

    // Find if anyone is sharing their screen
    Participant? screenShareParticipant;
    VideoTrack? screenShareTrack;

    for (var p in participants) {
      final pub = p.videoTrackPublications
          .where((pub) => pub.isScreenShare && pub.track != null)
          .firstOrNull;
          
      if (pub != null && pub.track is VideoTrack) {
        screenShareParticipant = p;
        screenShareTrack = pub.track as VideoTrack;
        break;
      }
    }

    if (screenShareTrack != null) {
      return _buildScreenShareLayout(room, screenShareParticipant, screenShareTrack);
    }

    final remoteParticipants = room.remoteParticipants.values.toList();
    final totalParticipants = (room.localParticipant != null ? 1 : 0) + remoteParticipants.length;

    if (totalParticipants == 2 && room.localParticipant != null && remoteParticipants.length == 1) {
      // 1:1 Call - Use PiP Layout
      return _buildPiPLayout(room.localParticipant!, remoteParticipants.first);
    } else {
      // Group Call or Single user - Use Grid Layout
      return _buildGridLayout(room);
    }
  }

  Widget _buildPiPLayout(LocalParticipant local, RemoteParticipant remote) {
    final mainParticipant = _isSwapped ? local : remote;
    final pipParticipant = _isSwapped ? remote : local;

    return Stack(
      children: [
        // Full Screen Participant
        Positioned.fill(
          child: _ParticipantTile(participant: mainParticipant, isPiP: false),
        ),
        // Small Floating Participant
        Positioned(
          top: 16,
          right: 16,
          child: Container(
            width: 120,
            height: 160,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  _ParticipantTile(participant: pipParticipant, isPiP: true),
                  // Swap Button
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Material(
                      color: Colors.black45,
                      shape: const CircleBorder(),
                      child: IconButton(
                        icon: const Icon(Icons.swap_horiz, color: Colors.white, size: 18),
                        onPressed: () => setState(() => _isSwapped = !_isSwapped),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScreenShareLayout(Room room, dynamic participant, VideoTrack track) {
    return Column(
      children: [
        // The Screen Share
        Expanded(
          flex: 3,
          child: Container(
            color: Colors.black,
            child: Stack(
              children: [
                Positioned.fill(
                  child: VideoTrackRenderer(track, fit: VideoViewFit.contain),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${participant is LocalParticipant ? 'You are' : (participant.name ?? participant.identity)} sharing screen',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // The participants list at the bottom
        Container(
          height: 120,
          color: Colors.black87,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              if (room.localParticipant != null)
                SizedBox(width: 100, child: _ParticipantTile(participant: room.localParticipant!, isPiP: true)),
              ...room.remoteParticipants.values.map(
                (p) => SizedBox(width: 100, child: _ParticipantTile(participant: p, isPiP: true)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGridLayout(Room room) {
    final participants = [
      if (room.localParticipant != null) room.localParticipant!,
      ...room.remoteParticipants.values,
    ];

    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 600 ? 3 : 2;

    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.0, // Force square tiles for better consistency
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
          if (widget.isTeacher && widget.meetingId != null)
            IconButton(
              icon: const Icon(Icons.stop_circle_outlined, color: Colors.orange),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('End Meeting?'),
                    content: const Text('This will end the meeting for everyone.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('End')),
                    ],
                  ),
                );
                if (confirm == true) {
                  try {
                    await ApiService().endMeeting(widget.meetingId!);
                    service.disconnect();
                    if (mounted) NavigationService.instance.goBack();
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                    }
                  }
                }
              },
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
  final bool isPiP;

  const _ParticipantTile({
    required this.participant,
    this.isPiP = false,
  });

  @override
  Widget build(BuildContext context) {
    final List<dynamic> publications = (participant as Participant).videoTrackPublications;
    final videoTracks = publications
        .where((pub) => pub.track != null && pub.track is VideoTrack && pub.source == TrackSource.camera)
        .map((pub) => pub.track as VideoTrack)
        .toList();

    return Container(
      color: Colors.grey[900],
      child: Stack(
        children: [
          if (videoTracks.isNotEmpty)
            Positioned.fill(
              child: VideoTrackRenderer(
                videoTracks.first,
                fit: VideoViewFit.cover,
              ),
            )
          else
            Center(
              child: Icon(
                Icons.person,
                size: isPiP ? 32 : 64,
                color: Colors.white54,
              ),
            ),
          Positioned(
            bottom: isPiP ? 4 : 8,
            left: isPiP ? 4 : 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                participant is LocalParticipant ? 'You' : (participant.name ?? participant.identity),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isPiP ? 10 : 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
