import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_practice_rohi/main.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('sends a post and displays the created response', (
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
    await tester.enterText(
      find.byKey(const Key('postTitleField')),
      'A test post',
    );
    await tester.enterText(
      find.byKey(const Key('postBodyField')),
      'Post content',
    );
    await tester.tap(find.text('Send post'));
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
    expect(find.text('A test post'), findsOneWidget);
    expect(find.text('Post content'), findsOneWidget);
    expect(find.text('Post sent successfully (ID: 101).'), findsOneWidget);
    client.close();
  });

  testWidgets('does not send when title or body is missing', (
    WidgetTester tester,
  ) async {
    var requestSent = false;
    final client = MockClient((request) async {
      requestSent = true;
      return http.Response('{}', 201);
    });

    await tester.pumpWidget(MaterialApp(home: MyHome(client: client)));
    await tester.tap(find.text('Send post'));
    await tester.pumpAndSettle();

    expect(requestSent, isFalse);
    expect(find.text('Please enter both a title and body.'), findsOneWidget);
    client.close();
  });
}
