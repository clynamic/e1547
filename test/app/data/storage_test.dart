import 'dart:io';

import 'package:drift/native.dart';
import 'package:e1547/app/app.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/identity/identity.dart';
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
}
