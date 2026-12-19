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
            borderRadius: BorderRadius.circular(20),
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
    final response = await _client.get(_postsUri);
    if (response.statusCode != 200) {
      throw StateError('Loading posts failed (${response.statusCode}).');
    }

    final data = jsonDecode(response.body) as List<dynamic>;
    final remotePosts = data
        .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
        .toList();
    final createdIds = _createdPosts.map((post) => post.id).toSet();
    final posts = [
      ..._createdPosts,
      ...remotePosts.where((post) => !createdIds.contains(post.id)),
    ];
    if (mounted) {
      setState(() {
        _posts = posts;
      });
    }
    return posts;
  }

  Future<void> _openCreatePost() async {
    final createdPost = await Navigator.of(context).push<PostModel>(
      MaterialPageRoute(builder: (_) => CreatePostPage(client: _client)),
    );
    if (createdPost == null || !mounted) return;

    setState(() {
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
        builder: (_) => PostsPage(initialPosts: _posts, onRefresh: _loadPosts),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              'Create something new or browse the community feed.',
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: Colors.black54),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.article_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_posts.length}',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const Text('posts loaded this session'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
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
  const CreatePostPage({super.key, required this.client});

  final http.Client client;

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
          'userId': 1,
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
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Create post')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb_outline, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('A clear title helps people find your post.'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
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
    required this.onRefresh,
  });

  final List<PostModel> initialPosts;
  final Future<List<PostModel>> Function() onRefresh;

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
                  MaterialBanner(
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .errorContainer,
                    content: Text(_errorMessage!),
                    actions: [
                      TextButton(
                        onPressed: _loading ? null : _refreshPosts,
                        child: const Text('Retry'),
                      ),
                    ],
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
                                builder: (_) => PostDetailPage(post: post),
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

class PostDetailPage extends StatelessWidget {
  const PostDetailPage({super.key, required this.post});

  final PostModel post;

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
                      Chip(label: Text('Post #${post.id}')),
                      Chip(label: Text('User #${post.userId}')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    post.title,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    post.body,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(height: 1.6),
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
