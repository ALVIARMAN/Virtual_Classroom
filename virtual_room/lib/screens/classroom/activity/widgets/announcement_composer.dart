import 'package:flutter/material.dart';

import '../../../../core/permissions/classroom_role.dart';
import '../../../../core/permissions/role_guard.dart';
import '../../../../models/user.dart';
import '../../../../widgets/virtual_class_button.dart';
import '../../../../widgets/virtual_class_card.dart';

class AnnouncementComposer extends StatefulWidget {
  const AnnouncementComposer({
    super.key,
    required this.user,
    required this.onPost,
  });

  final User user;
  final Future<void> Function(String content) onPost;

  @override
  State<AnnouncementComposer> createState() => _AnnouncementComposerState();
}

class _AnnouncementComposerState extends State<AnnouncementComposer> {
  final _controller = TextEditingController();
  bool _posting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _posting = true);
    try {
      await widget.onPost(text);
      _controller.clear();
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      user: widget.user,
      permission: ClassroomPermission.createAnnouncement,
      child: VirtualClassCard(
        child: Column(
          children: [
            TextField(
              controller: _controller,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Share an announcement',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: VirtualClassButton(
                text: 'Post',
                width: 120,
                isLoading: _posting,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
