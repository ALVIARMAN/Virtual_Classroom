import 'package:flutter/material.dart';
import '../core/style/virtual_class_theme.dart';

class HeaderGradient extends StatelessWidget {
  const HeaderGradient({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: VirtualClassTheme.headerGradient,
      ),
    );
  }
}
