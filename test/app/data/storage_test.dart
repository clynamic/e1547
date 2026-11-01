import 'dart:io';

import 'package:drift/native.dart';
import 'package:e1547/app/app.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/identity/identity.dart';
import 'package:e1547/traits/traits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late File file;

  setUp(() async {
    final Directory directory = await Directory.systemTemp.createTemp();
    addTearDown(() => directory.delete(recursive: true));
    file = File('${directory.path}/app.db');
  });

  test('upgrading collapses whitespace in follow tags', () async {
    final AppDatabase old = AppDatabase(NativeDatabase(file));
    final int identity = (await IdentityRepository(
      old,
    ).add(const IdentityRequest(host: 'e621.net', username: 'tester'))).id;
    final FollowRepository repository = FollowRepository(database: old);
    await repository.add(const FollowRequest(tags: 'cat'), identity);
    await repository.add(const FollowRequest(tags: 'cat\r'), identity);
    await repository.add(const FollowRequest(tags: 'dog\r\n bird'), identity);
    await old.customStatement('DROP INDEX histories_visited');
    await old.customStatement(
      'ALTER TABLE follows_identities_table DROP COLUMN pin',
    );
    await old.customStatement('PRAGMA user_version = 9');
    await old.close();

    final AppDatabase upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);

    expect(
      (await FollowRepository(
        database: upgraded,
      ).all(identity: identity)).map((e) => e.tags),
      unorderedEquals(['cat', 'dog bird']),
    );
  });

  test('upgrading adds the history visit time index', () async {
    final AppDatabase old = AppDatabase(NativeDatabase(file));
    await old.customStatement('DROP INDEX histories_visited');
    await old.customStatement(
      'ALTER TABLE follows_identities_table DROP COLUMN pin',
    );
    await old.customStatement('PRAGMA user_version = 10');
    await old.close();

    final AppDatabase upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);

    expect(
      await upgraded
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND name = 'histories_visited'",
          )
          .get(),
      hasLength(1),
    );
  });

  test('upgrading a database with pins keeps its searches and pins', () async {
    final AppDatabase old = AppDatabase(NativeDatabase(file));
    final int identity = (await IdentityRepository(
      old,
    ).add(const IdentityRequest(host: 'e621.net', username: 'tester'))).id;
    await TraitsRepository(
      old,
    ).add(TraitsRequest(identity: identity, homeTags: 'score:>=20'));
    final FollowRepository repository = FollowRepository(database: old);
    await repository.add(const FollowRequest(tags: 'cat'), identity);
    final Follow follow = (await repository.all(identity: identity)).single;
    await repository.pin(follow.id, identity, true);
    await old.customStatement('PRAGMA user_version = 11');
    await old.close();

    final AppDatabase upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    final FollowRepository follows = FollowRepository(database: upgraded);

    expect(
      (await follows.all(identity: identity)).map((e) => e.tags),
      ['cat'],
    );
    expect(await follows.pins(identity), [follow.id]);
  });

  group('pinHomeSearches', () {
    late AppDatabase database;

    setUp(() => database = AppDatabase(NativeDatabase.memory()));

    tearDown(() => database.close());

    Future<int> account(String name, String homeTags) async {
      final Identity identity = await IdentityRepository(
        database,
      ).add(IdentityRequest(host: 'https://e621.net', username: name));
      await TraitsRepository(
        database,
      ).add(TraitsRequest(identity: identity.id, homeTags: homeTags));
      return identity.id;
    }

    test('Home tags become a pinned Home search for their account', () async {
      final FollowRepository follows = FollowRepository(database: database);
      final int scored = await account('scored', 'score:>=20');
      final int empty = await account('empty', '');
      final int saved = await account('saved', 'rating:s');
      await follows.add(
        const FollowRequest(
          tags: 'rating:s',
          title: 'Safe',
          type: FollowType.bookmark,
        ),
        saved,
      );

      await database.pinHomeSearches();

      final List<Follow> home = await follows.all(identity: scored);
      expect(home.map((e) => (e.tags, e.title, e.type)), [
        ('score:>=20', 'Home', FollowType.bookmark),
      ]);
      expect(await follows.pins(scored), [home.single.id]);

      expect(await follows.all(identity: empty), isEmpty);
      expect(await follows.pins(empty), isEmpty);

      final List<Follow> kept = await follows.all(identity: saved);
      expect(kept.map((e) => e.title), ['Safe']);
      expect(await follows.pins(saved), [kept.single.id]);
    });
  });
}
