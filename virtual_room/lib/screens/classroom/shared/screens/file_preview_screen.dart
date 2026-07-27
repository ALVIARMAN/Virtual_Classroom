import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../../../../widgets/header_gradient.dart';
import '../services/classroom_file_service.dart';
import '../widgets/classroom_error_view.dart' show ClassroomErrorView, showClassroomErrorSnackBar;

class FilePreviewScreen extends StatefulWidget {
  const FilePreviewScreen({
    super.key,
    required this.fileName,
    required this.fileUrl,
    this.fileService = const ClassroomFileService(),
  });

  final String fileName;
  final String fileUrl;
  final ClassroomFileService fileService;

  @override
  State<FilePreviewScreen> createState() => _FilePreviewScreenState();
}

class _FilePreviewScreenState extends State<FilePreviewScreen> {
  Uint8List? _bytes;
  Object? _error;
  bool _loading = true;
  PdfControllerPinch? _pdfController;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bytes = await widget.fileService.downloadBytes(widget.fileUrl);
      if (!mounted) return;
      final type = widget.fileService.previewTypeFor(widget.fileName);
      if (type == FilePreviewType.pdf) {
        _pdfController = PdfControllerPinch(
          document: PdfDocument.openData(bytes),
        );
      }
      setState(() {
        _bytes = bytes;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _openExternal() async {
    try {
      await widget.fileService.openExternally(widget.fileUrl);
    } catch (e) {
      if (mounted) showClassroomErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.fileService.previewTypeFor(widget.fileName);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fileName, overflow: TextOverflow.ellipsis),
        flexibleSpace: const HeaderGradient(),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_new),
            tooltip: 'Open externally',
            onPressed: _openExternal,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ClassroomErrorView(error: _error!, onRetry: _load)
              : _buildPreview(type),
    );
  }

  Widget _buildPreview(FilePreviewType type) {
    final bytes = _bytes;
    if (bytes == null) {
      return const Center(child: Text('No preview available.'));
    }

    switch (type) {
      case FilePreviewType.image:
        return InteractiveViewer(
          child: Center(child: Image.memory(bytes, fit: BoxFit.contain)),
        );
      case FilePreviewType.pdf:
        if (_pdfController == null) {
          return const Center(child: Text('Could not load PDF.'));
        }
        return PdfViewPinch(controller: _pdfController!);
      case FilePreviewType.unsupported:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.insert_drive_file_outlined, size: 64),
                const SizedBox(height: 16),
                Text(
                  'Preview not available for this file type.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _openExternal,
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open file'),
                ),
              ],
            ),
          ),
        );
    }
  }
}
