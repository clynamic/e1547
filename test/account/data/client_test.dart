import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';

void main() {
  late TestEnvironment env;

  setUpAll(initializeTestApp);

  setUp(() async => env = await TestEnvironment.start());

  tearDown(() => env.dispose());

  test('checks availability with a single post listing', () async {
    await env.client.accounts.available();

    final request = env.fake.requests.singleWhere(
      (e) => e.path == '/posts.json',
    );
    expect(request.method, 'HEAD');
    expect(request.query, {'limit': '1'});
  });

  test('pulling the account keeps the reader id and blacklist', () async {
    env.fake.state.user['blacklisted_tags'] = 'tag_1\ntag_2';
    await env.signIn(
      username: env.fake.state.user['name']! as String,
      credentials: true,
    );

    await env.client.accounts.pull();

    expect(env.traits.value.userId, env.fake.state.user['id']);
    expect(env.traits.value.denylist, ['tag_1', 'tag_2']);
  });
}
