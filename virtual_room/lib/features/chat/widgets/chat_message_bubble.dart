import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/chat_models.dart';
import 'chat_avatar.dart';
import '../../../screens/classroom/shared/screens/file_preview_screen.dart';
import '../../../screens/classroom/shared/services/classroom_file_service.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.showSenderName,
    this.fileService = const ClassroomFileService(),
    this.onEdit,
    this.onDelete,
    this.onReact,
  });

  final ChatMessage message;
  final bool isMe;
  final bool showSenderName;
  final ClassroomFileService fileService;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final Function(String)? onReact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            ChatAvatar(
              name: message.senderName,
              imageUrl: message.senderAvatarUrl,
              radius: 14,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: () => _showContextMenu(context),
              child: Container(
                margin: const EdgeInsets.only(bottom: 2),
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                child: Column(
                  crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: isMe 
                            ? colorScheme.primary 
                            : colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(20),
                          topRight: const Radius.circular(20),
                          bottomLeft: Radius.circular(isMe ? 20 : 4),
                          bottomRight: Radius.circular(isMe ? 4 : 20),
                        ),
                        boxShadow: [
                          if (theme.brightness == Brightness.light)
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 2,
                              offset: const Offset(0, 1),
                            ),
                        ],
                      ),
                      child: IntrinsicWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showSenderName)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                                child: Text(
                                  message.senderName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                    color: isMe ? colorScheme.onPrimary.withValues(alpha: 0.8) : colorScheme.primary,
                                  ),
                                ),
                              ),
                            if (!message.isDeleted) ...[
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
                                  isMe: isMe,
                                ),
                            ],
                            if (_shouldShowText(message))
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  14,
                                  message.hasAttachment && message.isImage ? 8 : 10,
                                  14,
                                  message.reactions.isNotEmpty ? 4 : 8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      message.isDeleted ? '🚫 This message was deleted.' : message.content,
                                      style: TextStyle(
                                        fontSize: 15,
                                        height: 1.4,
                                        fontStyle: message.isDeleted ? FontStyle.italic : FontStyle.normal,
                                        color: message.isDeleted 
                                            ? colorScheme.onSurfaceVariant 
                                            : (isMe ? colorScheme.onPrimary : colorScheme.onSurface),
                                      ),
                                    ),
                                    if (message.isEdited && !message.isDeleted)
                                      Text(
                                        '(edited)',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: (isMe ? colorScheme.onPrimary : colorScheme.onSurfaceVariant)
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 0, 12, 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    message.createdAt != null
                                        ? DateFormat('h:mm a').format(message.createdAt!.toLocal())
                                        : '',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: (isMe ? colorScheme.onPrimary : colorScheme.onSurfaceVariant)
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (message.reactions.isNotEmpty)
                      _ReactionsDisplay(
                        reactions: message.reactions,
                        myReactions: message.myReactions,
                        onReact: onReact,
                        isMe: isMe,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showContextMenu(BuildContext context) {
    if (message.isDeleted) return;

    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: ['👍', '❤️', '😂', '😮', '😢', '🙏'].map((emoji) {
                final hasReacted = message.myReactions.contains(emoji);
                return InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    onReact?.call(emoji);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: hasReacted ? Theme.of(context).colorScheme.primaryContainer : null,
                      shape: BoxShape.circle,
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 24)),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(),
          if (isMe && message.isText)
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(context);
                onEdit?.call();
              },
            ),
          if (isMe)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Delete', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(context);
              },
            ),
          ListTile(
            leading: const Icon(Icons.copy_outlined),
            title: const Text('Copy Text'),
            onTap: () {
              Navigator.pop(context);
              // Implement copy to clipboard
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Message?'),
        content: const Text('This will delete the message for everyone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onDelete?.call();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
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

class _ReactionsDisplay extends StatelessWidget {
  const _ReactionsDisplay({
    required this.reactions,
    required this.myReactions,
    this.onReact,
    required this.isMe,
  });

  final Map<String, int> reactions;
  final List<String> myReactions;
  final Function(String)? onReact;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 2, bottom: 4),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        alignment: isMe ? WrapAlignment.end : WrapAlignment.start,
        children: reactions.entries.map((entry) {
          final emoji = entry.key;
          final count = entry.value;
          final hasReacted = myReactions.contains(emoji);

          return InkWell(
            onTap: () => onReact?.call(emoji),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: hasReacted
                    ? Theme.of(context).colorScheme.primaryContainer
                    : Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasReacted
                      ? Theme.of(context).colorScheme.primary.withOpacity(0.5)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 12)),
                  if (count > 1) ...[
                    const SizedBox(width: 4),
                    Text(
                      count.toString(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: hasReacted
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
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
      child: Container(
        margin: const EdgeInsets.all(4),
        constraints: const BoxConstraints(maxWidth: 280, maxHeight: 320),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        ),
        clipBehavior: Clip.antiAlias,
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
                    child: Center(child: Icon(Icons.broken_image_rounded, size: 32)),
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
    required this.isMe,
  });

  final String fileName;
  final String fileUrl;
  final ClassroomFileService fileService;
  final bool isMe;

  IconData get _icon {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return Icons.picture_as_pdf_rounded;
    if (lower.endsWith('.doc') || lower.endsWith('.docx')) return Icons.description_rounded;
    if (lower.endsWith('.xls') || lower.endsWith('.xlsx')) return Icons.table_chart_rounded;
    if (lower.endsWith('.ppt') || lower.endsWith('.pptx')) return Icons.slideshow_rounded;
    return Icons.insert_drive_file_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isMe 
              ? colorScheme.onPrimary.withValues(alpha: 0.1) 
              : colorScheme.primary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: (isMe ? colorScheme.onPrimary : colorScheme.primary).withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (isMe ? colorScheme.onPrimary : colorScheme.primary).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(_icon, size: 24, color: isMe ? colorScheme.onPrimary : colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName.isNotEmpty ? fileName : 'Attachment',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold, 
                      fontSize: 13,
                      color: isMe ? colorScheme.onPrimary : colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tap to open',
                    style: TextStyle(
                      fontSize: 11, 
                      color: (isMe ? colorScheme.onPrimary : colorScheme.onSurfaceVariant).withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.open_in_new_rounded, 
              size: 16, 
              color: (isMe ? colorScheme.onPrimary : colorScheme.onSurfaceVariant).withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}
