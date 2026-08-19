import 'package:flutter/material.dart';

class AppBarAction extends StatelessWidget {
  const AppBarAction({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(
        icon,
        color: color ?? Colors.white,
        size: 24,
      ),
      tooltip: tooltip,
    );
  }
}
