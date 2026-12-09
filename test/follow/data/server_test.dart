import 'dart:async';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:e1547/app/app.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/identity/identity.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/traits/traits.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notified_preferences/notified_preferences.dart';

import '../../_support/fake_e621.dart';
import '../../_support/harness.dart';
import '../../_support/posts.dart';

void main() {
  late FakeE621 fake;
  late Client client;
  late ValueNotifier<Traits> traits;
  late AppDatabase sqlite;

  setUpAll(() async {
    await initializeTestApp();
    sqlite = AppDatabase(NativeDatabase.memory());
  });

  tearDownAll(() => sqlite.close());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fake = await FakeE621.start();
    traits = ValueNotifier(
      const Traits(
        id: 1,
        userId: null,
        denylist: [],
        homeTags: '',
        avatar: null,
        perPage: null,
      ),
    );
    final identity = await IdentityRepository(
      sqlite,
    ).add(IdentityRequest(host: fake.url, username: 'tester'));
    client = Client(
      identity: identity,
      traits: traits,
      storage: AppStorage(
        preferences: await SharedPreferences.getInstance(),
        temporaryFiles: '.',
        queryCache: CachedQuery.asNewInstance()
          ..config(
            config: const GlobalQueryConfig(
              cacheDuration: Duration(milliseconds: 1),
            ),
          ),
        sqlite: sqlite,
      ),
    );
  });

  tearDown(() async {
    traits.dispose();
    await fake.stop();
  });

  test('a sync adds follows with new posts to the unseen list', () async {
    await client.follows.create(tags: 'tag_1', type: FollowType.update);
    final follow = (await client.follows.getByTags(tags: 'tag_1'))!;
    addTearDown(() => client.follows.delete(follow.id));
    await client.follows.repository.replace(
      follow.copyWith(unseen: 0, latest: 1000),
    );

    final query = client.follows.usePage(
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
    await client.followServer.sync(force: true);

    expect(await refreshed.timeout(const Duration(seconds: 2)), [follow.id]);
  });

  test('a sync ends when a pass updates no follow', () async {
    await client.follows.create(tags: 'tag_none', type: FollowType.update);
    final follow = (await client.follows.getByTags(tags: 'tag_none'))!;
    addTearDown(() => client.follows.delete(follow.id));
    final Map<String, Object?> recorded = fake.state.posts.first;
    fake.state.posts.addAll([
      for (int id = 90001; id <= 90005; id++) {...recorded, 'id': id},
    ]);

    await client.followServer
        .sync(force: true)
        .timeout(const Duration(seconds: 2));

    expect(fake.requests.where((e) => e.path == '/posts.json'), hasLength(1));
  });

  test('a forced sync resets only its own account\'s follows', () async {
    final other = await IdentityRepository(
      sqlite,
    ).add(IdentityRequest(host: fake.url, username: 'other'));
    final repository = client.follows.repository;
    await repository.add(const FollowRequest(tags: 'tag_other'), other.id);
    final follow = (await repository.getByTags('tag_other', other.id))!;
    addTearDown(() => repository.remove(follow.id));
    final DateTime updated = DateTime(2026);
    await repository.replace(follow.copyWith(updated: updated));

    await client.followServer
        .sync(force: true)
        .timeout(const Duration(seconds: 2));

    expect(
      (await repository.getByTags('tag_other', other.id))!.updated,
      updated,
    );
  });

  test('a follow\'s latest post id only increases', () async {
    await client.follows.create(tags: 'tag_1', type: FollowType.update);
    final follow = (await client.follows.getByTags(tags: 'tag_1'))!;
    addTearDown(() => client.follows.delete(follow.id));
    await client.follows.repository.replace(
      follow.copyWith(latest: 1000, thumbnail: 'newest.jpg'),
    );

    await client.followServer.syncWith(
      id: follow.id,
      posts: [samplePost(id: 900, preview: 'older.jpg')],
    );

    final stored = (await client.follows.getByTags(tags: 'tag_1'))!;
    expect(stored.latest, 1000);
    expect(stored.thumbnail, 'newest.jpg');
  });

  test('a cancelled sync ends and lets the next one run', () async {
    await client.follows.create(tags: 'tag_1', type: FollowType.update);
    final follow = (await client.follows.getByTags(tags: 'tag_1'))!;
    addTearDown(() => client.follows.delete(follow.id));
    final Completer<void> server = Completer();
    addTearDown(() => server.isCompleted ? null : server.complete());
    client.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          await server.future;
          handler.next(options);
        },
      ),
    );

    final first = client.followServer.sync(force: true);
    final cancelled = client.followServer.currentSync!..cancel();
    await first.timeout(const Duration(seconds: 2));

    server.complete();
    final next = client.followServer.sync(force: true);
    expect(client.followServer.currentSync, isNot(same(cancelled)));
    await next.timeout(const Duration(seconds: 2));
  });
}
