import 'package:e1547/app/app.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';

void main() {
  test('each feed searches its own query', () {
    expect(browseFeedTags(BrowseFeed.latest, PopularScale.day), '');
    expect(browseFeedTags(BrowseFeed.hot, PopularScale.day), 'order:rank');
    expect(
      browseFeedTags(BrowseFeed.popular, PopularScale.month),
      'order:score date:month',
    );
  });

  group('BrowseHeader', () {
    late TestEnvironment env;

    setUpAll(initializeTestApp);

    setUp(() async => env = await TestEnvironment.start());

    tearDown(() => env.dispose());

    int toggles = 0;

    Future<List<(BrowseFeed, PopularScale)>> show(
      WidgetTester tester, {
      required bool picking,
      BrowseFeed feed = BrowseFeed.hot,
    }) async {
      final List<(BrowseFeed, PopularScale)> picked = [];
      toggles = 0;
      await tester.pumpWidget(
        env.app(
          Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  BrowseHeader(
                    feed: feed,
                    scale: PopularScale.week,
                    picking: picking,
                    onToggle: () => toggles++,
                  ),
                  BrowseFeedPicker(
                    feed: feed,
                    scale: PopularScale.week,
                    picking: picking,
                    onPick: (feed, scale) => picked.add((feed, scale)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      return picked;
    }

    displayTest('the header names the current feed', (tester) async {
      await show(tester, picking: false);

      expect(find.text('Hot'), findsOneWidget);
      expect(find.text('Latest'), findsNothing);
    });

    displayTest('Popular shows its period under the name', (tester) async {
      await show(tester, picking: false, feed: BrowseFeed.popular);

      expect(find.text('This week'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('This week')).dy,
        greaterThan(tester.getBottomLeft(find.text('Popular')).dy - 1),
      );
    });

    displayTest('the whole header row opens the feeds', (tester) async {
      await show(tester, picking: false);

      final Rect header = tester.getRect(find.byType(BrowseHeader));
      final double width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      await tester.tapAt(Offset(width - 20, header.center.dy));

      expect(toggles, 1);
    });

    displayTest('each feed card shows the icon of its feed', (tester) async {
      await show(tester, picking: true);

      for (final BrowseFeed feed in BrowseFeed.values) {
        expect(
          find.descendant(
            of: find.widgetWithText(BrowseFeedCard, feed.label),
            matching: find.byIcon(feed.icon),
          ),
          findsOneWidget,
        );
      }
    });

    displayTest('unfolded, the feeds keep their order and check the current', (
      tester,
    ) async {
      await show(tester, picking: true, feed: BrowseFeed.popular);

      final Finder cards = find.byType(BrowseFeedCard);
      expect(tester.widgetList<BrowseFeedCard>(cards).map((e) => e.feed), [
        BrowseFeed.hot,
        BrowseFeed.latest,
        BrowseFeed.popular,
        BrowseFeed.timeline,
      ]);
      expect(
        [
          for (final BrowseFeedCard card in tester.widgetList<BrowseFeedCard>(
            cards,
          ))
            if (find
                .descendant(
                  of: find.byWidget(card),
                  matching: find.byIcon(Icons.check),
                )
                .evaluate()
                .isNotEmpty)
              card.feed,
        ],
        [BrowseFeed.popular],
      );
    });

    displayTest('a tapped feed is picked with the current period', (
      tester,
    ) async {
      final picked = await show(tester, picking: true);

      await tester.tap(find.text('Latest'));

      expect(picked, [(BrowseFeed.latest, PopularScale.week)]);
    });

    displayTest('a tapped period picks Popular for that period', (
      tester,
    ) async {
      final picked = await show(tester, picking: true);

      await tester.tap(find.text('Day'));

      expect(picked, [(BrowseFeed.popular, PopularScale.day)]);
    });

    Future<Settings> showPage(
      WidgetTester tester, {
      BrowseFeed? feed,
      bool settled = true,
    }) async {
      if (feed != null) env.settings.browseFeed.value = feed;
      await tester.pumpWidget(
        env.app(const BrowsePage(), theme: AppTheme.dark.data),
      );
      if (settled) await env.settle(tester);
      return env.settings;
    }

    displayTest('tapping the dimmed feed folds the picker', (tester) async {
      await showPage(tester);
      await tester.tap(find.text('Latest'));
      await tester.pumpAndSettle();
      expect(find.byType(BrowseFeedCard), findsNWidgets(4));

      await tester.tapAt(
        tester.getBottomLeft(find.byType(Scaffold)) + const Offset(20, -20),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BrowseFeedCard), findsNothing);
    });

    displayTest('a picked feed is remembered', (tester) async {
      final Settings settings = await showPage(tester);
      await tester.tap(find.text('Latest'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hot'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();

      expect(settings.browseFeed.value, BrowseFeed.hot);
      expect(find.byType(BrowseFeedCard), findsNothing);
    });

    displayTest('Timeline without follows says it has no tags', (tester) async {
      await show(tester, picking: true);

      expect(find.text('No tags'), findsOneWidget);
    });

    displayTest('the timeline loads behind feed skeletons', (tester) async {
      await env.client.follows.create(tags: 'tag_32', type: FollowType.update);

      await showPage(tester, feed: BrowseFeed.timeline, settled: false);
      await tester.pump();

      expect(find.byType(PostFeedSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await env.settle(tester);
    });

    displayTest('a timeline post shows its artist, comments and description', (
      tester,
    ) async {
      await env.client.follows.create(tags: 'tag_32', type: FollowType.update);

      await showPage(tester, feed: BrowseFeed.timeline);

      final Finder first = find.byType(PostFeedTile).first;
      expect(tester.widget<PostFeedTile>(first).post.id, 1000);
      Finder inFirst(Finder finder) =>
          find.descendant(of: first, matching: finder);
      expect(inFirst(find.text('tag 32')), findsOneWidget);
      expect(inFirst(find.text('450')), findsOneWidget);
      expect(
        inFirst(find.textContaining('Recorded text with', findRichText: true)),
        findsOneWidget,
      );
    });

    displayTest('a timeline post opens on its own', (tester) async {
      await env.client.follows.create(tags: 'tag_32', type: FollowType.update);
      await showPage(tester, feed: BrowseFeed.timeline);

      await tester.tap(find.byType(PostImageTile).first);
      await env.settle(tester, animating: true);

      expect(find.byType(PostFullscreenGallery), findsNothing);
      expect(
        tester.widget<PostFullscreen>(find.byType(PostFullscreen)).post.id,
        1000,
      );
    });
  });

  group('pinned saved searches', () {
    late TestEnvironment env;

    setUpAll(initializeTestApp);

    setUp(() async => env = await TestEnvironment.start());

    tearDown(() => env.dispose());

    Future<Map<String, int>> seed(WidgetTester tester) async =>
        (await tester.runAsync(() async {
          final follows = env.client.follows;
          await follows.create(
            tags: 'score:>=20',
            type: FollowType.bookmark,
            title: 'Home',
          );
          await follows.create(
            tags: 'order:score date:week',
            type: FollowType.bookmark,
            title: 'Weekly best',
          );
          await follows.create(tags: 'tag_3', type: FollowType.bookmark);
          return {
            for (final Follow follow in await follows.all())
              follow.title ?? follow.tags: follow.id,
          };
        }))!;

    Future<void> showPage(WidgetTester tester) async {
      await tester.pumpWidget(
        env.app(const BrowsePage(), theme: AppTheme.dark.data),
      );
      await env.settle(tester);
    }

    Future<void> unfold(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    Future<void> pin(WidgetTester tester, List<int?> ids) =>
        tester.runAsync(() async {
          for (final int? id in ids) {
            await env.client.follows.pin(id!, true);
          }
        });

    Future<List<int>> pins(WidgetTester tester) async =>
        (await tester.runAsync(env.client.follows.pins))!;

    String? lastPostTags() => env.fake.requests
        .where((e) => e.path == '/posts.json')
        .lastOrNull
        ?.query['tags'];

    displayTest('pinned searches follow the feeds in the order they were '
        'pinned', (tester) async {
      final ids = await seed(tester);
      await pin(tester, [ids['Weekly best'], ids['Home']]);
      await showPage(tester);
      await unfold(tester, 'Latest');

      expect(find.text('PINNED SAVED SEARCHES'), findsOneWidget);
      expect(
        tester
            .widgetList<PickerCard>(find.byType(PickerCard))
            .map((e) => e.title),
        ['Hot', 'Latest', 'Popular', 'Timeline', 'Weekly best', 'Home'],
      );
    });

    displayTest('a pinned search opens as the feed under its name', (
      tester,
    ) async {
      final ids = await seed(tester);
      await pin(tester, [ids['Home']]);
      await showPage(tester);
      await unfold(tester, 'Latest');

      await tester.tap(find.text('Home'));
      await env.settle(tester);

      expect(env.settings.browsePinned.value, ids['Home']);
      expect(find.byType(PickerCard), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(lastPostTags(), contains('score:>=20'));
    });

    displayTest('picking a feed leaves the pinned search', (tester) async {
      final ids = await seed(tester);
      await pin(tester, [ids['Home']]);
      env.settings.browsePinned.value = ids['Home'];
      await showPage(tester);
      await unfold(tester, 'Home');

      await tester.tap(find.text('Hot'));
      await env.settle(tester);

      expect(env.settings.browsePinned.value, isNull);
      expect(find.text('Hot'), findsOneWidget);
      expect(lastPostTags(), contains('order:rank'));
    });

    displayTest('a pinned search that is gone leaves Browse on its feed', (
      tester,
    ) async {
      await seed(tester);
      env.settings.browseFeed.value = BrowseFeed.hot;
      env.settings.browsePinned.value = 999;
      await showPage(tester);

      expect(find.text('Hot'), findsOneWidget);
      expect(lastPostTags(), contains('order:rank'));
    });

    displayTest('the way to pin waits for a saved search', (tester) async {
      await showPage(tester);
      await unfold(tester, 'Latest');
      expect(find.text('Pin a saved search'), findsNothing);

      await seed(tester);
      await env.settle(tester);

      expect(find.text('Pin a saved search'), findsOneWidget);
    });

    Map<String, bool> sheetRows(WidgetTester tester) => {
      for (final BrowsePinRow row in tester.widgetList<BrowsePinRow>(
        find.byType(BrowsePinRow),
      ))
        row.follow.tags: row.pinned,
    };

    displayTest('the pin sheet ticks pinned searches and pins a tapped one '
        'last', (tester) async {
      final ids = await seed(tester);
      await pin(tester, [ids['tag_3']]);
      await showPage(tester);
      await unfold(tester, 'Latest');
      await tester.tap(find.text('Pin a saved search'));
      await env.settle(tester, animating: true);

      expect(find.text('Filter 3 saved searches'), findsOneWidget);
      expect(sheetRows(tester), {
        'score:>=20': false,
        'order:score date:week': false,
        'tag_3': true,
      });

      await tester.tap(find.widgetWithText(BrowsePinRow, 'Home'));
      await env.settle(tester, animating: true);

      expect(await pins(tester), [ids['tag_3'], ids['Home']]);
      expect(sheetRows(tester)['score:>=20'], isTrue);
    });

    displayTest('a long pull down on a full pin sheet closes it', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (int i = 0; i < 12; i++) {
          await env.client.follows.create(
            tags: 'tag_$i',
            type: FollowType.bookmark,
          );
        }
      });
      await showPage(tester);
      await unfold(tester, 'Latest');
      await tester.tap(find.text('Pin a saved search'));
      await env.settle(tester, animating: true);

      final TestGesture finger = await tester.startGesture(
        tester.getCenter(find.byType(BrowsePinRow).first),
      );
      for (int i = 0; i < 40; i++) {
        await finger.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await finger.up();
      await tester.pumpAndSettle();

      expect(find.byType(BrowsePinsSheet), findsNothing);
    });

    displayTest('the filter keeps searches whose name or query match', (
      tester,
    ) async {
      await seed(tester);
      await showPage(tester);
      await unfold(tester, 'Latest');
      await tester.tap(find.text('Pin a saved search'));
      await env.settle(tester, animating: true);

      await tester.enterText(
        find.descendant(
          of: find.byType(BrowsePinsSheet),
          matching: find.byType(TextField),
        ),
        'SCORE',
      );
      await tester.pump();

      expect(
        sheetRows(tester).keys,
        unorderedEquals(['score:>=20', 'order:score date:week']),
      );

      await tester.enterText(
        find.descendant(
          of: find.byType(BrowsePinsSheet),
          matching: find.byType(TextField),
        ),
        'weekly',
      );
      await tester.pump();

      expect(sheetRows(tester).keys, ['order:score date:week']);
    });
  });
}
