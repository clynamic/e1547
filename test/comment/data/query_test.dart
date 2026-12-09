import 'package:e1547/comment/comment.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/fixtures.dart';
import '../../_support/harness.dart';

void main() {
  setUpAll(initializeTestApp);

  late TestEnvironment env;

  setUp(() async => env = await TestEnvironment.start());

  tearDown(() => env.dispose());

  test('a vote sets the score from its response', () async {
    final Comment recorded = await env.client.comments.get(
      id: loadFixtureList('comments.json').first['id']! as int,
    );
    env.client.comments.commentCache.set(recorded.copyWith(score: -5));

    await env.client.comments.useVote(id: recorded.id).mutate((
      upvote: true,
      replace: false,
    ));

    final Comment? comment = env.client.comments.commentCache.get(recorded.id);
    expect(comment?.score, recorded.score + 1);
    expect(comment?.vote, 1);
  });
}
