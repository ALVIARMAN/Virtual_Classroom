import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../widgets/header_gradient.dart';
import '../../services/api_service.dart';
import '../../widgets/virtual_class_button.dart';
import '../../widgets/virtual_class_card.dart';

class CreateClassScreen extends StatefulWidget {
  const CreateClassScreen({super.key});

  @override
  State<CreateClassScreen> createState() => _CreateClassScreenState();
}

class _CreateClassScreenState extends State<CreateClassScreen> {
  final nameCtrl = TextEditingController();
  final api = ApiService();
  bool isLoading = false;
  PlatformFile? _logo;

  Future<void> _pickLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result != null) {
      setState(() => _logo = result.files.first);
    }
  }

  void _create() async {
    if (nameCtrl.text.trim().isEmpty) return;
    
    setState(() => isLoading = true);
    try {
      final res = await api.createClassroom(
        nameCtrl.text.trim(),
        logo: _logo,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Class created! Code: ${res['code']}'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Theme.of(context).colorScheme.error),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create class: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
    if (mounted) setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: const Text('Create Class'),
        flexibleSpace: const HeaderGradient(),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Logo Picker
              VirtualClassCard(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickLogo,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                          image: _logo != null && _logo!.bytes != null
                              ? DecorationImage(
                                  image: MemoryImage(_logo!.bytes!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _logo == null
                            ? const Icon(Icons.add_a_photo_outlined, size: 40)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _pickLogo,
                      child: const Text('Add Classroom Logo'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Form
              VirtualClassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Class Details',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Class Name',
                        hintText: 'e.g., Mathematics 101',
                        prefixIcon: Icon(Icons.class_outlined),
                      ),
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: VirtualClassButton(
                        text: 'Create Class',
                        icon: Icons.add,
                        onPressed: isLoading ? null : _create,
                        isLoading: isLoading,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Info
              VirtualClassCard(
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'A unique class code will be generated automatically for students to join.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
