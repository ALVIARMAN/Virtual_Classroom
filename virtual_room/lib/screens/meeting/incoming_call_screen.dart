import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/websocket_service.dart';
import '../../core/navigation/navigation_service.dart';
import '../../services/api_service.dart';
import 'package:virtual_room/core/config/app_config.dart';
import 'call_screen.dart';

class IncomingCallScreen extends ConsumerWidget {
  final Map<String, dynamic> payload;

  const IncomingCallScreen({super.key, required this.payload});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    debugPrint("IncomingCallScreen Payload: $payload");
    final callerName = payload['caller_name'] ?? 'Someone';
    final meetingId = payload['meeting_id'];
    final conversationId = payload['conversation_id'];
    final isVideo = payload['video'] != false; // Support video flag from invite

    return Scaffold(
      backgroundColor: Colors.blueGrey[900],
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(
            radius: 50,
            child: Icon(Icons.person, size: 50),
          ),
          const SizedBox(height: 20),
          Text(
            callerName,
            style: const TextStyle(fontSize: 24, color: Colors.white),
          ),
          Text(
            isVideo ? 'Incoming video call...' : 'Incoming audio call...',
            style: const TextStyle(color: Colors.white70),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _CallActionBtn(
                icon: Icons.call_end,
                color: Colors.red,
                label: 'Decline',
                onPressed: () {
                  WebSocketService.instance.sendCallResponse(
                    conversationId: conversationId.toString(),
                    meetingId: meetingId,
                    accepted: false,
                  );
                  NavigationService.instance.goBack();
                },
              ),
              _CallActionBtn(
                icon: isVideo ? Icons.videocam : Icons.call,
                color: Colors.green,
                label: 'Accept',
                onPressed: () async {
                  if (meetingId == null || conversationId == null) {
                    debugPrint("Cannot accept call: missing data. Meeting: $meetingId, Conv: $conversationId");
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Error: Incomplete call data.")),
                    );
                    return;
                  }

                  WebSocketService.instance.sendCallResponse(
                    conversationId: conversationId.toString(),
                    meetingId: meetingId is String ? int.parse(meetingId) : meetingId,
                    accepted: true,
                  );
                  
                  // Join meeting via API to get token
                  try {
                    final meetingData = await ApiService().getMeeting(meetingId);

                    NavigationService.instance.pushReplacement(
                      CallScreen(
                        roomUrl: liveKitUrl,
                        token: meetingData['token'],
                        roomName: meetingData['room_name'],
                        video: isVideo,
                        meetingId: meetingData['id'],
                        isTeacher: false, // Receiver is not the creator
                      ),
                    );
                  } catch (e) {
                    debugPrint("Error accepting call: $e");
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Failed to join call: $e")),
                      );
                    }
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }
}

class _CallActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onPressed;

  const _CallActionBtn({
    required this.icon,
    required this.color,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FloatingActionButton(
          heroTag: label,
          backgroundColor: color,
          onPressed: onPressed,
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white)),
      ],
    );
  }
}
