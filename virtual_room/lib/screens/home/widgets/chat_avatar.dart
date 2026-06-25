import 'package:flutter/material.dart';

class ChatAvatar extends StatelessWidget {
  const ChatAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.radius = 24,
    this.isGroup = false,
  });

  final String name;
  final String? imageUrl;
  final double radius;
  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = imageUrl?.trim();
    if (trimmedUrl != null && trimmedUrl.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: NetworkImage(trimmedUrl),
        onBackgroundImageError: (_, __) {},
        child: trimmedUrl.isEmpty ? _fallback(context) : null,
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      child: _fallback(context),
    );
  }

  Widget _fallback(BuildContext context) {
    if (isGroup) {
      return Icon(Icons.group, size: radius, color: Theme.of(context).colorScheme.onPrimaryContainer);
    }
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    return Text(
      initial,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onPrimaryContainer,
      ),
    );
  }
}
