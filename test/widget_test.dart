import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_practice_rohi/main.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('create page sends a post and returns to the dashboard', (
    WidgetTester tester,
  ) async {
    late http.Request sentRequest;
    final client = MockClient((request) async {
      sentRequest = request;
      return http.Response(
        jsonEncode({
          'userId': 1,
          'id': 101,
          'title': 'A test post',
          'body': 'Post content',
        }),
        201,
      );
    });

    await tester.pumpWidget(MaterialApp(home: MyHome(client: client)));
    await tester.tap(find.byKey(const Key('createPostButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('postTitleField')),
      'A test post',
    );
    await tester.enterText(
      find.byKey(const Key('postBodyField')),
      'Post content',
    );
    await tester.tap(find.text('Publish post'));
    await tester.pumpAndSettle();

    expect(sentRequest.method, 'POST');
    expect(
      sentRequest.url.toString(),
      'https://jsonplaceholder.typicode.com/posts',
    );
    expect(sentRequest.headers['content-type'], contains('application/json'));
    expect(jsonDecode(sentRequest.body), {
      'userId': 1,
      'title': 'A test post',
      'body': 'Post content',
    });
    expect(find.text('Post #101 created successfully.'), findsOneWidget);
    expect(find.text('Your latest post'), findsOneWidget);
    expect(find.text('A test post'), findsOneWidget);
    expect(find.text('Post content'), findsOneWidget);
    expect(find.text('Your posts,\nyour space.'), findsOneWidget);
    client.close();
  });

  testWidgets('create page validates required fields before sending', (
    WidgetTester tester,
  ) async {
    var requestSent = false;
    final client = MockClient((request) async {
      requestSent = true;
      return http.Response('{}', 201);
    });

    await tester.pumpWidget(MaterialApp(home: MyHome(client: client)));
    await tester.tap(find.byKey(const Key('createPostButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish post'));
    await tester.pumpAndSettle();

    expect(requestSent, isFalse);
    expect(find.text('Please enter a title'), findsOneWidget);
    expect(find.text('Please enter some post content'), findsOneWidget);
    client.close();
  });

  testWidgets('browse page loads posts and opens post details', (
    WidgetTester tester,
  ) async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(
        request.url.toString(),
        'https://jsonplaceholder.typicode.com/posts?userId=1',
      );
      return http.Response(
        jsonEncode([
          {
            'userId': 1,
            'id': 5,
            'title': 'A browsable post',
            'body': 'Details for this post',
          },
        ]),
        200,
      );
    });

    await tester.pumpWidget(MaterialApp(home: MyHome(client: client)));
    await tester.tap(find.byKey(const Key('viewPostsButton')));
    await tester.pumpAndSettle();

    expect(find.text('Browse posts'), findsOneWidget);
    expect(find.text('A browsable post'), findsOneWidget);
    expect(find.text('POST #5  ·  USER #1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('postTile-5')));
    await tester.pumpAndSettle();

    expect(find.text('Post details'), findsOneWidget);
    expect(find.text('Post #5'), findsOneWidget);
    expect(find.text('User #1'), findsOneWidget);
    expect(find.text('Details for this post'), findsOneWidget);
    client.close();
  });

  testWidgets('selecting a user scopes created and loaded posts to that user', (
    WidgetTester tester,
  ) async {
    final client = MockClient((request) async {
      if (request.method == 'POST') {
        expect(jsonDecode(request.body)['userId'], 2);
        return http.Response(
          jsonEncode({
            'userId': 2,
            'id': 102,
            'title': 'User two post',
            'body': 'Created for user two',
          }),
          201,
        );
      }

      expect(request.method, 'GET');
      expect(request.url.queryParameters['userId'], '2');
      return http.Response(
        jsonEncode([
          {'userId': 1, 'id': 1, 'title': 'User one post', 'body': 'Not shown'},
          {
            'userId': 2,
            'id': 2,
            'title': 'User two feed post',
            'body': 'Shown',
          },
        ]),
        200,
      );
    });

    await tester.pumpWidget(MaterialApp(home: MyHome(client: client)));
    await tester.tap(find.byKey(const Key('userSelector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('User 2').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('createPostButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('postTitleField')),
      'User two post',
    );
    await tester.enterText(
      find.byKey(const Key('postBodyField')),
      'Created for user two',
    );
    await tester.tap(find.text('Publish post'));
    await tester.pumpAndSettle();

    expect(find.text('User two post'), findsOneWidget);
    await tester.tap(find.byKey(const Key('viewPostsButton')));
    await tester.pumpAndSettle();

    expect(find.text('User two feed post'), findsOneWidget);
    expect(find.text('User one post'), findsNothing);
    expect(find.text('User two post'), findsOneWidget);
    client.close();
  });
}
