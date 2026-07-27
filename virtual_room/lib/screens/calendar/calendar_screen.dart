import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/style/virtual_class_theme.dart';
import '../../core/network/api_exception.dart';
import '../../models/app_models.dart';
import '../../widgets/header_gradient.dart';
import '../../widgets/app_bar_action.dart';
import '../../services/api_service.dart';
import '../../widgets/virtual_class_card.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final api = ApiService();
  List<CalendarItem> items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    try {
      final res = await api.getCalendar(
        start: now.subtract(const Duration(days: 30)),
        end: now.add(const Duration(days: 90)),
      );
      if (!mounted) return;
      setState(() {
        items = res
            .map((item) => CalendarItem.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      _showError(e);
    }
  }

  Future<void> _createEvent() async {
    final titleCtrl = TextEditingController();
    final descriptionCtrl = TextEditingController();
    final linkCtrl = TextEditingController();
    DateTime start = DateTime.now().add(const Duration(days: 1));
    DateTime end = start.add(const Duration(hours: 1));
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Event'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
                TextField(controller: descriptionCtrl, decoration: const InputDecoration(labelText: 'Description')),
                TextField(controller: linkCtrl, decoration: const InputDecoration(labelText: 'Video link')),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Start'),
                  subtitle: Text(_format(start)),
                  onTap: () async {
                    final picked = await _pickDate(start);
                    if (picked != null) setDialogState(() => start = picked);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('End'),
                  subtitle: Text(_format(end)),
                  onTap: () async {
                    final picked = await _pickDate(end);
                    if (picked != null) setDialogState(() => end = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create')),
          ],
        ),
      ),
    );
    if (saved != true) return;
    try {
      await api.createEvent(
        title: titleCtrl.text,
        description: descriptionCtrl.text,
        startAt: start,
        endAt: end,
        videoLink: linkCtrl.text,
      );
      await _load();
    } catch (e) {
      _showError(e);
    }
  }

  Future<DateTime?> _pickDate(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: initial,
    );
    if (date == null) return null;
    if (!mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    return DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? initial.hour,
      time?.minute ?? initial.minute,
    );
  }

  void _showError(Object error) {
    final message = error is ApiException ? error.message : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
        flexibleSpace: const HeaderGradient(),
        actions: [
          AppBarAction(
            onPressed: _load,
            icon: Icons.refresh,
            tooltip: 'Refresh',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 160),
                      child: Center(child: Text('No calendar items')),
                    ),
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: VirtualClassCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            item.type == 'assignment_deadline'
                                ? Icons.assignment_outlined
                                : Icons.event_outlined,
                          ),
                          title: Text(item.title),
                          subtitle: Text('${item.type} • ${_format(item.startAt)}'),
                        ),
                      ),
                    ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createEvent,
        icon: const Icon(Icons.add),
        label: const Text('Event'),
      ),
    );
  }
}

String _format(DateTime? date) {
  if (date == null) return 'No date';
  return DateFormat('MMM d, y h:mm a').format(date.toLocal());
}
