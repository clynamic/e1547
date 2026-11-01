import 'package:e1547/follow/follow.dart';
import 'package:e1547/post/post.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/fixtures.dart';
import '../../_support/harness.dart';
import '../../_support/pools.dart';

void main() {
  late TestEnvironment env;

  setUpAll(initializeTestApp);

  setUp(
    () async =>
        env = await TestEnvironment.start(signedIn: true, denylist: ['tag_14']),
  );

  tearDown(() => env.dispose());

  Future<void> show(WidgetTester tester, String tags) async {
    await tester.pumpWidget(env.app(PostsPage(params: PostParams(tags: tags))));
    await env.settle(tester);
  }

  Finder title() => find.descendant(
    of: find.byType(PostSearchTitle),
    matching: find.byType(Text),
  );

  List<String?> pages(WidgetTester tester) => tester
      .widgetList<PostsPage>(find.byType(PostsPage, skipOffstage: false))
      .map((e) => e.params?.tags)
      .toList();

  for (final (String tags, String expected) in [
    ('', 'All posts'),
    ('fav:me', 'Favorites'),
    ('fav:Me', 'Favorites'),
    ('fav:Tester', 'Favorites'),
    ('fav:tester', 'Favorites'),
    ('fav:tester tag_1', 'Search'),
    ('fav:someone', 'Search'),
    ('tag_1', 'Search'),
  ]) {
    displayTest('the search "$tags" is titled $expected', (tester) async {
      await show(tester, tags);

      expect(tester.widget<Text>(title()).data, expected);
    });
  }

  displayTest('a search saved as a follow takes its name and icon', (
    tester,
  ) async {
    await env.client.follows.create(
      tags: 'tag_1 tag_22',
      type: FollowType.bookmark,
      title: 'Saved pair',
    );

    await show(tester, 'tag_1 tag_22');

    expect(tester.widget<Text>(title()).data, 'Saved pair');
    expect(
      find.descendant(
        of: find.byType(PostSearchTitle),
        matching: find.byIcon(Icons.bookmark),
      ),
      findsOneWidget,
    );
  });

  displayTest('a pool search takes the pool name and its kind and size', (
    tester,
  ) async {
    env.fake.state.pools
      ..clear()
      ..add(poolJson(30, 'river_story', posts: [1000, 1021, 1042]));

    await show(tester, 'pool:30');

    expect(tester.widgetList<Text>(title()).map((e) => e.data), [
      'river story',
      'Series · 3 pages',
    ]);
  });

  displayTest('the header shows a chip per term and the hidden count last', (
    tester,
  ) async {
    await show(tester, 'tag_1 tag_22');

    final Finder chips = find.descendant(
      of: find.byType(PostSearchHeader),
      matching: find.byWidgetPredicate(
        (e) => e is QueryChip || e is HiddenChip,
      ),
    );
    final List<Widget> found = tester.widgetList(chips).toList();
    expect(found.whereType<QueryChip>().map((e) => e.term), [
      'tag_1',
      'tag_22',
    ]);
    expect(found.last, isA<HiddenChip>());
    expect((found.last as HiddenChip).count, 2);
  });

  displayTest('the header lines its chips and the hidden count up on the '
      'middle of a group', (tester) async {
    await show(tester, 'tag_1 tag_22 ~( tag_1 ~tag_22 )');

    final double middle = tester
        .getCenter(
          find.descendant(
            of: find.byType(PostSearchHeader),
            matching: find.byType(QueryGroupFrame),
          ),
        )
        .dy;
    for (final Finder chip in [
      find.descendant(
        of: find.byType(PostSearchHeader),
        matching: find.byWidgetPredicate(
          (e) => e is QueryChip && e.term == 'tag_22',
        ),
      ),
      find.descendant(
        of: find.byType(PostSearchHeader),
        matching: find.byType(HiddenChip),
      ),
    ]) {
      expect(tester.getCenter(chip.first).dy, middle);
    }
  });

  displayTest(
    'a tapped chip unfolds its actions in the scroll over dimmed results',
    (tester) async {
      await show(tester, 'tag_1 tag_22');

      await tester.tap(find.byType(QueryChip).first);
      await env.settle(tester);

      expect(
        tester.widget<PostTagPanel>(find.byType(PostTagPanel)).term,
        'tag_1',
      );
      expect(find.text('Remove'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(PostTagPanel),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byType(PostTile).first, warnIfMissed: false);
      await env.settle(tester);

      expect(find.byType(PostTagPanel), findsNothing);
      expect(find.byType(PostDetailGallery), findsNothing);
    },
  );

  displayTest('Remove opens the search without the term in a new page', (
    tester,
  ) async {
    await show(tester, 'tag_1 tag_22');
    await tester.tap(find.byType(QueryChip).first);
    await env.settle(tester);

    await tester.tap(find.text('Remove'));
    await env.settle(tester);

    expect(pages(tester), ['tag_1 tag_22', 'tag_22']);
  });

  displayTest('Exclude opens the search with the term negated in a new page', (
    tester,
  ) async {
    await show(tester, 'tag_1 tag_22');
    await tester.tap(find.byType(QueryChip).last);
    await env.settle(tester);

    await tester.tap(find.text('Exclude'));
    await env.settle(tester);

    expect(pages(tester), ['tag_1 tag_22', 'tag_1 -tag_22']);
  });

  displayTest('tapping below the unfolded actions folds them', (tester) async {
    await show(tester, 'tag_1 tag_22');
    await tester.tap(find.byType(QueryChip).first);
    await env.settle(tester);

    await tester.tapAt(
      tester.getBottomLeft(find.byType(Scaffold).first) - const Offset(-20, 20),
    );
    await env.settle(tester);

    expect(find.byType(PostTagPanel), findsNothing);
    expect(pages(tester), ['tag_1 tag_22']);
  });

  displayTest('back folds the unfolded actions before leaving', (tester) async {
    await show(tester, 'tag_1 tag_22');
    await tester.tap(find.byType(QueryChip).first);
    await env.settle(tester);

    await tester.binding.handlePopRoute();
    await env.settle(tester);

    expect(find.byType(PostTagPanel), findsNothing);
    expect(pages(tester), ['tag_1 tag_22']);
  });

  for (final String tags in ['fav:me', 'fav:Me', 'fav:TESTER']) {
    displayTest('"$tags" lists the posts you favorited', (tester) async {
      final List<int> ids = loadFixtureList(
        'posts.json',
      ).map((e) => e['id']! as int).toList();
      env.fake.state.favorites.addAll([ids[0], ids[2]]);
      env.traits.value = env.traits.value.copyWith(denylist: []);

      await show(tester, tags);

      expect(
        tester
            .widgetList<PostTile>(find.byType(PostTile))
            .map((e) => e.post.id),
        [ids[0], ids[2]],
      );
    });
  }
}
