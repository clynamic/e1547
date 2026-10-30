import 'package:e1547/post/post.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';
import '../../_support/posts.dart';

void main() {
  setUpAll(initializeTestApp);

  late TestEnvironment env;

  setUp(() async => env = await TestEnvironment.start(signedIn: true));

  tearDown(() => env.dispose());

  Future<void> tapOn(WidgetTester tester, Widget child, IconData icon) async {
    await tester.pumpWidget(env.app(Scaffold(body: child)));
    await tester.tap(find.byIcon(icon));
    await env.settle(tester);
  }

  Color? colorOf(WidgetTester tester, IconData icon) =>
      tester.widget<Icon>(find.byIcon(icon)).color;

  displayTest('a failed favorite shows an error and stays off', (tester) async {
    await tapOn(
      tester,
      FavoriteButton(post: samplePost(id: 999999)),
      Icons.favorite_border,
    );

    expect(
      find.text('Failed to add Post #999999 to favorites'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.favorite), findsNothing);
  });

  displayTest('a failed upvote shows an error and stays off', (tester) async {
    await tapOn(
      tester,
      LikeDisplay(post: samplePost(id: 999999)),
      Icons.arrow_upward,
    );

    expect(find.text('Failed to upvote Post #999999'), findsOneWidget);
    expect(colorOf(tester, Icons.arrow_upward), isNot(Colors.deepOrange));
  });

  displayTest('a failed downvote shows an error and stays off', (tester) async {
    await tapOn(
      tester,
      LikeDisplay(post: samplePost(id: 999999)),
      Icons.arrow_downward,
    );

    expect(find.text('Failed to downvote Post #999999'), findsOneWidget);
    expect(colorOf(tester, Icons.arrow_downward), isNot(Colors.blue));
  });
}
