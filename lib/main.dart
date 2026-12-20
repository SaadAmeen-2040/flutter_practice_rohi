import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'models/postmodel.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF536DFE);
    return MaterialApp(
      title: 'Postboard',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seedColor),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      home: const MyHome(),
    );
  }
}

class MyHome extends StatefulWidget {
  const MyHome({super.key, this.client});

  final http.Client? client;

  @override
  State<MyHome> createState() => _MyHomeState();
}

class _MyHomeState extends State<MyHome> {
  static final Uri _postsUri = Uri.parse(
    'https://jsonplaceholder.typicode.com/posts',
  );

  late final http.Client _client = widget.client ?? http.Client();
  int _selectedUserId = 1;
  List<PostModel> _posts = [];
  final List<PostModel> _createdPosts = [];

  @override
  void dispose() {
    if (widget.client == null) {
      _client.close();
    }
    super.dispose();
  }

  Future<List<PostModel>> _loadPosts() async {
    final userId = _selectedUserId;
    final response = await _client.get(
      _postsUri.replace(queryParameters: {'userId': '$userId'}),
    );
    if (response.statusCode != 200) {
      throw StateError('Loading posts failed (${response.statusCode}).');
    }

    final data = jsonDecode(response.body) as List<dynamic>;
    final remotePosts = data
        .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
        .where((post) => post.userId == userId)
        .toList();
    final userCreatedPosts = _createdPosts
        .where((post) => post.userId == userId)
        .toList();
    final createdIds = userCreatedPosts.map((post) => post.id).toSet();
    final seenIds = <int>{...createdIds};
    final posts = [
      ...userCreatedPosts,
      ...remotePosts.where((post) => seenIds.add(post.id)),
    ];
    if (mounted && _selectedUserId == userId) {
      setState(() {
        _posts = posts;
      });
    }
    return posts;
  }

