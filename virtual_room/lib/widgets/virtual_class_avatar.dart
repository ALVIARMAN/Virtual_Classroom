import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../screens/classroom/shared/services/classroom_file_service.dart';

class VirtualClassAvatar extends StatefulWidget {
  const VirtualClassAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.radius = 24,
    this.isGroup = false,
    this.loading = false,
    this.fileService = const ClassroomFileService(),
  });

  final String name;
  final String? imageUrl;
  final double radius;
  final bool isGroup;
  final bool loading;
  final ClassroomFileService fileService;

  @override
  State<VirtualClassAvatar> createState() => _VirtualClassAvatarState();
}

class _VirtualClassAvatarState extends State<VirtualClassAvatar> {
  Uint8List? _bytes;
  bool _loading = false;
  String? _lastUrl;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(VirtualClassAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.imageUrl != oldWidget.imageUrl) {
      _load();
    }
  }

  Future<void> _load() async {
    final url = widget.imageUrl?.trim();
    if (url == null || url.isEmpty) {
      if (mounted) setState(() => _bytes = null);
      return;
    }

    if (url == _lastUrl && _bytes != null) return;

    if (mounted) setState(() => _loading = true);
    try {
      // Add a small delay for avatar updates to let the server process
      if (_lastUrl != null && url != _lastUrl) {
        await Future.delayed(const Duration(milliseconds: 500));
      }

      final bytes = await widget.fileService.downloadBytes(url);
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _loading = false;
        _lastUrl = url;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bytes = null;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final showLoading = widget.loading || _loading;
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      backgroundImage: _bytes != null && !showLoading ? MemoryImage(_bytes!) : null,
      child: _bytes == null || showLoading
          ? (showLoading
              ? const CircularProgressIndicator(strokeWidth: 2)
              : _fallback(context))
          : null,
    );
  }

  Widget _fallback(BuildContext context) {
    if (widget.isGroup) {
      return Icon(Icons.group,
          size: widget.radius,
          color: Theme.of(context).colorScheme.onPrimaryContainer);
    }
    final initial = widget.name.trim().isNotEmpty ? widget.name.trim()[0].toUpperCase() : '?';
    return Text(
      initial,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: widget.radius * 0.8,
        color: Theme.of(context).colorScheme.onPrimaryContainer,
      ),
    );
  }
}
