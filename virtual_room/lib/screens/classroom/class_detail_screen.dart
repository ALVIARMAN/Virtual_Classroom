import 'package:flutter/material.dart';

import 'shell/class_detail_shell.dart';

/// Entry point for classroom detail — delegates to modular shell.
class ClassDetailScreen extends StatelessWidget {
  const ClassDetailScreen({super.key, required this.classId});

  final String classId;

  @override
  Widget build(BuildContext context) {
    return ClassDetailShell(classId: classId);
  }
}
