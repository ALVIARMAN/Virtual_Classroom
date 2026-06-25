import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/permissions/classroom_role.dart';
import '../../../../core/permissions/role_guard.dart';
import '../../../../widgets/virtual_class_card.dart';
import '../../shared/providers/classroom_session_provider.dart';
import '../../shared/widgets/classroom_empty_state.dart';
import '../../shared/widgets/classroom_error_view.dart';
import '../../shared/widgets/classroom_loading_skeleton.dart';
import '../models/resource_category.dart';
import '../providers/resources_provider.dart';

class ResourcesScreen extends ConsumerStatefulWidget {
  const ResourcesScreen({super.key, required this.classId});

  final String classId;

  @override
  ConsumerState<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends ConsumerState<ResourcesScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _addLink() async {
    final nameCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Link'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: urlCtrl, decoration: const InputDecoration(labelText: 'URL')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
        ],
      ),
    );
    if (saved != true) return;
    try {
      await ref.read(resourcesRepositoryProvider).addLink(
            classroomId: widget.classId,
            name: nameCtrl.text,
            linkUrl: urlCtrl.text,
          );
      await ref.read(resourcesProvider(widget.classId).notifier).refresh();
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    }
  }

  Future<void> _deleteResource(String resourceId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete resource?'),
        content: const Text('This resource will be permanently removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(resourcesRepositoryProvider).deleteResource(resourceId);
      await ref.read(resourcesProvider(widget.classId).notifier).refresh();
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    }
  }

  Future<void> _uploadFile() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;
    try {
      await ref.read(resourcesRepositoryProvider).uploadFile(
            classroomId: widget.classId,
            name: result.files.single.name,
            file: result.files.single,
          );
      await ref.read(resourcesProvider(widget.classId).notifier).refresh();
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(classroomSessionProvider(widget.classId));
    final resources = ref.watch(resourcesProvider(widget.classId));

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                hintText: 'Search resources',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => ref.read(resourcesProvider(widget.classId).notifier).setQuery(v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ResourceCategory.values
                    .map((c) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(label: Text(c.label), onSelected: (_) {}),
                        ))
                    .toList(),
              ),
            ),
          ),
          Expanded(
            child: resources.when(
              loading: () => const ClassroomLoadingSkeleton(),
              error: (e, _) => ClassroomErrorView(
                error: e,
                onRetry: () => ref.invalidate(resourcesProvider(widget.classId)),
              ),
              data: (items) => RefreshIndicator(
                onRefresh: () => ref.read(resourcesProvider(widget.classId).notifier).refresh(),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (items.isEmpty)
                      const ClassroomEmptyState(
                        icon: Icons.folder_outlined,
                        title: 'No resources yet',
                      ),
                    for (final resource in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: VirtualClassCard(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              resource.type == 'FILE' ? Icons.insert_drive_file : Icons.link,
                            ),
                            title: Text(resource.name),
                            subtitle: Text(resource.type == 'FILE' ? resource.fileUrl : resource.linkUrl),
                            trailing: RoleGuard(
                              user: session.value?.user,
                              permission: ClassroomPermission.manageResources,
                              child: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => _deleteResource(resource.id),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: RoleGuard(
        user: session.value?.user,
        permission: ClassroomPermission.manageResources,
        child: Wrap(
          spacing: 8,
          children: [
            FloatingActionButton.small(onPressed: _addLink, child: const Icon(Icons.link)),
            FloatingActionButton.small(onPressed: _uploadFile, child: const Icon(Icons.upload_file)),
          ],
        ),
      ),
    );
  }
}
