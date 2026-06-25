import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/app_models.dart';
import '../../classroom/shared/screens/file_preview_screen.dart';
import '../../classroom/shared/services/classroom_file_service.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.showSenderName,
    this.sentColor = const Color(0xFFDCF8C6),
    this.receivedColor = Colors.white,
    this.fileService = const ClassroomFileService(),
  });

  final ChatMessage message;
  final bool isMe;
  final bool showSenderName;
  final Color sentColor;
  final Color receivedColor;
  final ClassroomFileService fileService;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: isMe ? sentColor : receivedColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(isMe ? 12 : 2),
            bottomRight: Radius.circular(isMe ? 2 : 12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(isMe ? 12 : 2),
            bottomRight: Radius.circular(isMe ? 2 : 12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showSenderName)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                  child: Text(
                    message.senderName,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              if (message.isImage && message.hasAttachment)
                _ImageAttachment(
                  fileUrl: message.fileUrl,
                  fileService: fileService,
                  fileName: message.fileName,
                )
              else if (message.isFile && message.hasAttachment)
                _FileAttachment(
                  fileName: message.fileName,
                  fileUrl: message.fileUrl,
                  fileService: fileService,
                ),
              if (_shouldShowText(message))
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    10,
                    message.hasAttachment && message.isImage ? 4 : 8,
                    10,
                    4,
                  ),
                  child: Text(
                    message.content,
                    style: const TextStyle(fontSize: 15, height: 1.35),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    message.createdAt != null
                        ? DateFormat('h:mm a').format(message.createdAt!.toLocal())
                        : '',
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _shouldShowText(ChatMessage message) {
    if (message.content.isEmpty) return false;
    if (message.isText) return true;
    if (message.isImage && message.content == message.fileName) return false;
    return true;
  }
}

class _ImageAttachment extends StatefulWidget {
  const _ImageAttachment({
    required this.fileUrl,
    required this.fileService,
    required this.fileName,
  });

  final String fileUrl;
  final ClassroomFileService fileService;
  final String fileName;

  @override
  State<_ImageAttachment> createState() => _ImageAttachmentState();
}

class _ImageAttachmentState extends State<_ImageAttachment> {
  Uint8List? _bytes;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final bytes = await widget.fileService.downloadBytes(widget.fileUrl);
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FilePreviewScreen(
            fileName: widget.fileName,
            fileUrl: widget.fileUrl,
          ),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280, maxHeight: 280),
        child: _loading
            ? const SizedBox(
                width: 200,
                height: 160,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            : _bytes != null
                ? Image.memory(_bytes!, fit: BoxFit.cover)
                : const SizedBox(
                    width: 200,
                    height: 120,
                    child: Center(child: Icon(Icons.broken_image_outlined)),
                  ),
      ),
    );
  }
}

class _FileAttachment extends StatelessWidget {
  const _FileAttachment({
    required this.fileName,
    required this.fileUrl,
    required this.fileService,
  });

  final String fileName;
  final String fileUrl;
  final ClassroomFileService fileService;

  IconData get _icon {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return Icons.picture_as_pdf;
    if (lower.endsWith('.doc') || lower.endsWith('.docx')) return Icons.description;
    if (lower.endsWith('.xls') || lower.endsWith('.xlsx')) return Icons.table_chart;
    if (lower.endsWith('.ppt') || lower.endsWith('.pptx')) return Icons.slideshow;
    return Icons.insert_drive_file;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FilePreviewScreen(
            fileName: fileName.isNotEmpty ? fileName : 'Attachment',
            fileUrl: fileUrl,
          ),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(_icon, size: 36, color: const Color(0xFF075E54)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName.isNotEmpty ? fileName : 'Attachment',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tap to open',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const Icon(Icons.open_in_new, size: 18),
          ],
        ),
      ),
    );
  }
}
