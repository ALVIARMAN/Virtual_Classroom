import 'package:flutter/material.dart';

import '../../assignments/widgets/assignment_attachment_picker.dart';
import '../screens/file_preview_screen.dart';
import '../services/classroom_file_service.dart';

class ClassroomFileTile extends StatelessWidget {
  const ClassroomFileTile({
    super.key,
    required this.fileName,
    required this.fileUrl,
    this.subtitle,
    this.fileService = const ClassroomFileService(),
  });

  final String fileName;
  final String fileUrl;
  final String? subtitle;
  final ClassroomFileService fileService;

  void _preview(BuildContext context) {
    if (fileUrl.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FilePreviewScreen(fileName: fileName, fileUrl: fileUrl),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPreview = fileService.previewTypeFor(fileName) != FilePreviewType.unsupported;

    return ListTile(
      leading: Icon(iconForFileName(fileName)),
      title: Text(fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canPreview)
            IconButton(
              icon: const Icon(Icons.visibility_outlined),
              tooltip: 'Preview',
              onPressed: () => _preview(context),
            ),
          IconButton(
            icon: const Icon(Icons.open_in_new),
            tooltip: 'Open',
            onPressed: fileUrl.isEmpty
                ? null
                : () async {
                    try {
                      await fileService.openExternally(fileUrl);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(e.toString())),
                        );
                      }
                    }
                  },
          ),
        ],
      ),
      onTap: fileUrl.isEmpty ? null : () => _preview(context),
    );
  }
}
