import 'package:flutter/material.dart';
import '../../../widgets/virtual_class_avatar.dart';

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
    return VirtualClassAvatar(
      name: name,
      imageUrl: imageUrl,
      radius: radius,
      isGroup: isGroup,
    );
  }
}
