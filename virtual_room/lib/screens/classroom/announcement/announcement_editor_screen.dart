import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/post.dart';
import '../../../../widgets/header_gradient.dart';
import '../activity/providers/activity_provider.dart';

class AnnouncementEditorScreen extends ConsumerStatefulWidget {
  const AnnouncementEditorScreen({
    super.key,
    required this.classId,
    this.post,
  });

  final String classId;
  final Post? post;

  @override
  ConsumerState<AnnouncementEditorScreen> createState() => _AnnouncementEditorScreenState();
}

class _AnnouncementEditorScreenState extends ConsumerState<AnnouncementEditorScreen> {
  late final TextEditingController _headlineCtrl;
  late final TextEditingController _subheadingCtrl;
  late final TextEditingController _contentCtrl;
  final FocusNode _headlineFocus = FocusNode();
  
  bool _showBanner = false;
  String _bannerColor = '#5A61C6';
  PlatformFile? _bannerImage;
  List<PlatformFile> _files = [];
  bool _isPosting = false;

  @override
  void initState() {
    super.initState();
    _headlineCtrl = TextEditingController(text: widget.post?.title);
    _subheadingCtrl = TextEditingController(text: widget.post?.subheading);
    _contentCtrl = TextEditingController(text: widget.post?.content);
    if (widget.post != null) {
      _bannerColor = widget.post!.bannerColor;
      _showBanner = widget.post!.title.isNotEmpty || widget.post!.subheading.isNotEmpty;
    }
  }

  @override
  void dispose() {
    _headlineCtrl.dispose();
    _subheadingCtrl.dispose();
    _contentCtrl.dispose();
    _headlineFocus.dispose();
    super.dispose();
  }

  void _toggleBanner(bool show) {
    setState(() => _showBanner = show);
    if (show) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _headlineFocus.requestFocus();
      });
    }
  }

  Future<void> _pickBannerImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null) {
      setState(() => _bannerImage = result.files.first);
    }
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result != null) {
      setState(() => _files = [..._files, ...result.files]);
    }
  }

  void _addBulletPoint() {
    final text = _contentCtrl.text;
    final selection = _contentCtrl.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;

    final newText = text.replaceRange(start, end, '\n• ');
    _contentCtrl.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + 3),
    );
  }

  Future<void> _save() async {
    final headline = _showBanner ? _headlineCtrl.text.trim() : '';
    final subheading = _showBanner ? _subheadingCtrl.text.trim() : '';
    final content = _contentCtrl.text.trim();
    
    if (content.isEmpty && headline.isEmpty && _files.isEmpty) return;

    setState(() => _isPosting = true);
    try {
      if (widget.post == null) {
        await ref.read(activityFeedProvider(widget.classId).notifier).createPost(
          content,
          files: _files,
          title: headline,
          subheading: subheading,
          bannerColor: _bannerColor,
          bannerImage: _bannerImage,
        );
      } else {
        await ref.read(activityFeedProvider(widget.classId).notifier).editPost(
          announcementId: widget.post!.id,
          title: headline,
          subheading: subheading,
          content: content,
          bannerColor: _bannerColor,
          bannerImage: _bannerImage,
          files: _files,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Announcement saved successfully')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.post != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Announcement' : 'New Announcement'),
        flexibleSpace: const HeaderGradient(),
        actions: [
          if (_isPosting)
            const Center(child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
          else
            TextButton(
              onPressed: _save,
              child: const Text('Post', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            if (!_showBanner)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _toggleBanner(true),
                      icon: const Icon(Icons.title),
                      label: const Text('Add headline style'),
                    ),
                  ],
                ),
              ),

            // MS Teams Style Banner
            if (_showBanner)
              Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: Color(int.parse(_bannerColor.replaceAll('#', '0xFF'))),
                  image: _bannerImage != null
                      ? DecorationImage(image: FileImage(File(_bannerImage!.path!)), fit: BoxFit.cover)
                      : widget.post?.bannerImageUrl != null
                          ? DecorationImage(image: NetworkImage(widget.post!.bannerImageUrl!), fit: BoxFit.cover)
                          : null,
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton(
                        onPressed: () => _toggleBanner(false),
                        icon: const Icon(Icons.close, color: Colors.white70),
                        tooltip: 'Remove headline',
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: TextField(
                          controller: _headlineCtrl,
                          focusNode: _headlineFocus,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(color: Colors.black87, blurRadius: 12, offset: Offset(0, 2)),
                              Shadow(color: Colors.black54, blurRadius: 4),
                            ],
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Type a headline',
                            hintStyle: TextStyle(color: Colors.white70, fontWeight: FontWeight.w400),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 12,
                      right: 12,
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              // Simple color cycle for now
                              const colors = ['#5A61C6', '#E64A19', '#2E7D32', '#C62828', '#1565C0'];
                              final nextIdx = (colors.indexOf(_bannerColor) + 1) % colors.length;
                              setState(() => _bannerColor = colors[nextIdx]);
                            },
                            icon: const Icon(Icons.color_lens, color: Colors.white),
                          ),
                          IconButton(
                            onPressed: _pickBannerImage,
                            icon: const Icon(Icons.add_a_photo, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_showBanner)
                    TextField(
                      controller: _subheadingCtrl,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
                      decoration: const InputDecoration(
                        hintText: 'Add a subheading',
                        border: UnderlineInputBorder(),
                      ),
                    ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _contentCtrl,
                    maxLines: null,
                    minLines: 5,
                    autofocus: !_showBanner,
                    decoration: const InputDecoration(
                      hintText: 'Type a message',
                      border: InputBorder.none,
                    ),
                  ),
                  const Divider(),
                  if (_files.isNotEmpty) ...[
                    const Text('Attachments', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: _files.map((f) => Chip(
                        label: Text(f.name),
                        onDeleted: () => setState(() => _files.remove(f)),
                      )).toList(),
                    ),
                    const Divider(),
                  ],
                  Row(
                    children: [
                      IconButton(onPressed: _pickFiles, icon: const Icon(Icons.attach_file), tooltip: 'Attach files'),
                      IconButton(onPressed: _addBulletPoint, icon: const Icon(Icons.format_list_bulleted), tooltip: 'Add bullet point'),
                      const Spacer(),
                      const Text('B I U S formatting', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
