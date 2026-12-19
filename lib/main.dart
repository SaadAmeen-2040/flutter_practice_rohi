import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

class PostModel {
  final int userId;
  final int id;
  final String title;
  final String body;

  const PostModel({
    required this.userId,
    required this.id,
    required this.title,
    required this.body,
  });

  factory PostModel.fromJson(Map<String, dynamic> json) {
    return PostModel(
      userId: json['userId'] as int,
      id: json['id'] as int,
      title: json['title'] as String,
      body: json['body'] as String,
    );
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: MyHome());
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
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  bool loading = false;
  bool sending = false;
  List<PostModel> postList = [];

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    if (widget.client == null) {
      _client.close();
    }
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> getData() async {
    setState(() {
      loading = true;
    });
    try {
      final response = await _client.get(_postsUri);
      if (response.statusCode != 200) {
        throw StateError('Loading posts failed (${response.statusCode}).');
      }

      final data = jsonDecode(response.body) as List<dynamic>;
      final posts = data
          .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        postList = posts;
      });
    } catch (error) {
      if (mounted) _showMessage('Could not load posts: $error');
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  Future<void> sendPost() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if (title.isEmpty || body.isEmpty) {
      _showMessage('Please enter both a title and body.');
      return;
    }

    setState(() {
      sending = true;
    });
    try {
      final response = await _client.post(
        _postsUri,
        headers: const {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({'userId': 1, 'title': title, 'body': body}),
      );
      if (response.statusCode != 201) {
        throw StateError('Sending post failed (${response.statusCode}).');
      }

      final post = PostModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
      if (!mounted) return;
      setState(() {
        postList.insert(0, post);
        _titleController.clear();
        _bodyController.clear();
      });
      _showMessage('Post sent successfully (ID: ${post.id}).');
    } catch (error) {
      if (mounted) _showMessage('Could not send post: $error');
    } finally {
      if (mounted) {
        setState(() {
          sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Home')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              key: const Key('postTitleField'),
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('postBodyField'),
              controller: _bodyController,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Body',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: sending ? null : sendPost,
                    child: Text(sending ? 'Sending...' : 'Send post'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: loading ? null : getData,
                    child: const Text('Load posts'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      children: [
                        for (final post in postList)
                          ListTile(
                            title: Text(
                              post.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                            subtitle: Text(post.body),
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
