import 'dart:async';

import 'package:dio/dio.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/identity/identity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';
import '../../_support/posts.dart';

void main() {
  late TestEnvironment env;

  setUpAll(initializeTestApp);

  setUp(() async => env = await TestEnvironment.start(username: 'tester'));

  tearDown(() => env.dispose());

  test('a sync adds follows with new posts to the unseen list', () async {
    await env.client.follows.create(tags: 'tag_1', type: FollowType.update);
    final follow = (await env.client.follows.getByTags(tags: 'tag_1'))!;
    addTearDown(() => env.client.follows.delete(follow.id));
    await env.client.follows.repository.replace(
      follow.copyWith(unseen: 0, latest: 1000),
    );

    final query = env.client.follows.usePage(
      query: FollowsQuery(types: [FollowType.update], hasUnseen: true),
    );
    final lists = StreamController<List<int>>.broadcast();
    final subscription = query.stream.listen((state) {
      final pages = state.data?.pages;
      if (pages != null) lists.add(pages.expand((p) => p).toList());
    });
    addTearDown(subscription.cancel);
    addTearDown(lists.close);

    expect(await lists.stream.first, isEmpty);

    final refreshed = lists.stream.firstWhere((ids) => ids.isNotEmpty);
    await env.client.followServer.sync(force: true);

    expect(await refreshed.timeout(const Duration(seconds: 2)), [follow.id]);
  });

  test('a sync ends when a pass updates no follow', () async {
    await env.client.follows.create(tags: 'tag_none', type: FollowType.update);
    final follow = (await env.client.follows.getByTags(tags: 'tag_none'))!;
    addTearDown(() => env.client.follows.delete(follow.id));
    final Map<String, Object?> recorded = env.fake.state.posts.first;
    env.fake.state.posts.addAll([
      for (int id = 90001; id <= 90005; id++) {...recorded, 'id': id},
    ]);

    await env.client.followServer
        .sync(force: true)
        .timeout(const Duration(seconds: 2));

    expect(
      env.fake.requests.where((e) => e.path == '/posts.json'),
      hasLength(1),
    );
  });

  test('a forced sync resets only its own account\'s follows', () async {
    final other = await IdentityRepository(
      env.sqlite,
    ).add(IdentityRequest(host: env.fake.url, username: 'other'));
    final repository = env.client.follows.repository;
    await repository.add(const FollowRequest(tags: 'tag_other'), other.id);
    final follow = (await repository.getByTags('tag_other', other.id))!;
    addTearDown(() => repository.remove(follow.id));
    final DateTime updated = DateTime(2026);
    await repository.replace(follow.copyWith(updated: updated));

    await env.client.followServer
        .sync(force: true)
        .timeout(const Duration(seconds: 2));

    expect(
      (await repository.getByTags('tag_other', other.id))!.updated,
      updated,
    );
  });

  test('a follow\'s latest post id only increases', () async {
    await env.client.follows.create(tags: 'tag_1', type: FollowType.update);
    final follow = (await env.client.follows.getByTags(tags: 'tag_1'))!;
    addTearDown(() => env.client.follows.delete(follow.id));
    await env.client.follows.repository.replace(
      follow.copyWith(latest: 1000, thumbnail: 'newest.jpg'),
    );

    await env.client.followServer.syncWith(
      id: follow.id,
      posts: [samplePost(id: 900, preview: 'older.jpg')],
    );

    final stored = (await env.client.follows.getByTags(tags: 'tag_1'))!;
    expect(stored.latest, 1000);
    expect(stored.thumbnail, 'newest.jpg');
  });

  test('a cancelled sync ends and lets the next one run', () async {
    await env.client.follows.create(tags: 'tag_1', type: FollowType.update);
    final follow = (await env.client.follows.getByTags(tags: 'tag_1'))!;
    addTearDown(() => env.client.follows.delete(follow.id));
    final Completer<void> server = Completer();
    addTearDown(() => server.isCompleted ? null : server.complete());
    env.client.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          await server.future;
          handler.next(options);
        },
      ),
    );

    final first = env.client.followServer.sync(force: true);
    final cancelled = env.client.followServer.currentSync!..cancel();
    await first.timeout(const Duration(seconds: 2));

    server.complete();
    final next = env.client.followServer.sync(force: true);
    expect(env.client.followServer.currentSync, isNot(same(cancelled)));
    await next.timeout(const Duration(seconds: 2));
  });
}
