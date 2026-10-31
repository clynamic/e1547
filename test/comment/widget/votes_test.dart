import 'package:e1547/comment/comment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';

void main() {
  setUpAll(initializeTestApp);

  late TestEnvironment env;

  setUp(() async => env = await TestEnvironment.start(signedIn: true));

  tearDown(() => env.dispose());

  final Comment comment = Comment(
    id: 999999,
    postId: 1,
    body: 'a comment',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    creatorId: 2,
    creatorName: 'commenter',
    score: 0,
    vote: null,
    warning: null,
    hidden: false,
  );

  for (final (IconData icon, String verb, Color active) in [
    (Icons.arrow_upward, 'upvote', Colors.deepOrange),
    (Icons.arrow_downward, 'downvote', Colors.blue),
  ]) {
    displayTest('a failed comment $verb shows an error and stays off', (
      tester,
    ) async {
      await tester.pumpWidget(
        env.app(Scaffold(body: CommentVotes(comment: comment))),
      );
      await tester.tap(find.byIcon(icon));
      await env.settle(tester);

      expect(find.text('Failed to $verb comment #999999'), findsOneWidget);
      expect(tester.widget<Icon>(find.byIcon(icon)).color, isNot(active));
    });
  }

  displayTest('drops a comment vote while another is pending', (tester) async {
    await tester.pumpWidget(
      env.app(Scaffold(body: CommentVotes(comment: comment))),
    );
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_downward));
    await env.settle(tester);

    expect(
      env.fake.requests
          .where((e) => e.path.endsWith('/votes.json'))
          .map((e) => e.query['score']),
      ['1'],
    );
  });
}
