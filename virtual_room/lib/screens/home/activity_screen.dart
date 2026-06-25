import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../core/network/websocket_service.dart';
import '../../models/app_models.dart';
import '../../services/api_service.dart';
import '../classroom/class_detail_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final api = ApiService();
  List<AppNotification> notifications = [];
  int unreadCount = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    WebSocketService.instance.addEventListener('notification', _onNotification);
    _load();
  }

  @override
  void dispose() {
    WebSocketService.instance.removeEventListener('notification', _onNotification);
    super.dispose();
  }

  void _onNotification(String event, Map<String, dynamic> payload) {
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        api.getNotifications(),
        api.getUnreadNotificationCount(),
      ]);
      if (!mounted) return;
      setState(() {
        notifications = (results[0] as List)
            .map((item) => AppNotification.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
        unreadCount = results[1] as int;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      _showError(e);
    }
  }

  Future<void> _open(AppNotification notification) async {
    try {
      if (!notification.isRead) {
        await api.markNotificationRead(notification.id);
      }
      if (!mounted) return;
      final classId = _classIdFromLink(notification.relativeLink);
      if (classId != null) {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ClassDetailScreen(classId: classId)),
        );
      }
      await _load();
    } catch (e) {
      _showError(e);
    }
  }

  String? _classIdFromLink(String link) {
    final match = RegExp(r'class(?:rooms)?/(\d+)').firstMatch(link);
    return match?.group(1);
  }

  void _showError(Object error) {
    final message = error is ApiException ? error.message : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(unreadCount > 0 ? 'Activity ($unreadCount)' : 'Activity'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: notifications.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 180),
                        Icon(Icons.notifications_outlined, size: 72),
                        SizedBox(height: 16),
                        Center(child: Text('No activity yet')),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: notifications.length,
                      itemBuilder: (context, index) {
                        final notification = notifications[index];
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              notification.isRead
                                  ? Icons.notifications_none
                                  : Icons.notifications_active,
                              color: notification.isRead
                                  ? null
                                  : Theme.of(context).colorScheme.primary,
                            ),
                            title: Text(notification.title),
                            subtitle: Text(
                              [
                                notification.body,
                                if (notification.createdAt != null)
                                  DateFormat('MMM d, h:mm a')
                                      .format(notification.createdAt!.toLocal()),
                              ].join('\n'),
                            ),
                            isThreeLine: true,
                            onTap: () => _open(notification),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
