import 'package:dio/dio.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/client.dart';
import '../../_support/fake_e621.dart';
import '../../_support/fixtures.dart';
import '../../_support/harness.dart';

void main() {
  late FakeE621 fake;
  late UserClient client;

  setUpAll(initializeTestApp);

  setUp(() async {
    fake = await FakeE621.start();
    client = UserClient(dio: dioFor(fake));
  });

  tearDown(() => fake.stop());

  test('maps a recorded user onto the model', () async {
    final recorded = loadFixtureList('users.json').first;

    final user = await client.get(id: recorded['id']! as int);

    expect(user.id, recorded['id']);
    expect(user.name, recorded['name']);
    expect(user.stats?.levelString, recorded['level_string']);
  });

  test('reads a user by name', () async {
    final recorded = loadFixtureList('users.json').first;

    final user = await client.getByName(name: recorded['name']! as String);

    expect(user.id, recorded['id']);
  });

  group('names', () {
    late UserClient users;

    setUp(() {
      final Dio dio = dioFor(fake)..queryCache = CachedQuery.asNewInstance();
      users = UserClient(dio: dio);
    });

    int asked(String name) =>
        fake.requests.where((e) => e.path == '/users/$name.json').length;

    test(
      'a user a search found answers a lookup by name in any case',
      () async {
        await users.useSearch(name: 'user').fetch();

        final PartialUser? user =
            (await users.usePartialByName(name: 'USER_35').fetch()).data;

        expect(user?.name, 'user_35');
        expect(asked('USER_35'), 0);
      },
    );

    test('a lookup by an unknown name asks e621 once', () async {
      await users.usePartialByName(name: 'user_34').fetch();
      final PartialUser? user =
          (await users.usePartialByName(name: 'user_34').fetch()).data;

      expect(user?.id, 3044);
      expect(asked('user_34'), 1);
    });
  });

  test('looks users up by the start of their name, most uploads first, ten '
      'at a time', () async {
    await client.search(name: 'user', limit: 10);

    expect(fake.requests.last.path, '/users.json');
    expect(
      fake.requests.last.query,
      allOf(
        containsPair('search[name_matches]', 'user*'),
        containsPair('search[order]', 'post_upload_count'),
        containsPair('limit', '10'),
      ),
    );
  });

  test('a lookup waits for three letters, wildcards not counted', () {
    expect(userLookupReady('us'), isFalse);
    expect(userLookupReady('us*'), isFalse);
    expect(userLookupReady('use'), isTrue);
  });
}
