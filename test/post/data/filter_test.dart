import 'package:e1547/post/post.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';
import '../../_support/posts.dart';

void main() {
  late TestEnvironment env;
  late PostFilter filter;

  final Post post = samplePost(
    id: 7,
    tags: const {
      'general': ['bad_tag'],
    },
  );

  setUpAll(initializeTestApp);

  setUp(() async {
    env = await TestEnvironment.start(denylist: ['bad_tag']);
    filter = PostFilter(env.client);
  });

  tearDown(() async {
    filter.dispose();
    await env.dispose();
  });

  test('a post with a denied entry is blocked and denied', () {
    expect(filter.blocks(post), true);
    expect(filter.denies(post), true);
  });

  test('nothing is blocked while denying is off', () {
    filter.denying = false;

    expect(filter.blocks(post), false);
    expect(filter.denies(post), false);
  });

  test('an allowed entry removes the block', () {
    filter.enable('bad_tag');

    expect(filter.blocks(post), false);
    expect(filter.denies(post), false);
  });

  test('a post whose tags change is filtered by its new tags', () {
    final Post clean = samplePost(
      id: 8,
      tags: const {
        'general': ['fine_tag'],
      },
    );
    expect(filter.blocks(clean), false);

    final Post tagged = clean.copyWith(
      tags: const {
        'general': ['fine_tag', 'bad_tag'],
      },
    );

    expect(filter.blocks(tagged), true);
  });

  test('an allowed post stays blocked without being denied', () {
    filter.allow(post.id);

    expect(filter.blocks(post), true);
    expect(filter.denies(post), false);
  });
}
