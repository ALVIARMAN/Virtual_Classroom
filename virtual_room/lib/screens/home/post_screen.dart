import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../services/api_service.dart';
import '../../models/post.dart';
import '../../widgets/virtual_class_button.dart';
import '../../widgets/virtual_class_card.dart';

class PostScreen extends StatefulWidget {
  final String classId;
  const PostScreen({super.key, required this.classId});

  @override
  State<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends State<PostScreen> {
  final api = ApiService();
  final postCtrl = TextEditingController();
  List<Post> posts = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  void _loadPosts() async {
    try {
      final res = await api.getAnnouncements(widget.classId);
      setState(() => posts = res.map<Post>((p) => Post.fromJson(p)).toList());
    } catch (e) {
      // Handle error
    }
  }

  void _createPost() async {
    if (postCtrl.text.trim().isEmpty) return;
    
    setState(() => isLoading = true);
    try {
      final text = postCtrl.text.trim();
      final title = text.length > 50 ? '${text.substring(0, 50)}...' : text;
      await api.createAnnouncement(
        classroomId: widget.classId,
        title: title.isEmpty ? 'Announcement' : title,
        content: text,
      );
      postCtrl.clear();
      _loadPosts();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create post: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: const Text('Class Posts'),
        flexibleSpace: Container(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors:[Colors.purpleAccent,
                    Colors.blueAccent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight)
          ),
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPosts,
          ),
        ],
      ),
      body: Column(
        children: [
          // Create Post Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: VirtualClassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share something',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: postCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'What\'s on your mind?',
                      border: InputBorder.none,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      VirtualClassButton(
                        text: 'Post',
                        onPressed: isLoading ? null : _createPost,
                        isLoading: isLoading,
                        width: 100,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Posts List
          Expanded(
            child: posts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No posts yet',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Be the first to share something!',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () async => _loadPosts(),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        final post = posts[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: VirtualClassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: Theme.of(context).colorScheme.primary,
                                      child: Text(
                                        post.authorName.isNotEmpty 
                                            ? post.authorName[0].toUpperCase()
                                            : 'U',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            post.authorName.isNotEmpty ? post.authorName : 'Unknown User',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            'Just now',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.more_vert),
                                      onPressed: () {
                                        // TODO: Show post options
                                      },
                                    ),
                                  ],
                                ),
                                if (post.title.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    post.title,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Text(
                                  post.content,
                                  style: const TextStyle(fontSize: 16),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.thumb_up_outlined),
                                      onPressed: () {
                                        // TODO: Implement like
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.comment_outlined),
                                      onPressed: () {
                                        // TODO: Implement comment
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.share_outlined),
                                      onPressed: () {
                                        // TODO: Implement share
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
