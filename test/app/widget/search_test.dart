import 'package:e1547/app/app.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/set/set.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';
import '../../_support/pools.dart';

void main() {
  group('pool words', () {
    test('a series counts pages and a collection counts posts', () {
      expect(poolSubtitle(samplePool()), 'Series · 3 pages');
      expect(
        poolSubtitle(samplePool(category: PoolCategory.collection)),
        'Collection · 3 posts',
      );
    });

    test('a detailed series says when it updated or that it finished', () {
      expect(
        poolSubtitle(samplePool(), detailed: true),
        'Series · 3 pages · updated 23 Oct',
      );
      expect(
        poolSubtitle(samplePool(active: false), detailed: true),
        'Series · 3 pages · finished',
      );
    });

    test('the dock reads the order alone until a name is searched, and the '
        'filters once set', () {
      expect(poolParamsWords(const PoolParams()), 'Recently updated');
      expect(
        poolParamsWords(const PoolParams(name: 'river')),
        'Series and collections · last updated',
      );
      expect(
        poolParamsWords(
          const PoolParams(
            name: 'river',
            category: PoolCategory.collection,
            order: PoolOrder.name,
          ),
        ),
        'Collection · by name',
      );
      expect(
        poolParamsWords(
          const PoolParams(
            category: PoolCategory.series,
            active: true,
            creator: 'tester',
          ),
        ),
        'Series · active · by tester',
      );
    });
  });

  group('set words', () {
    test('a set reads its size and who can see it', () {
      expect(postSetSubtitle(sampleSet()), '2,310 posts · public');
      expect(
        postSetSubtitle(sampleSet(public: false, count: 4)),
        '4 posts · private',
      );
    });

    test('the set list shows public sets and your own private ones', () {
      final VisiblePostSetFilter filter = VisiblePostSetFilter(userId: 3);
      expect(filter.filter(sampleSet()), isTrue);
      expect(filter.filter(sampleSet(public: false)), isFalse);
      expect(filter.filter(sampleSet(creator: 3, public: false)), isTrue);
    });

    test(
      'the set dock names the short name, author and order, and counts them',
      () {
        expect(postSetParamsWords(const PostSetParams()), 'Recently updated');
        expect(
          postSetParamsWords(const PostSetParams(creator: 'tester')),
          'by tester',
        );
        expect(
          postSetParamsWords(
            const PostSetParams(creator: 'tester', order: PostSetOrder.name),
          ),
          'by tester · Name',
        );
        expect(
          postSetParamsWords(
            const PostSetParams(shortname: 'riolu_faves', creator: 'tester'),
          ),
          'short name riolu_faves · by tester',
        );
        expect(postSetFilterCount(const PostSetParams()), 0);
        expect(
          postSetFilterCount(const PostSetParams(shortname: 'riolu_faves')),
          1,
        );
        expect(
          postSetFilterCount(
            const PostSetParams(creator: 'tester', order: PostSetOrder.name),
          ),
          2,
        );
      },
    );
  });

  group('Search', () {
    late TestEnvironment env;

    setUpAll(initializeTestApp);

    setUp(() async {
      env = await TestEnvironment.start();
      env.fake.state.pools
        ..clear()
        ..addAll([
          poolJson(1, 'river_story', posts: [1, 2, 3]),
          poolJson(2, 'river_sketches', category: 'collection', posts: [4, 5]),
          poolJson(3, 'lake_notes', posts: [6]),
        ]);
      env.fake.state.sets.addAll([
        setJson(2, 'ref_sheets', creator: 7),
        setJson(3, 'den_archive', creator: 7),
        setJson(4, 'hidden_drafts', creator: 7, public: false),
        setJson(1, 'reference', creator: 3044, public: false, count: 4),
      ]);
    });

    tearDown(() => env.dispose());

    Future<void> signIn() async {
      env.traits.value = env.traits.value.copyWith(userId: 3044);
      await env.signIn(username: 'user_34');
    }

    late NavBarDocks docks;

    Future<Settings> showPage(
      WidgetTester tester, {
      SearchKind? kind,
      bool settled = true,
    }) async {
      docks = NavBarDocks();
      if (kind != null) env.settings.searchKind.value = kind;
      await tester.pumpWidget(
        env.app(
          Column(
            children: [
              Expanded(
                child: NavBarDockScope(docks: docks, child: const SearchPage()),
              ),
              ListenableBuilder(
                listenable: Listenable.merge([docks, docks.content]),
                builder: (context, child) => Material(
                  child: SizedBox(
                    height: navBarDockHeight,
                    child: docks.current?.call(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      if (settled) await env.settle(tester);
      return env.settings;
    }

    displayTest('pools load behind placeholder cards as wide as their cards', (
      tester,
    ) async {
      await showPage(tester, kind: SearchKind.pools, settled: false);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      final double width = tester
          .getSize(skeletons(find.byType(PoolCard)).first)
          .width;

      await env.settle(tester);
      expect(skeletons(find.byType(PoolCard)), findsNothing);
      expect(tester.getSize(find.byType(PoolCard).first).width, width);
    });

    displayTest('sets load behind placeholder cards with covers as tall as '
        'theirs', (tester) async {
      await showPage(tester, kind: SearchKind.sets, settled: false);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      final Rect cover = tester.getRect(
        skeletons(
          find.descendant(
            of: find.byType(PostSetCard),
            matching: find.byType(PostCover),
          ),
        ).first,
      );

      await env.settle(tester);
      expect(
        cover.height,
        moreOrLessEquals(
          tester
              .getSize(
                find
                    .descendant(
                      of: find.byType(PostSetCard),
                      matching: find.byType(PostCover),
                    )
                    .first,
              )
              .height,
        ),
      );
    });

    displayTest('the header unfolds every kind in order, the current checked', (
      tester,
    ) async {
      await showPage(tester, kind: SearchKind.pools);

      await tester.tap(find.text('Pools'));
      await env.settle(tester);

      final Finder cards = find.byType(PickerCard);
      expect(tester.widgetList<PickerCard>(cards).map((e) => e.title), [
        'Posts',
        'Pools',
        'Sets',
        'Forum',
      ]);
      expect(
        [
          for (final PickerCard card in tester.widgetList<PickerCard>(cards))
            if (find
                .descendant(
                  of: find.byWidget(card),
                  matching: find.byIcon(Icons.check),
                )
                .evaluate()
                .isNotEmpty)
              card.title,
        ],
        ['Pools'],
      );
    });

    displayTest('each kind card shows the icon of its kind', (tester) async {
      await showPage(tester);
      await tester.tap(find.text('Posts'));
      await env.settle(tester);

      for (final SearchKind kind in SearchKind.values) {
        expect(
          find.descendant(
            of: find.widgetWithText(PickerCard, kind.label),
            matching: find.byIcon(kind.icon),
          ),
          findsOneWidget,
        );
      }
    });

    displayTest('a picked kind is remembered and docks its own search', (
      tester,
    ) async {
      final Settings settings = await showPage(tester);
      expect(find.byType(PoolDock), findsNothing);

      await tester.tap(find.text('Posts'));
      await env.settle(tester);
      await tester.tap(find.text('Pools'));
      await env.settle(tester);

      expect(settings.searchKind.value, SearchKind.pools);
      expect(find.byType(PickerCard), findsNothing);
      expect(find.byType(PoolDock), findsOneWidget);
      expect(find.text('Pool name'), findsOneWidget);
    });

    displayTest('the kinds unfold over time under the header', (tester) async {
      await showPage(tester, kind: SearchKind.posts);
      double height() => tester.getSize(find.byType(PickerList)).height;

      await tester.tap(find.text('Posts').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final double midway = height();
      await env.settle(tester);

      expect(midway, greaterThan(0));
      expect(midway, lessThan(height()));
    });

    displayTest('the dock steps aside while the kinds are open', (
      tester,
    ) async {
      for (final (SearchKind kind, Type dock) in [
        (SearchKind.posts, PostDock),
        (SearchKind.pools, PoolDock),
        (SearchKind.sets, PostSetDock),
        (SearchKind.forum, TopicDock),
      ]) {
        await showPage(tester, kind: kind);
        expect(find.byType(dock), findsOneWidget, reason: kind.label);

        await tester.tap(find.text(kind.label).first);
        await env.settle(tester);
        expect(find.byType(dock), findsNothing, reason: kind.label);

        await tester.tap(find.text(kind.label).first);
        await env.settle(tester);
        expect(find.byType(dock), findsOneWidget, reason: kind.label);
      }
    });

    Map<String, Object?> topic({
      required int id,
      required String title,
      int replies = 0,
      int category = 11,
      bool locked = false,
    }) => {
      'id': id,
      'creator_id': 1,
      'creator_name': 'starter',
      'updater_id': 2,
      'updater_name': replies > 0 ? 'replier' : 'starter',
      'title': title,
      'response_count': replies + 1,
      'is_sticky': false,
      'is_locked': locked,
      'is_hidden': false,
      'category_id': category,
      'created_at': '2026-10-01T12:00:00.000Z',
      'updated_at': '2026-10-02T12:00:00.000Z',
    };

    void seedTopics() => env.fake.state.topics
      ..clear()
      ..addAll([
        topic(id: 1, title: 'Thumbnails not loading', replies: 17),
        topic(id: 2, title: 'Lighting tutorials?', category: 3),
        topic(id: 3, title: 'Maintenance on Sunday', locked: true),
      ]);

    Map<String, String> lastTopicQuery() => env.fake.requests
        .where((e) => e.path == '/forum_topics.json')
        .last
        .query;

    displayTest('the forum page searches what it opens with', (tester) async {
      seedTopics();
      await tester.pumpWidget(
        env.app(
          NavBarDockScope(
            docks: NavBarDocks(),
            child: const TopicsPage(
              search: ForumSearch(
                text: 'lighting',
                category: TopicCategory.artTalk,
              ),
            ),
          ),
        ),
      );
      await env.settle(tester);

      expect(lastTopicQuery()['search[title_matches]'], 'lighting');
      expect(lastTopicQuery()['search[category_id]'], '3');
    });

    displayTest('the forum loads behind placeholder rows', (tester) async {
      seedTopics();
      await showPage(tester, kind: SearchKind.forum, settled: false);
      await tester.pump();

      expect(skeletons(find.byType(TopicRow)), findsWidgets);
      await env.settle(tester);
      expect(skeletons(find.byType(TopicRow)), findsNothing);
      expect(find.byType(TopicRow), findsNWidgets(3));
    });

    displayTest('Forum lists topics by latest activity and leaves pinned '
        'ones out', (tester) async {
      seedTopics();
      await showPage(tester, kind: SearchKind.forum);

      expect(lastTopicQuery()['search[is_sticky]'], 'false');
      expect(lastTopicQuery().containsKey('search[order]'), isFalse);
      expect(find.text('Recently active'), findsOneWidget);
    });

    displayTest('a forum row shows its category, title and reply count', (
      tester,
    ) async {
      seedTopics();
      await showPage(tester, kind: SearchKind.forum);

      final Finder row = find.ancestor(
        of: find.text('Thumbnails not loading'),
        matching: find.byType(TopicRow),
      );
      for (final String text in ['Bugs and features', '17']) {
        expect(
          find.descendant(of: row, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.textContaining(
              'Maintenance on Sunday',
              findRichText: true,
            ),
            matching: find.byType(TopicRow),
          ),
          matching: find.byIcon(Icons.lock),
        ),
        findsOneWidget,
      );
    });

    displayTest('a category chip narrows the forum to its category and All '
        'widens it again', (tester) async {
      seedTopics();
      await showPage(tester, kind: SearchKind.forum);

      final Finder art = find.widgetWithText(TopicCategoryChip, 'Art talk');
      await tester.ensureVisible(art);
      await env.settle(tester);
      await tester.tap(art);
      await env.settle(tester);
      expect(lastTopicQuery()['search[category_id]'], '3');
      expect(lastTopicQuery()['search[is_sticky]'], 'false');

      final Finder all = find.widgetWithText(TopicCategoryChip, 'All');
      await tester.ensureVisible(all);
      await env.settle(tester);
      await tester.tap(all);
      await env.settle(tester);
      expect(lastTopicQuery().containsKey('search[category_id]'), isFalse);
    });

    displayTest('the forum sheet searches titles, or words in posts by an '
        'author, and its dock says which', (tester) async {
      seedTopics();
      await showPage(tester, kind: SearchKind.forum);

      await tester.tap(find.byType(TopicDock));
      await env.settle(tester);
      await tester.enterText(find.byType(TextField).last, 'thumbnails');
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);

      expect(lastTopicQuery()['search[title_matches]'], 'thumbnails');
      expect(find.text('Topics · most recent reply'), findsOneWidget);

      await tester.tap(find.byType(TopicDock));
      await env.settle(tester);
      await tester.tap(find.widgetWithText(SheetFiltersButton, 'Filters'));
      await env.settle(tester);
      await tester.tap(find.text('Posts'));
      await env.settle(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Anyone'),
        'tester',
      );
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);

      final Map<String, String> posts = env.fake.requests
          .where((e) => e.path == '/forum_posts.json')
          .last
          .query;
      expect(posts['search[body_matches]'], 'thumbnails');
      expect(posts['search[creator_name]'], 'tester');
      expect(find.text('Posts · by tester'), findsOneWidget);
    });

    displayTest('every kind starts its content 8 below the header', (
      tester,
    ) async {
      seedTopics();
      for (final (SearchKind kind, Finder content) in [
        (
          SearchKind.posts,
          find.descendant(
            of: find.byType(PostTile),
            matching: find.byType(Material),
          ),
        ),
        (SearchKind.pools, find.byType(CoverCard)),
        (SearchKind.sets, find.byType(CoverCard)),
        (SearchKind.forum, find.byType(TopicCategoryChip)),
      ]) {
        await showPage(tester, kind: kind);
        expect(
          tester.getTopLeft(content.first).dy -
              tester.getBottomLeft(find.byType(PickerHeader)).dy,
          8,
          reason: kind.label,
        );
      }
    });

    displayTest('Pools lists each pool with its kind and size', (tester) async {
      await showPage(tester, kind: SearchKind.pools);

      expect(find.text('river story'), findsOneWidget);
      expect(find.text('Series · 3 pages'), findsOneWidget);
      expect(find.text('Collection · 2 posts'), findsOneWidget);
    });

    Future<({List<PoolParams> submitted, List<Pool> opened})> openSheet(
      WidgetTester tester,
    ) async {
      final List<PoolParams> submitted = [];
      final List<Pool> opened = [];
      await env.showSheet(
        tester,
        (context) => PoolSearchSheet(
          params: const PoolParams(),
          onSubmit: submitted.add,
          onOpen: opened.add,
        ),
      );
      return (submitted: submitted, opened: opened);
    }

    displayTest('typing suggests pools whose name matches', (tester) async {
      await openSheet(tester);

      await tester.enterText(find.byType(TextField), 'river');
      await env.settle(tester);

      expect(find.text('river story'), findsOneWidget);
      expect(find.text('river sketches'), findsOneWidget);
      expect(find.text('lake notes'), findsNothing);
    });

    displayTest('a suggested pool opens it', (tester) async {
      final result = await openSheet(tester);
      await tester.enterText(find.byType(TextField), 'river');
      await env.settle(tester);

      await tester.tap(find.text('river sketches'));

      expect(result.opened.map((e) => e.id), [2]);
    });

    displayTest('the search applies the name and the picked kind', (
      tester,
    ) async {
      final result = await openSheet(tester);
      await tester.enterText(find.byType(TextField), 'river');
      await tester.tap(find.widgetWithText(SheetFiltersButton, 'Filters'));
      await env.settle(tester);

      await tester.tap(find.text('Collection'));
      await tester.pump();
      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);

      expect(result.submitted, [
        const PoolParams(name: 'river', category: PoolCategory.collection),
      ]);
    });

    displayTest('the pool filters set status, author and description, count '
        'them, and Clear empties them but keeps the name', (tester) async {
      final result = await openSheet(tester);
      await tester.enterText(find.byType(TextField), 'river');
      await tester.tap(find.widgetWithText(SheetFiltersButton, 'Filters'));
      await env.settle(tester);

      await tester.tap(find.text('Active'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Anyone'),
        'tester',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Words in the description'),
        'comic',
      );
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(SheetFiltersButton),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);
      expect(
        result.submitted.last,
        const PoolParams(
          name: 'river',
          active: true,
          creator: 'tester',
          description: 'comic',
        ),
      );

      final again = await openSheet(tester);
      await tester.enterText(find.byType(TextField), 'river');
      await tester.tap(find.widgetWithText(SheetFiltersButton, 'Filters'));
      await env.settle(tester);
      await tester.tap(find.text('Inactive'));
      await tester.pump();
      await tester.tap(find.byType(SheetClearButton));
      await tester.pump();
      expect(find.byType(SheetClearButton), findsNothing);
      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);
      expect(again.submitted.last, const PoolParams(name: 'river'));
    });

    displayTest('each public set names who made it', (tester) async {
      env.fake.state.users.add({
        ...env.fake.state.users.first,
        'id': 7,
        'name': 'curator',
      });

      await showPage(tester, kind: SearchKind.sets);

      expect(find.textContaining('by curator'), findsNWidgets(2));
    });

    displayTest('Sets lists public sets with your private ones among them', (
      tester,
    ) async {
      env.fake.state.sets.add(setJson(5, 'Rain studies', creator: 7));
      await tester.runAsync(signIn);
      await showPage(tester, kind: SearchKind.sets);
      expect(find.text('ref sheets'), findsOneWidget);
      expect(find.text('den archive'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('reference'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('reference'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Rain studies'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Rain studies'), findsOneWidget);
      expect(find.text('hidden drafts'), findsNothing);
    });

    displayTest('each public set shows its first post as a cover', (
      tester,
    ) async {
      env.fake.state.sets
        ..clear()
        ..add({
          ...setJson(2, 'ref_sheets', creator: 7),
          'post_ids': [1021, 1000],
        });
      await showPage(tester, kind: SearchKind.sets);

      final Finder cover = find.descendant(
        of: find.byType(PostSetCard),
        matching: find.byType(PostImageWidget),
      );
      expect(cover, findsOneWidget);
      expect(tester.widget<PostImageWidget>(cover).post.id, 1021);
    });

    displayTest('only a signed in reader gets the All, Mine and Maintained '
        'scopes', (tester) async {
      await showPage(tester, kind: SearchKind.sets);
      expect(find.byType(Segments<PostSetScope>), findsNothing);

      await tester.runAsync(signIn);
      await showPage(tester, kind: SearchKind.sets);
      expect(find.byType(Segments<PostSetScope>), findsOneWidget);
    });

    displayTest('Mine lists your sets with their size and privacy', (
      tester,
    ) async {
      await tester.runAsync(signIn);
      await showPage(tester, kind: SearchKind.sets);

      await tester.tap(find.text('Mine'));
      await env.settle(tester);

      expect(
        find.descendant(
          of: find.byType(PostSetRow),
          matching: find.text('reference'),
        ),
        findsOneWidget,
      );
      expect(find.text('4 posts · private'), findsOneWidget);
      expect(find.text('ref sheets'), findsNothing);
    });

    displayTest('the scopes leave out Maintained while you help with no '
        'set but your own', (tester) async {
      env.fake.state.sets.add(
        setJson(6, 'pin_ups', creator: 3044, maintainers: [7]),
      );
      await tester.runAsync(signIn);
      await showPage(tester, kind: SearchKind.sets);

      expect(find.text('Mine'), findsOneWidget);
      expect(find.text('Maintained'), findsNothing);
    });

    displayTest('the scopes leave out Mine while you own no set', (
      tester,
    ) async {
      env.fake.state.sets
        ..removeWhere((e) => e['creator_id'] == 3044)
        ..add(setJson(6, 'pin_ups', creator: 7, maintainers: [3044]));
      await tester.runAsync(signIn);
      await showPage(tester, kind: SearchKind.sets);

      expect(find.text('Maintained'), findsOneWidget);
      expect(find.text('Mine'), findsNothing);
    });

    displayTest('the scopes hide while you own and help with no set', (
      tester,
    ) async {
      env.fake.state.sets.removeWhere((e) => e['creator_id'] == 3044);
      await tester.runAsync(signIn);
      await showPage(tester, kind: SearchKind.sets);

      expect(find.text('ref sheets'), findsOneWidget);
      expect(find.byType(Segments<PostSetScope>), findsNothing);
    });

    displayTest('Maintained lists the sets you help with apart from your '
        'own', (tester) async {
      env.fake.state.sets
        ..clear()
        ..addAll([
          setJson(3, 'den_archive', creator: 7, maintainers: [3044]),
          setJson(1, 'reference', creator: 3044, maintainers: [7]),
          setJson(2, 'ref_sheets', creator: 7),
        ]);
      await tester.runAsync(signIn);
      await showPage(tester, kind: SearchKind.sets);

      await tester.tap(find.text('Maintained'));
      await env.settle(tester);

      expect(
        find.descendant(
          of: find.byType(PostSetRow),
          matching: find.text('den archive'),
        ),
        findsOneWidget,
      );
      expect(find.text('reference'), findsNothing);
      expect(find.text('ref sheets'), findsNothing);
    });

    displayTest('a signed out reader sees only public sets', (tester) async {
      await showPage(tester, kind: SearchKind.sets);

      expect(find.text('reference'), findsNothing);
      expect(find.text('ref sheets'), findsOneWidget);
    });

    displayTest('the name field takes focus once its sheet has opened', (
      tester,
    ) async {
      await env.showSheet(
        tester,
        (context) => PostSetSearchSheet(
          params: const PostSetParams(),
          onSubmit: (_) {},
          onOpen: (_) {},
        ),
      );

      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
    });

    displayTest('typing a set name suggests your sets first', (tester) async {
      await tester.runAsync(signIn);
      final List<PostSet> opened = [];
      await tester.pumpWidget(
        env.app(
          Scaffold(
            body: PostSetSearchSheet(
              params: const PostSetParams(),
              onSubmit: (_) {},
              onOpen: opened.add,
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'ref');
      await env.settle(tester);

      expect(find.text('den archive'), findsNothing);
      expect(
        tester.getTopLeft(find.text('reference')).dy,
        lessThan(tester.getTopLeft(find.text('ref sheets')).dy),
      );
      await tester.tap(find.text('ref sheets'));
      expect(opened.map((e) => e.id), [2]);
    });

    displayTest('the pools page lists the pools of the search it opens '
        'with', (tester) async {
      await tester.pumpWidget(
        env.app(
          NavBarDockScope(
            docks: NavBarDocks(),
            child: const PoolsPage(search: PoolParams(name: 'lake')),
          ),
        ),
      );
      await env.settle(tester);

      expect(find.text('lake notes'), findsOneWidget);
      expect(find.text('river story'), findsNothing);
    });
  });
}
