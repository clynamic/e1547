import 'package:e1547/follow/follow.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/fixtures.dart';
import '../../_support/harness.dart';

void main() {
  test('the facts name the category and count the posts', () {
    expect(
      tagSheetFacts(
        const TagPreview(name: 'riolu', category: 5, postCount: 9800),
      ),
      'Species · 9.8K posts',
    );
    expect(
      tagSheetFacts(const TagPreview(name: 'lone', category: 0, postCount: 1)),
      'General · 1 post',
    );
    expect(tagSheetFacts(null), '');
  });

  test('the status line counts what a tag hides and what is new', () {
    expect(tagHiddenWords(6), 'Hides 6 posts in this search.');
    expect(tagHiddenWords(1), 'Hides 1 post in this search.');
    expect(tagHiddenWords(0), isNull);
    expect(tagHiddenWords(null), isNull);
  });

  test('a tag is blacklisted first, then subscribed or saved', () {
    Follow follow(String tags, FollowType type) => Follow(
      id: tags.length,
      tags: tags,
      title: null,
      alias: null,
      type: type,
      latest: null,
      unseen: null,
      thumbnail: null,
      updated: null,
    );
    final List<Follow> follows = [
      follow('riolu', FollowType.notify),
      follow('solo', FollowType.bookmark),
      follow('spider', FollowType.update),
      follow('riolu solo', FollowType.update),
    ];
    TagStatus? of(String tag) =>
        tagStatusOf(tag, follows: follows, denylist: const ['spider']);

    expect(of('riolu'), TagStatus.subscribed);
    expect(of('solo'), TagStatus.saved);
    expect(of('spider'), TagStatus.blacklisted);
    expect(of('aura'), isNull);
  });

  group('the tag sheet', () {
    setUpAll(initializeTestApp);

    late TestEnvironment env;

    setUp(() async => env = await TestEnvironment.start(signedIn: true));

    tearDown(() => env.dispose());

    void seed() {
      env.fake.state.tags.add({
        'id': 990001,
        'name': 'riolu',
        'category': 5,
        'post_count': 9800,
        'implies': ['pokemon_(species)'],
      });
      final Map<String, Object?> wiki = loadFixtureList(
        'wiki_pages.json',
      ).first;
      env.fake.state.wikis.add({
        ...wiki,
        'id': 990001,
        'title': 'riolu',
        'body': 'A small fighter.\n\nh4.Appearance\nBlue fur.',
        'other_names': ['riolu_(pokemon)'],
      });
    }

    Future<void> open(
      WidgetTester tester,
      String tag, {
      PostParamsController? params,
      ThemeData? theme,
    }) async {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(
        () => tester.pumpWidget(
          env.app(
            ChangeNotifierProvider<PostParamsController?>.value(
              value: params,
              child: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showTagSheet(context, tag: tag),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            theme: theme,
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await env.settle(tester, animating: true);
    }

    displayTest('the sheet names the tag, then its actions and its wiki', (
      tester,
    ) async {
      seed();
      await open(tester, 'riolu');

      expect(find.text('riolu'), findsOneWidget);
      expect(find.text('Species · 9.8K posts'), findsOneWidget);
      expect(find.text('Blacklist'), findsOneWidget);
      expect(find.text('Subscribe'), findsOneWidget);
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('WIKI'), findsOneWidget);
      expect(find.text('A small fighter.', findRichText: true), findsOneWidget);
      expect(find.text('APPEARANCE'), findsOneWidget);
      expect(find.text('IMPLIES'), findsOneWidget);
      expect(
        find.widgetWithText(QueryChip, 'pokemon (species)'),
        findsOneWidget,
      );
      expect(find.text('OTHER NAMES'), findsOneWidget);
      expect(find.widgetWithText(QueryChip, 'riolu (pokemon)'), findsOneWidget);
    });

    displayTest('the sheet writes in the text style of the app theme', (
      tester,
    ) async {
      seed();
      final ThemeData theme = ThemeData(brightness: Brightness.dark);
      await open(tester, 'riolu', theme: theme);

      final TextStyle style = tester
          .widget<RichText>(
            find
                .descendant(
                  of: find.byType(TagSheetHeader),
                  matching: find.byType(RichText),
                )
                .first,
          )
          .text
          .style!;
      expect(style.color, theme.textTheme.bodyMedium!.color);
      expect(style.fontFamily, theme.textTheme.bodyMedium!.fontFamily);
    });

    double screenHeight(WidgetTester tester) =>
        tester.view.physicalSize.height / tester.view.devicePixelRatio;

    Future<void> dragSheet(WidgetTester tester, double share) async {
      final double height = screenHeight(tester);
      final TestGesture finger = await tester.startGesture(
        tester.getCenter(find.byType(TagSheetHeader)),
      );
      for (int i = 0; i < 10; i++) {
        await finger.moveBy(Offset(0, -height * share / 10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(milliseconds: 200));
      await finger.up();
      await tester.pumpAndSettle();
    }

    displayTest('a sheet let go between its heights settles at the nearer '
        'one', (tester) async {
      seed();
      await open(tester, 'riolu');
      double top() => tester.getTopLeft(find.byType(SheetGrip)).dy;
      final double half = top();

      await dragSheet(tester, 0.1);
      expect(top(), closeTo(half, 1));

      await dragSheet(tester, 0.4);
      expect(top(), closeTo(0, 1));
    });

    displayTest('a sheet dragged up stops under the status bar and its list '
        'ends at the bottom of the screen', (tester) async {
      final FakeViewPadding statusBar = FakeViewPadding(
        top: 24 * tester.view.devicePixelRatio,
      );
      tester.view.padding = statusBar;
      tester.view.viewPadding = statusBar;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      seed();
      await open(tester, 'riolu');

      await dragSheet(tester, 0.6);

      expect(tester.getTopLeft(find.byType(SheetGrip)).dy, closeTo(24, 1));
      expect(
        tester.getBottomLeft(find.byType(ListView)).dy,
        closeTo(screenHeight(tester), 1),
      );
    });

    displayTest('the thumbnails in a wiki arrive in one request', (
      tester,
    ) async {
      seed();
      final Map<String, Object?> post = loadFixtureList('posts.json').first;
      env.fake.state.posts.addAll([
        {...post, 'id': 990011},
        {...post, 'id': 990012},
      ]);
      env.fake.state.wikis.last['body'] = 'Look:\nthumb #990011 thumb #990012';
      final int before = env.fake.requests.length;

      await open(tester, 'riolu');

      expect(
        tester
            .widgetList<PostRelationPreview>(find.byType(PostRelationPreview))
            .map((e) => e.id),
        [990011, 990012],
      );
      expect(
        env.fake.requests.skip(before).where((e) => e.path == '/posts.json'),
        hasLength(1),
      );
    });

    displayTest('Subscribe follows the tag and Subscribed lets it go', (
      tester,
    ) async {
      seed();
      await open(tester, 'riolu');

      await tester.tap(find.text('Subscribe'));
      await env.settle(tester, animating: true);

      Future<Follow?> follow() => tester.runAsync<Follow?>(
        () => env.client.follows.getByTags(tags: 'riolu'),
      );
      expect((await follow())?.type, FollowType.update);
      expect(find.text('Subscribed'), findsOneWidget);
      expect(find.text('Blacklist'), findsNothing);

      await tester.tap(find.text('Subscribed'));
      await env.settle(tester, animating: true);

      expect(await follow(), isNull);
      expect(find.text('Subscribe'), findsOneWidget);
    });

    displayTest('a tag subscribed in another case shows as subscribed', (
      tester,
    ) async {
      seed();
      await tester.runAsync(
        () => env.client.follows.create(tags: 'Riolu', type: FollowType.update),
      );
      await open(tester, 'riolu');

      expect(find.text('Subscribed'), findsOneWidget);
    });

    displayTest('a subscribed tag says what is new in the Timeline', (
      tester,
    ) async {
      seed();
      await tester.runAsync(() async {
        await env.client.follows.create(tags: 'riolu', type: FollowType.update);
        final Follow follow = (await env.client.follows.getByTags(
          tags: 'riolu',
        ))!;
        await env.client.follows.repository.replace(follow.copyWith(unseen: 2));
      });
      await open(tester, 'riolu');

      expect(find.text('2 new posts in your Timeline'), findsOneWidget);
    });

    displayTest('Blacklist adds the tag to the blacklist and only Blacklisted '
        'shows', (tester) async {
      seed();
      env.fake.state.user['name'] = 'tester';
      await open(tester, 'riolu');

      await tester.tap(find.text('Blacklist'));
      await env.settle(tester, animating: true);

      expect(env.client.traits.value.denylist, contains('riolu'));
      expect(find.text('Blacklisted'), findsOneWidget);
      expect(find.text('Subscribe'), findsNothing);

      await tester.tap(find.text('Blacklisted'));
      await env.settle(tester, animating: true);

      expect(env.client.traits.value.denylist, isNot(contains('riolu')));
      expect(find.text('Blacklist'), findsOneWidget);
    });

    String? opened(WidgetTester tester) => tester
        .widgetList<PostsPage>(find.byType(PostsPage))
        .lastOrNull
        ?.params
        ?.tags;

    displayTest('Add and Exclude open the search with the tag in or out', (
      tester,
    ) async {
      seed();
      final PostParamsController params = PostParamsController(
        initial: const PostParams(tags: 'solo'),
      );
      addTearDown(params.dispose);

      await open(tester, 'riolu', params: params);
      await tester.tap(find.text('Add'));
      await env.settle(tester, animating: true);
      expect(opened(tester), 'solo riolu');

      await open(tester, 'riolu', params: params);
      await tester.tap(find.text('Exclude'));
      await env.settle(tester, animating: true);
      expect(opened(tester), 'solo -riolu');

      await open(tester, 'riolu', params: params);
      await tester.tap(find.text('Search'));
      await env.settle(tester, animating: true);
      expect(opened(tester), 'riolu');
    });

    displayTest('outside a search the sheet offers Search alone', (
      tester,
    ) async {
      seed();
      await open(tester, 'riolu');

      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Add'), findsNothing);
      expect(find.text('Exclude'), findsNothing);
    });

    displayTest('a metatag has no status and no wiki', (tester) async {
      await open(tester, 'order:score');

      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Blacklist'), findsNothing);
      expect(find.text('WIKI'), findsNothing);
      expect(
        env.fake.requests.where((e) => e.path.startsWith('/wiki_pages')),
        isEmpty,
      );
    });
  });
}
