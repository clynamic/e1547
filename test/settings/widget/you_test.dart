import 'package:e1547/app/app.dart';
import 'package:e1547/identity/identity.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:e1547/traits/traits.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/single_child_widget.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';

void main() {
  test('appearance names the theme, the tiles to a row and the hand', () {
    expect(
      appearanceWords(theme: AppTheme.blue, columns: 3, hand: Handedness.left),
      'Navy · three to a row · left hand',
    );
    expect(
      appearanceWords(theme: AppTheme.dark, columns: 2, hand: Handedness.right),
      'Dark · two to a row · right hand',
    );
  });

  test('viewing leads with upvoting while it is on', () {
    expect(
      viewingWords(upvote: true, muted: true),
      'Upvote on favorite · videos start muted',
    );
    expect(
      viewingWords(upvote: false, muted: false),
      'Videos start with sound',
    );
  });

  test('privacy names what unlocks the app and the recent apps state', () {
    expect(
      privacyWords(pin: false, biometric: false, secure: false),
      'No PIN · shows in recent apps',
    );
    expect(
      privacyWords(pin: true, biometric: true, secure: true),
      'PIN or fingerprint · hidden from recent apps',
    );
    expect(
      privacyWords(pin: false, biometric: true, secure: null),
      'Fingerprint',
    );
  });

  test('advanced adds the errors of today when there are any', () {
    expect(advancedWords(0), 'Logs · backup');
    expect(advancedWords(3), 'Logs · backup · 3 errors today');
  });

  setUpAll(initializeTestApp);

  late TestEnvironment env;

  Future<void> show(
    WidgetTester tester, {
    List<SingleChildWidget> providers = const [],
  }) async {
    await tester.runAsync(
      () => tester.pumpWidget(env.app(const YouPage(), providers: providers)),
    );
    await env.settle(tester);
  }

  group('signed in', () {
    tearDown(() => env.dispose());

    setUp(() async {
      env = await TestEnvironment.start(username: 'user_34', signedIn: true);
      final Map<String, Object?> user = env.fake.state.user;
      user['favorite_count'] = 1284;
      user['post_upload_count'] = 12;
      user['comment_count'] = 87;
      user['forum_post_count'] = 9;
    });

    displayTest('the account is the title, with its level and site', (
      tester,
    ) async {
      await show(tester);

      final String host = linkToDisplay(env.client.identity.host);
      expect(find.text('user_34'), findsOneWidget);
      expect(find.text('Member · $host'), findsOneWidget);
      expect(find.byTooltip('Switch account'), findsOneWidget);
    });

    displayTest('the counts read the account\'s numbers', (tester) async {
      await show(tester);

      for (final (String label, String count) in [
        ('Favorites', '1,284'),
        ('Uploads', '12'),
        ('Comments', '87'),
        ('Forum', '9'),
      ]) {
        expect(
          tester.getCenter(find.text(count)).dx,
          tester.getCenter(find.text(label)).dx,
          reason: label,
        );
      }
    });
    for (final (String part, Finder Function() target) in [
      ('name', () => find.text('user_34')),
      ('avatar', () => find.byType(Avatar)),
    ]) {
      displayTest('the $part opens your own page', (tester) async {
        await show(tester);

        await tester.tap(target());
        await env.settle(tester, animating: true);

        expect(
          tester.widget<UserLoadingPage>(find.byType(UserLoadingPage)).name,
          'user_34',
        );
      });
    }

    displayTest('the forum count opens the forum posts you wrote', (
      tester,
    ) async {
      await show(tester);

      await tester.tap(find.text('Forum'));
      await env.settle(tester, animating: true);

      expect(
        tester.widget<TopicsPage>(find.byType(TopicsPage)).search,
        const ForumSearch(searchIn: ForumSearchIn.posts, author: 'user_34'),
      );
    });

    displayTest('the switch lists each account and a tap moves to it', (
      tester,
    ) async {
      final IdentityClient identities = IdentityClient(database: env.sqlite);
      final TraitsClient traits = TraitsClient(database: env.sqlite);
      addTearDown(identities.dispose);
      addTearDown(traits.dispose);
      late final Identity other;
      await tester.runAsync(() async {
        await identities.activate(env.client.identity.id);
        other = await identities.add(
          IdentityRequest(host: env.fake.url, username: 'user_35'),
        );
        await tester.pumpWidget(
          env.app(
            const YouPage(),
            providers: [
              ChangeNotifierProvider<IdentityClient>.value(value: identities),
              ChangeNotifierProvider<TraitsClient>.value(value: traits),
            ],
          ),
        );
      });
      await env.settle(tester);

      await tester.tap(find.byTooltip('Switch account'));
      await env.settle(tester, animating: true);
      final Finder current = find.ancestor(
        of: find.text('user_34'),
        matching: find.byType(AccountRow),
      );
      expect(
        find.descendant(of: current, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
      expect(find.widgetWithText(AccountRow, 'user_35'), findsOneWidget);

      await tester.tap(find.widgetWithText(AccountRow, 'user_35'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await env.settle(tester, animating: true);

      expect(identities.identity.id, other.id);
    });
  });

  group('guest', () {
    tearDown(() => env.dispose());

    setUp(() async => env = await TestEnvironment.start());

    late IdentityClient identities;

    Future<void> showGuest(WidgetTester tester) async {
      identities = IdentityClient(database: env.sqlite);
      addTearDown(identities.dispose);
      await tester.runAsync(() => identities.activate(env.client.identity.id));
      await show(
        tester,
        providers: [
          ChangeNotifierProvider<IdentityClient>.value(value: identities),
          ChangeNotifierProvider<TraitsClient>.value(
            value: TraitsClient(database: env.sqlite),
          ),
        ],
      );
    }

    displayTest('a guest is Guest, with its site and a way to sign in', (
      tester,
    ) async {
      await showGuest(tester);

      final String host = linkToDisplay(env.client.identity.host);
      expect(find.text('Guest'), findsOneWidget);
      expect(find.text('Browsing $host'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Videos start muted'), findsOneWidget);
    });

    displayTest('a guest with a saved account can switch back to it', (
      tester,
    ) async {
      await showGuest(tester);
      expect(find.byTooltip('Switch account'), findsNothing);

      late final Identity saved;
      await tester.runAsync(() async {
        saved = await identities.add(
          IdentityRequest(host: env.fake.url, username: 'user_35'),
        );
      });
      await env.settle(tester);

      await tester.tap(find.byTooltip('Switch account'));
      await env.settle(tester, animating: true);
      await tester.tap(find.widgetWithText(AccountRow, 'user_35'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await env.settle(tester, animating: true);

      expect(identities.identity.id, saved.id);
    });
  });
}
