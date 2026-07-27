import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../models/app_models.dart';

IconData iconForFileName(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.pdf')) return Icons.picture_as_pdf;
  if (lower.endsWith('.doc') || lower.endsWith('.docx')) return Icons.description;
  if (lower.endsWith('.ppt') || lower.endsWith('.pptx')) return Icons.slideshow;
  if (lower.endsWith('.zip')) return Icons.folder_zip;
  if (lower.endsWith('.png') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.gif') ||
      lower.endsWith('.webp')) {
    return Icons.image_outlined;
  }
  return Icons.insert_drive_file_outlined;
}

String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

class AssignmentAttachmentPicker extends StatelessWidget {
  const AssignmentAttachmentPicker({
    super.key,
    required this.existingAttachments,
    required this.pendingFiles,
    required this.onPickFiles,
    required this.onRemovePending,
    required this.onRemoveExisting,
    this.enabled = true,
  });

  final List<AssignmentAttachment> existingAttachments;
  final List<PlatformFile> pendingFiles;
  final VoidCallback onPickFiles;
  final void Function(int index) onRemovePending;
  final void Function(AssignmentAttachment attachment) onRemoveExisting;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasItems = existingAttachments.isNotEmpty || pendingFiles.isNotEmpty;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.attach_file, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text('Attachments', style: theme.textTheme.titleMedium),
                const Spacer(),
                if (enabled)
                  TextButton.icon(
                    onPressed: onPickFiles,
                    icon: const Icon(Icons.add),
                    label: const Text('Add files'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'PDF, DOCX, PPTX, images, ZIP',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (!hasItems) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Icon(Icons.cloud_upload_outlined, size: 40, color: theme.colorScheme.outline),
                    const SizedBox(height: 8),
                    Text('No attachments yet', style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
            for (final attachment in existingAttachments)
              _AttachmentTile(
                icon: iconForFileName(attachment.fileName),
                name: attachment.fileName,
                subtitle: formatFileSize(attachment.fileSize),
                onRemove: enabled ? () => onRemoveExisting(attachment) : null,
              ),
            for (var i = 0; i < pendingFiles.length; i++)
              _AttachmentTile(
                icon: iconForFileName(pendingFiles[i].name),
                name: pendingFiles[i].name,
                subtitle: 'Ready to upload',
                badge: 'New',
                onRemove: enabled ? () => onRemovePending(i) : null,
              ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.icon,
    required this.name,
    required this.subtitle,
    this.badge,
    this.onRemove,
  });

  final IconData icon;
  final String name;
  final String subtitle;
  final String? badge;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Icon(icon, size: 20),
      ),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Chip(
                label: Text(badge!),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
              ),
            ),
          if (onRemove != null)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: onRemove,
              tooltip: 'Remove',
            ),
        ],
      ),
    );
  }
}