  Future<void> _openCreatePost() async {
    final createdPost = await Navigator.of(context).push<PostModel>(
      MaterialPageRoute(
        builder: (_) =>
            CreatePostPage(client: _client, userId: _selectedUserId),
      ),
    );
    if (createdPost == null || !mounted) return;

    setState(() {
      _createdPosts.removeWhere(
        (post) =>
            post.userId == createdPost.userId && post.id == createdPost.id,
      );
      _createdPosts.insert(0, createdPost);
      _posts = [
        createdPost,
        ..._posts.where((post) => post.id != createdPost.id),
      ];
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Post #${createdPost.id} created successfully.')),
    );
  }

  Future<void> _openPosts() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PostsPage(
          initialPosts: _posts,
          client: _client,
          onRefresh: _loadPosts,
          onPostUpdated: _updatePost,
          onPostDeleted: _deletePost,
        ),
      ),
    );
  }

  void _updatePost(PostModel updatedPost) {
    if (!mounted) return;
    setState(() {
      final createdIndex = _createdPosts.indexWhere(
        (post) =>
            post.userId == updatedPost.userId && post.id == updatedPost.id,
      );
      if (createdIndex >= 0) {
        _createdPosts[createdIndex] = updatedPost;
      }
      _posts = [
        updatedPost,
        ..._posts.where((post) => post.id != updatedPost.id),
      ];
    });
  }

  void _deletePost(PostModel deletedPost) {
    if (!mounted) return;
    setState(() {
      _createdPosts.removeWhere(
        (post) =>
            post.userId == deletedPost.userId && post.id == deletedPost.id,
      );
      _posts = _posts
          .where(
            (post) =>
                post.userId != deletedPost.userId || post.id != deletedPost.id,
          )
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final userCreatedPosts = _createdPosts
        .where((post) => post.userId == _selectedUserId)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Postboard'), centerTitle: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Text(
              'Your posts,\nyour space.',
              style: Theme.of(context).textTheme.headlineLarge
                  ?.copyWith(fontWeight: FontWeight.w800, height: 1.08),
            ),
            const SizedBox(height: 10),
            Text(
              'Viewing posts for user $_selectedUserId.',
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: Colors.black54),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<int>(
              key: const Key('userSelector'),
              initialValue: _selectedUserId,
              decoration: const InputDecoration(
                labelText: 'Select user',
                border: OutlineInputBorder(),
              ),
              items: List.generate(
                10,
                (index) => DropdownMenuItem(
                  value: index + 1,
                  child: Text('User ${index + 1}'),
                ),
              ),
              onChanged: (userId) {
                if (userId == null) return;
                setState(() {
                  _selectedUserId = userId;
                  _posts = _createdPosts
                      .where((post) => post.userId == userId)
                      .toList();
                });
              },
            ),
            const SizedBox(height: 16),
            _HomeActionCard(
              key: const Key('createPostButton'),
              icon: Icons.edit_note_rounded,
              title: 'Create a post',
              subtitle: 'Share a title and your thoughts',
              onTap: _openCreatePost,
            ),
            const SizedBox(height: 12),
            _HomeActionCard(
              key: const Key('viewPostsButton'),
              icon: Icons.dynamic_feed_rounded,
              title: 'Browse posts',
              subtitle: 'Explore posts and their details',
              onTap: _openPosts,
            ),
            if (userCreatedPosts.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Your latest post',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  key: Key('createdPost-${userCreatedPosts.first.id}'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  title: Text(
                    userCreatedPosts.first.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      userCreatedPosts.first.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => PostDetailPage(
                        post: userCreatedPosts.first,
                        client: _client,
                        onPostUpdated: _updatePost,
                        onPostDeleted: _deletePost,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HomeActionCard extends StatelessWidget {
  const _HomeActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: colorScheme.onSecondaryContainer),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: Colors.black54),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key, required this.client, required this.userId});

  final http.Client client;
  final int userId;

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  static final Uri _postsUri = Uri.parse(
    'https://jsonplaceholder.typicode.com/posts',
  );

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _sendPost() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _sending = true;
    });
    try {
      final response = await widget.client.post(
        _postsUri,
        headers: const {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({
          'userId': widget.userId,
          'title': _titleController.text.trim(),
          'body': _bodyController.text.trim(),
        }),
      );
      if (response.statusCode != 201) {
        throw StateError('Sending post failed (${response.statusCode}).');
      }

      final post = PostModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
      if (mounted) Navigator.of(context).pop(post);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not send post: $error')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create post')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'What would you like to share?',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 18),
              TextFormField(
                key: const Key('postTitleField'),
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'Give your post a title',
                  prefixIcon: Icon(Icons.title_rounded),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a title'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('postBodyField'),
                controller: _bodyController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 5,
                maxLines: 9,
                maxLength: 2000,
                decoration: const InputDecoration(
                  labelText: 'Your post',
                  hintText: 'Write something worth sharing...',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_rounded),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter some post content'
                    : null,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _sending ? null : _sendPost,
                icon: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(_sending ? 'Publishing...' : 'Publish post'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PostsPage extends StatefulWidget {
  const PostsPage({
    super.key,
    required this.initialPosts,
    required this.client,
    required this.onRefresh,
    required this.onPostUpdated,
    required this.onPostDeleted,
  });

  final List<PostModel> initialPosts;
  final http.Client client;
  final Future<List<PostModel>> Function() onRefresh;
  final ValueChanged<PostModel> onPostUpdated;
  final ValueChanged<PostModel> onPostDeleted;

  @override
  State<PostsPage> createState() => _PostsPageState();
}

class _PostsPageState extends State<PostsPage> {
  late List<PostModel> _posts = widget.initialPosts;
  bool _loading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _refreshPosts();
  }

  Future<void> _refreshPosts() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final posts = await widget.onRefresh();
      if (mounted) {
        setState(() {
          _posts = posts;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Could not load posts: $error';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Browse posts'),
        actions: [
          IconButton(
            key: const Key('refreshPostsButton'),
            tooltip: 'Refresh posts',
            onPressed: _loading ? null : _refreshPosts,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading && _posts.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null && _posts.isEmpty
          ? _PostsMessage(
              icon: Icons.cloud_off_outlined,
              message: _errorMessage!,
              actionLabel: 'Try again',
              onAction: _refreshPosts,
            )
          : _posts.isEmpty
          ? _PostsMessage(
              icon: Icons.inbox_outlined,
              message: 'No posts yet.',
              actionLabel: 'Reload',
              onAction: _refreshPosts,
            )
          : Column(
              children: [
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refreshPosts,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: _posts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final post = _posts[index];
                        return Card(
                          child: ListTile(
                            key: Key('postTile-${post.id}'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              child: Text('${post.userId}'),
                            ),
                            title: Text(
                              post.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    post.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'POST #${post.id}  ·  USER #${post.userId}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => PostDetailPage(
                                  post: post,
                                  client: widget.client,
                                  onPostUpdated: widget.onPostUpdated,
                                  onPostDeleted: widget.onPostDeleted,
                                ),
                              ),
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

class _PostsMessage extends StatelessWidget {
  const _PostsMessage({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Colors.black45),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}

class PostDetailPage extends StatefulWidget {
  const PostDetailPage({
    super.key,
    required this.post,
    required this.client,
    required this.onPostUpdated,
    required this.onPostDeleted,
  });

  final PostModel post;
  final http.Client client;
  final ValueChanged<PostModel> onPostUpdated;
  final ValueChanged<PostModel> onPostDeleted;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  late PostModel _post = widget.post;
  bool _working = false;

  Uri get _postUri =>
      Uri.parse('https://jsonplaceholder.typicode.com/posts/${_post.id}');

  Future<void> _editPost(String method) async {
    final titleController = TextEditingController(text: _post.title);
    final bodyController = TextEditingController(text: _post.body);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$method post'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: bodyController,
              decoration: const InputDecoration(labelText: 'Post'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(method),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      titleController.dispose();
      bodyController.dispose();
      return;
    }

    final title = titleController.text.trim();
    final body = bodyController.text.trim();
    titleController.dispose();
    bodyController.dispose();
    if (title.isEmpty || body.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Title and post are required')),
        );
      }
      return;
    }

    setState(() => _working = true);
    try {
      final payload = method == 'PUT'
          ? {
              'userId': _post.userId,
              'id': _post.id,
              'title': title,
              'body': body,
            }
          : {'title': title, 'body': body};
      final response = method == 'PUT'
          ? await widget.client.put(
              _postUri,
              headers: const {
                'Content-Type': 'application/json; charset=UTF-8',
              },
              body: jsonEncode(payload),
            )
          : await widget.client.patch(
              _postUri,
              headers: const {
                'Content-Type': 'application/json; charset=UTF-8',
              },
              body: jsonEncode(payload),
            );
      if (response.statusCode != 200) {
        throw StateError('$method failed (${response.statusCode}).');
      }

      final updatedPost = PostModel(
        userId: _post.userId,
        id: _post.id,
        title: title,
        body: body,
      );
      if (!mounted) return;
      setState(() {
        _post = updatedPost;
      });
      widget.onPostUpdated(updatedPost);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Post updated with $method')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update post: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _deletePost() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete post'),
        content: const Text('Remove this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _working = true);
    try {
      final response = await widget.client.delete(_postUri);
      if (response.statusCode != 200 &&
          response.statusCode != 202 &&
          response.statusCode != 204) {
        throw StateError('DELETE failed (${response.statusCode}).');
      }
      widget.onPostDeleted(_post);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete post: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text('Post #${_post.id}')),
                      Chip(label: Text('User #${_post.userId}')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _post.title,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _post.body,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(height: 1.6),
                  ),
                  const SizedBox(height: 24),
                  if (_working)
                    const Center(child: CircularProgressIndicator())
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonal(
                          onPressed: () => _editPost('PUT'),
                          child: const Text('PUT'),
                        ),
                        FilledButton.tonal(
                          onPressed: () => _editPost('PATCH'),
                          child: const Text('PATCH'),
                        ),
                        OutlinedButton(
                          onPressed: _deletePost,
                          child: const Text('DELETE'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
