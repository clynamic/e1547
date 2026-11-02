import 'package:e1547/post/post.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/fake_e621.dart';
import '../../_support/fixtures.dart';
import '../../_support/harness.dart';

void main() {
  setUpAll(initializeTestApp);

  late TestEnvironment env;

  setUp(() async {
    env = await TestEnvironment.start(state: FakeE621State.seeded(posts: 6));
    env.fake.state.users.add({'id': 1014, 'name': 'uploader'});
    for (final Map<String, Object?> post in env.fake.state.posts) {
      post['uploader_id'] = 1014;
    }
  });

  tearDown(() => env.dispose());

  User uploader({
    int uploads = 6,
    int favorites = 2,
    String about = 'Draws foxes in the rain.',
    String commissions = '',
  }) => E621User.fromJson({
    ...loadFixtureList('user.json').first,
    'id': 1014,
    'name': 'uploader',
    'created_at': '2019-03-14T12:00:00.000-04:00',
    'post_upload_count': uploads,
    'favorite_count': favorites,
    'comment_count': 87,
    'profile_about': about,
    'profile_artinfo': commissions,
  });

  Future<void> show(WidgetTester tester, User user) async {
    await tester.pumpWidget(env.app(UserPage(user: user)));
    await env.settle(tester);
  }

  Finder section(String label) => find.ancestor(
    of: find.byWidgetPredicate(
      (widget) => widget is PostSectionTitle && widget.label == label,
    ),
    matching: find.byType(UserSection),
  );

  displayTest('a user page names their level, when they joined and their '
      'counts', (tester) async {
    await show(tester, uploader());

    expect(find.text('Member · joined Mar 14, 2019'), findsOneWidget);
    Finder count(String value) => find.descendant(
      of: find.byType(UserCounts),
      matching: find.text(value),
    );
    expect(count('6'), findsOneWidget);
    expect(count('2'), findsOneWidget);
    expect(count('87'), findsOneWidget);
  });

  displayTest('a user page shows what they wrote about themselves and their '
      'commissions', (tester) async {
    await show(tester, uploader(commissions: 'Open twice a year.'));

    expect(
      find.descendant(
        of: section('About'),
        matching: find.textContaining(
          'Draws foxes in the rain.',
          findRichText: true,
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: section('Commissions'),
        matching: find.textContaining('Open twice a year.', findRichText: true),
      ),
      findsOneWidget,
    );
  });

  displayTest('the uploads strip shows four uploads and opens all of them', (
    tester,
  ) async {
    await show(tester, uploader());

    await tester.scrollUntilVisible(
      find.text('All 6 uploads'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.descendant(
        of: section('Uploads'),
        matching: find.byType(PostThumbnail),
      ),
      findsNWidgets(4),
    );
    await tester.tap(find.text('All 6 uploads'));
    await env.settle(tester);

    expect(
      tester.widget<PostsPage>(find.byType(PostsPage)).params?.tags,
      'user:uploader',
    );
  });

  displayTest('the strips hold four tiles each while they load', (
    tester,
  ) async {
    await tester.pumpWidget(env.app(UserPage(user: uploader())));
    await tester.pump();

    expect(
      find.descendant(
        of: section('Uploads'),
        matching: skeletons(find.byType(PostThumbnail)),
      ),
      findsNWidgets(4),
    );
    await env.settle(tester);
  });

  displayTest('private favorites read as one line and a lock in the counts', (
    tester,
  ) async {
    env.fake.state.privateFavorites.add('uploader');
    await show(tester, uploader());

    await tester.scrollUntilVisible(
      find.text('uploader keeps their favorites private'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('uploader keeps their favorites private'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(UserCounts),
        matching: find.byIcon(Icons.lock),
      ),
      findsOneWidget,
    );
    expect(find.text('2'), findsNothing);
  });

  displayTest('a section with nothing in it leaves the page', (tester) async {
    await show(tester, uploader(favorites: 0, about: ''));

    expect(section('Uploads'), findsOneWidget);
    expect(section('Favorites'), findsNothing);
    expect(section('About'), findsNothing);
  });

  displayTest('a profile lists the fields of its user and leaves '
      'out empty counts', (tester) async {
    await show(
      tester,
      E621User.fromJson({
        ...loadFixtureList('user.json').first,
        'id': 1014,
        'name': 'uploader',
        'post_upload_count': 1,
        'favorite_count': 2,
        'pool_version_count': 0,
        'wiki_page_version_count': 31,
        'upload_karma': 12,
        'upload_slots': 7,
        'positive_feedback_count': 3,
        'negative_feedback_count': 1,
        'can_approve_posts': true,
        'is_verified': false,
      }),
    );

    Finder tile(String title) => find.ancestor(
      of: find.text(title, skipOffstage: false),
      matching: find.byType(UserInfoTile, skipOffstage: false),
    );
    Finder shown(String title, String value) => find.descendant(
      of: tile(title),
      matching: find.text(value, skipOffstage: false),
    );

    expect(shown('wiki edits', '31'), findsOneWidget);
    expect(tile('pool edits'), findsNothing);
    expect(shown('upload karma', '12'), findsOneWidget);
    expect(shown('upload slots', '7'), findsOneWidget);
    expect(
      shown('feedback', '3 positive, 0 neutral, 1 negative'),
      findsOneWidget,
    );
    expect(shown('permissions', 'approve posts'), findsOneWidget);
    expect(shown('status', 'unactivated'), findsOneWidget);
  });

  displayTest('a user opened by number waits as their page', (tester) async {
    await tester.runAsync(
      () => tester.pumpWidget(env.app(const UserLoadingPage(3044))),
    );

    expect(skeletons(find.byType(UserCounts)), findsOneWidget);
    await env.settle(tester);
    expect(skeletons(find.byType(UserCounts)), findsNothing);
    expect(find.text('user_34'), findsWidgets);
  });

  displayTest('a user that does not exist says there is none', (tester) async {
    await tester.runAsync(
      () => tester.pumpWidget(env.app(const UserLoadingPage(999999))),
    );
    await env.settle(tester);

    expect(find.text('There is no such user'), findsOneWidget);
  });
}
