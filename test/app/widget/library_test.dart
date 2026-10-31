import 'package:e1547/app/app.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/history/history.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';

void main() {
  late TestEnvironment env;

  setUpAll(initializeTestApp);

  setUp(
    () async =>
        env = await TestEnvironment.start(denylist: ['tag_8', 'tag_9 -tag_7']),
  );

  tearDown(() => env.dispose());

  displayTest(
    'the library lists favorites first and sums up each list below them',
    (tester) async {
      await tester.runAsync(() async {
        final follows = env.client.follows;
        await follows.create(tags: 'tag_1 tag_2', type: FollowType.bookmark);
        await follows.create(tags: 'tag_3 tag_4', type: FollowType.update);
        await follows.create(tags: 'tag_5', type: FollowType.update);
        await follows.create(tags: 'tag_6', type: FollowType.notify);
        for (final Follow item in await follows.all()) {
          await follows.repository.replace(item.copyWith(unseen: 2));
        }
      });
      await tester.pumpWidget(env.app(const LibraryPage()));
      await env.settle(tester);

      expect(
        {
          for (final LinkRow row in tester.widgetList<LinkRow>(
            find.byType(LinkRow),
          ))
            (row.title as Text).data!: [row.subtitle, row.badge],
        },
        {
          'Blacklist': ['2 lines', null],
          'History': ['Nothing visited yet', null],
          'Subscriptions': ['2 tags', null],
          'Saved searches': ['Timeline, Unnamed +1', '6 new'],
          'Favorites': [null, null],
        },
      );
      expect(
        tester
            .widgetList<LinkRow>(find.byType(LinkRow))
            .map((row) => (row.title as Text).data),
        [
          'Favorites',
          'Saved searches',
          'Subscriptions',
          'History',
          'Blacklist',
        ],
      );
    },
  );

  Map<String, String?> subtitles(WidgetTester tester) => {
    for (final LinkRow row in tester.widgetList<LinkRow>(find.byType(LinkRow)))
      (row.title as Text).data!: row.subtitle,
  };

  displayTest('an empty library says nothing is followed or saved yet', (
    tester,
  ) async {
    await tester.pumpWidget(env.app(const LibraryPage()));
    await env.settle(tester);

    expect(subtitles(tester)['Subscriptions'], 'None yet');
    expect(subtitles(tester)['Saved searches'], 'Nothing saved yet');
  });

  displayTest('saved searches read Timeline when only tags are subscribed', (
    tester,
  ) async {
    await tester.runAsync(
      () => env.client.follows.create(tags: 'tag_5', type: FollowType.update),
    );
    await tester.pumpWidget(env.app(const LibraryPage()));
    await env.settle(tester);

    expect(subtitles(tester)['Saved searches'], 'Timeline');
  });

  displayTest('the library rows hold their place while their data loads', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final Map<String, Object?> user = env.fake.state.user;
      await env.signIn(username: user['name']! as String, credentials: true);
      env.fake.state.favorites.addAll([
        for (final post in env.fake.state.posts.take(2)) post['id']! as int,
      ]);
      await env.client.follows.create(tags: 'tag_5', type: FollowType.update);
      await env.client.histories.add(
        HistoryRequest(
          visitedAt: DateTime(2026),
          link: Uri(
            path: '/posts',
            queryParameters: {'tags': 'tag_1'},
          ).toString(),
          category: HistoryCategory.searches,
          type: HistoryType.posts,
        ),
      );
    });
    Map<String, List<Rect>> rows() => {
      for (final LinkRow row in tester.widgetList<LinkRow>(
        find.byType(LinkRow),
      ))
        (row.title as Text).data!: [
          tester.getRect(find.byWidget(row)),
          tester.getRect(find.byWidget(row.title)),
        ],
    };

    await tester.pumpWidget(env.app(const LibraryPage()));
    final Map<String, List<Rect>> loading = rows();
    final Rect summary = tester.getRect(find.byType(LibrarySummary));
    expect(
      find.descendant(
        of: find.byType(LibrarySummary),
        matching: find.text('… favorites'),
      ),
      findsOneWidget,
    );
    expect(find.byType(SkeletonLine), findsNothing);
    await env.settle(tester);

    expect(
      tester.widgetList<LinkRow>(find.byType(LinkRow)).map((e) => e.loading),
      everyElement(isFalse),
    );
    expect(rows(), loading);
    final Rect loaded = tester.getRect(find.byType(LibrarySummary));
    expect((loaded.top, loaded.height), (summary.top, summary.height));
    expect(find.textContaining('favorite'), findsWidgets);
  });
}
