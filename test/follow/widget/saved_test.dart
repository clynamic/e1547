import 'package:e1547/follow/follow.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';

void main() {
  late TestEnvironment env;

  setUpAll(initializeTestApp);

  setUp(() async => env = await TestEnvironment.start());

  tearDown(() => env.dispose());

  Follow follow(int unseen) => Follow(
    id: unseen,
    tags: 'canine',
    title: null,
    alias: null,
    type: FollowType.update,
    latest: null,
    unseen: unseen,
    thumbnail: null,
    updated: null,
  );

  test('new posts add up, with a plus once one search reaches the cap', () {
    expect(unseenWords([follow(1), follow(2), follow(0)]), '3 new');
    expect(
      unseenWords([follow(2), follow(followRefreshAmount)]),
      '${2 + followRefreshAmount}+ new',
    );
    expect(unseenWords([follow(0)]), isNull);
  });

  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
    final follows = env.client.follows;
    await follows.create(
      tags: 'tag_1 tag_2',
      type: FollowType.bookmark,
      title: 'bedtime',
    );
    await follows.create(tags: 'tag_3 tag_4', type: FollowType.update);
    await follows.create(tags: 'tag_5', type: FollowType.update);
    await follows.create(tags: 'tag_6', type: FollowType.notify);
    for (final Follow item in await follows.all()) {
      await follows.repository.replace(
        item.copyWith(unseen: item.isTracked ? 2 : 0),
      );
    }
  });

  Future<void> show(WidgetTester tester, {VoidCallback? onTimeline}) async {
    await tester.pumpWidget(
      env.app(SavedSearchesPage(onTimeline: onTimeline ?? () {})),
    );
    await env.settle(tester);
  }

  List<String> rows(WidgetTester tester) => [
    for (final LinkRow row in tester.widgetList<LinkRow>(find.byType(LinkRow)))
      row.subtitle ?? '',
  ];

  displayTest('saved searches list the Timeline, then tracked searches, '
      'then the rest, and sum up what is new', (tester) async {
    await seed(tester);
    await show(tester);

    expect(rows(tester), ['2 subscribed tags', 'tag_3 tag_4', 'tag_1 tag_2']);
    expect(find.text('bedtime'), findsOneWidget);
    expect(find.text('Unnamed'), findsOneWidget);
    expect(find.text('4 new'), findsOneWidget);
    expect(find.text('6 new posts in 2 searches'), findsOneWidget);
  });

  displayTest('marking all as seen clears every new count', (tester) async {
    await seed(tester);
    await show(tester);

    await tester.tap(find.text('Mark all as seen').hitTestable());
    await env.settle(tester);

    expect(find.byType(NewBadge), findsNothing);
    expect(
      (await tester.runAsync(env.client.follows.all))!.map((e) => e.unseen),
      everyElement(0),
    );
  });

  displayTest('holding a search lets it stop tracking and delete it', (
    tester,
  ) async {
    await seed(tester);
    await show(tester);

    await tester.longPress(find.text('tag_3 tag_4'));
    await env.settle(tester);
    await tester.tap(find.text('Track new posts'));
    await env.settle(tester);

    Future<Map<String, FollowType>> types() async => {
      for (final Follow item in (await tester.runAsync(
        env.client.follows.all,
      ))!)
        item.tags: item.type,
    };
    expect((await types())['tag_3 tag_4'], FollowType.bookmark);

    await tester.tap(find.text('Delete'));
    await env.settle(tester);

    expect((await types()).keys, isNot(contains('tag_3 tag_4')));
  });
}
