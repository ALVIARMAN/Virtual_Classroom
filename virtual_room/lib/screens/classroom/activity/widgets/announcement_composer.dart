import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/permissions/classroom_role.dart';
import '../../../../core/permissions/role_guard.dart';
import '../../../../models/user.dart';
import '../../../../widgets/virtual_class_button.dart';
import '../../../../widgets/virtual_class_card.dart';
import '../../announcement/announcement_editor_screen.dart';

class AnnouncementComposer extends StatefulWidget {
  const AnnouncementComposer({
    super.key,
    required this.classId,
    required this.user,
    required this.onPost,
  });

  final String classId;
  final User user;
  final Future<void> Function(String content, List<PlatformFile> files) onPost;

  @override
  State<AnnouncementComposer> createState() => _AnnouncementComposerState();
}

class _AnnouncementComposerState extends State<AnnouncementComposer> {
  final _controller = TextEditingController();
  bool _posting = false;
  List<PlatformFile> _files = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result != null) {
      setState(() => _files = [..._files, ...result.files]);
    }
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty && _files.isEmpty) return;
    setState(() => _posting = true);
    try {
      await widget.onPost(text, _files);
      _controller.clear();
      setState(() => _files = []);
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Start a new post',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AnnouncementEditorScreen(classId: widget.classId)),
                  ),
                  icon: const Icon(Icons.format_color_text),
                  tooltip: 'Rich announcement editor',
                ),
              ],
            ),
            if (_files.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: _files.map((f) => Chip(
                  label: Text(f.name, style: const TextStyle(fontSize: 12)),
                  onDeleted: () => setState(() => _files.remove(f)),
                )).toList(),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: _pickFiles,
                      icon: const Icon(Icons.attach_file),
                      tooltip: 'Attach files',
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.emoji_emotions_outlined),
                    ),
                  ],
                ),
                VirtualClassButton(
                  text: 'Post',
                  width: 100,
                  isLoading: _posting,
                  onPressed: _submit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
