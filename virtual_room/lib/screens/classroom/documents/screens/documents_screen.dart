import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/permissions/classroom_role.dart';
import '../../../../models/app_models.dart';
import '../../../../core/permissions/role_guard.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../../shared/widgets/classroom_empty_state.dart';
import '../../shared/widgets/classroom_error_view.dart';
import '../../shared/widgets/classroom_loading_skeleton.dart';
import '../../shared/widgets/classroom_file_tile.dart';
import '../models/document_category.dart';
import '../providers/documents_provider.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key, required this.classId});

  final String classId;

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  final _searchCtrl = TextEditingController();
  final List<_FolderCrumb> _folderStack = [];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String? get _currentFolderId => ref.read(documentFolderProvider(widget.classId));

  Future<DocumentCategory?> _pickCategory() async {
    return showDialog<DocumentCategory>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Document category'),
        children: DocumentCategory.values
            .map(
              (c) => SimpleDialogOption(
                onPressed: () => Navigator.pop(context, c),
                child: Text(c.label),
              ),
            )
            .toList(),
      ),
    );
  }

  Future<void> _uploadDocument() async {
    final category = await _pickCategory();
    if (category == null) return;

    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;

    try {
      await ref.read(documentsRepositoryProvider).uploadDocument(
            classroomId: widget.classId,
            file: result.files.single,
            category: category.apiValue,
            parentId: _currentFolderId,
          );
      await ref.read(documentsProvider(widget.classId).notifier).refresh();
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    }
  }

  Future<void> _createFolder() async {
    final nameCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New folder'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Folder name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create')),
        ],
      ),
    );
    if (saved != true || nameCtrl.text.trim().isEmpty) return;

    try {
      await ref.read(documentsRepositoryProvider).createFolder(
            classroomId: widget.classId,
            name: nameCtrl.text.trim(),
            parentId: _currentFolderId,
          );
      await ref.read(documentsProvider(widget.classId).notifier).refresh();
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    }
  }

  void _openFolder(ClassroomResource folder) {
    setState(() => _folderStack.add(_FolderCrumb(folder.id, folder.name)));
    ref.read(documentFolderProvider(widget.classId).notifier).state = folder.id;
  }

  void _goToRoot() {
    setState(() => _folderStack.clear());
    ref.read(documentFolderProvider(widget.classId).notifier).state = null;
  }

  void _goToCrumb(int index) {
    setState(() => _folderStack.removeRange(index + 1, _folderStack.length));
    final folderId = index < 0 ? null : _folderStack[index].id;
    ref.read(documentFolderProvider(widget.classId).notifier).state = folderId;
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(classroomSessionProvider(widget.classId));
    final documents = ref.watch(documentsProvider(widget.classId));
    final selectedCategory = ref.watch(documentCategoryFilterProvider(widget.classId));

    return Scaffold(
      body: Column(
        children: [
          if (_folderStack.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: [
                  ActionChip(
                    label: const Text('Root'),
                    onPressed: _goToRoot,
                  ),
                  for (var i = 0; i < _folderStack.length; i++) ...[
                    const Icon(Icons.chevron_right, size: 16),
                    ActionChip(
                      label: Text(_folderStack[i].name),
                      onPressed: () => _goToCrumb(i),
                    ),
                  ],
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                hintText: 'Search documents',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) =>
                  ref.read(documentsProvider(widget.classId).notifier).setQuery(v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: selectedCategory == null,
                    onSelected: (_) => ref
                        .read(documentCategoryFilterProvider(widget.classId).notifier)
                        .state = null,
                  ),
                  for (final c in DocumentCategory.values)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: FilterChip(
                        label: Text(c.label),
                        selected: selectedCategory == c,
                        onSelected: (_) => ref
                            .read(documentCategoryFilterProvider(widget.classId).notifier)
                            .state = c,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: documents.when(
              loading: () => const ClassroomLoadingSkeleton(),
              error: (e, _) => ClassroomErrorView(
                error: e,
                onRetry: () => ref.invalidate(documentsProvider(widget.classId)),
              ),
              data: (items) {
                final folders = items.where((d) => d.isFolder).toList();
                final files = items.where((d) => !d.isFolder && d.type == 'FILE').toList();

                return RefreshIndicator(
                  onRefresh: () => ref.read(documentsProvider(widget.classId).notifier).refresh(),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (items.isEmpty)
                        const ClassroomEmptyState(
                          icon: Icons.folder_open_outlined,
                          title: 'This folder is empty',
                          subtitle: 'Upload files or create subfolders.',
                        ),
                      if (folders.isNotEmpty) ...[
                        Text('Folders', style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 8),
                        for (final folder in folders)
                          Card(
                            child: ListTile(
                              leading: const Icon(Icons.folder_outlined),
                              title: Text(folder.name),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _openFolder(folder),
                            ),
                          ),
                        const SizedBox(height: 12),
                      ],
                      if (files.isNotEmpty) ...[
                        Text('Files', style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 8),
                      ],
                      for (final doc in files)
                        Card(
                          child: Column(
                            children: [
                              ClassroomFileTile(
                                fileName: doc.name,
                                fileUrl: doc.fileUrl,
                                subtitle: DocumentCategory.fromApi(doc.category)?.label ??
                                    (doc.category.isEmpty ? 'Uncategorized' : doc.category),
                              ),
                              RoleGuard(
                                user: session.value?.user,
                                permission: ClassroomPermission.manageDocuments,
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: () => _deleteDocument(doc.id),
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                    label: const Text('Delete'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: RoleGuard(
        user: session.value?.user,
        permission: ClassroomPermission.manageDocuments,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            FloatingActionButton.small(
              heroTag: 'folder',
              onPressed: _createFolder,
              child: const Icon(Icons.create_new_folder_outlined),
            ),
            const SizedBox(height: 8),
            FloatingActionButton.extended(
              heroTag: 'upload',
              onPressed: _uploadDocument,
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteDocument(String resourceId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete document?'),
        content: const Text('This file will be permanently removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(documentsRepositoryProvider).deleteDocument(resourceId);
      await ref.read(documentsProvider(widget.classId).notifier).refresh();
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    }
  }
}

class _FolderCrumb {
  const _FolderCrumb(this.id, this.name);
  final String id;
  final String name;
}
