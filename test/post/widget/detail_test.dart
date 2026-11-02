import 'package:e1547/comment/comment.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/markup/markup.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/fixtures.dart';
import '../../_support/harness.dart';
import '../../_support/pools.dart';
import '../../_support/posts.dart';

void main() {
  late TestEnvironment env;

  setUpAll(initializeTestApp);

  setUp(() async => env = await TestEnvironment.start(signedIn: true));

  tearDown(() => env.dispose());

  Future<void> show(WidgetTester tester, Widget child) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(
        env.app(
          HandednessScope(
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [child],
                ),
              ),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await env.settle(tester, animating: true);
  }

  List<int> thumbnails(WidgetTester tester) => tester
      .widgetList<PostThumbnail>(find.byType(PostThumbnail))
      .map((e) => e.id)
      .toList();

  displayTest('a post opened alone under the tab bar keeps no room for it', (
    tester,
  ) async {
    const double bar = 70;
    await tester.runAsync(() async {
      await tester.pumpWidget(
        env.app(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: const EdgeInsets.only(bottom: bar)),
              child: NavBarInset(
                space: bar,
                child: HandednessScope(child: PostDetail(post: samplePost())),
              ),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await env.settle(tester, animating: true);

    final Finder fade = find.descendant(
      of: find.byType(PostDetail),
      matching: find.byWidgetPredicate(
        (e) =>
            e is DecoratedBox &&
            e.decoration is BoxDecoration &&
            (e.decoration as BoxDecoration).gradient is LinearGradient,
      ),
    );
    expect(tester.getSize(fade.last).height, postToolbarFadeHeight);
    final double height =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final Finder row = find
        .descendant(of: find.byType(PostToolbar), matching: find.byType(Row))
        .first;
    expect(tester.getRect(row).bottom, height - 16);
  });

  displayTest('the family shows the parent and each child labelled', (
    tester,
  ) async {
    await show(
      tester,
      PostFamilySection(
        post: samplePost(
          id: 10,
          relationships: const Relationships(
            parentId: 20,
            hasChildren: true,
            hasActiveChildren: true,
            children: [21, 22],
          ),
        ),
      ),
    );

    expect(thumbnails(tester), [20, 21, 22]);
    expect(find.text('Parent'), findsOneWidget);
    expect(find.text('Child'), findsNWidgets(2));
  });

  displayTest('a family thumbnail loads a post it has not seen', (
    tester,
  ) async {
    await show(
      tester,
      PostFamilySection(
        post: samplePost(
          id: 10,
          relationships: const Relationships(
            parentId: 1000,
            hasChildren: false,
            hasActiveChildren: null,
            children: [],
          ),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(PostThumbnail),
        matching: find.byType(PostImageWidget),
      ),
      findsOneWidget,
    );
  });

  displayTest('the family drops children the server marked inactive', (
    tester,
  ) async {
    await show(
      tester,
      PostFamilySection(
        post: samplePost(
          id: 10,
          relationships: const Relationships(
            parentId: 20,
            hasChildren: true,
            hasActiveChildren: false,
            children: [21],
          ),
        ),
      ),
    );

    expect(thumbnails(tester), [20]);
  });

  Future<void> showFamily(WidgetTester tester, {Set<int> deleted = const {}}) {
    final Map<String, Object?> recorded = env.fake.state.posts.first;
    env.fake.state.posts.addAll([
      for (final int id in [31, 33, 32])
        {
          ...recorded,
          'id': id,
          'relationships': {
            ...(recorded['relationships']! as Map<String, Object?>),
            'parent_id': 30,
          },
          'flags': {
            ...(recorded['flags']! as Map<String, Object?>),
            'deleted': deleted.contains(id),
          },
        },
    ]);
    final Post parent = samplePost(
      id: 30,
      relationships: const Relationships(
        parentId: null,
        hasChildren: true,
        hasActiveChildren: true,
        children: [31, 32, 33],
      ),
    );
    env.client.posts.postCache.set(parent);
    return show(tester, PostFamilySection(post: parent));
  }

  Future<void> openChild(WidgetTester tester, int id) async {
    await tester.tap(
      find.byWidgetPredicate((e) => e is PostThumbnail && e.id == id),
    );
    await env.settle(tester, animating: true);
  }

  int shownPost(WidgetTester tester) {
    final List<Element> pages = find.byType(PostDetail).evaluate().toList();
    double away(Element page) =>
        tester.getTopLeft(find.byWidget(page.widget)).dx.abs();
    pages.sort((a, b) => away(a).compareTo(away(b)));
    return (pages.first.widget as PostDetail).post.id;
  }

  displayTest('a child opens among its siblings, oldest first', (tester) async {
    await showFamily(tester);

    await openChild(tester, 32);
    expect(shownPost(tester), 32);

    await tester.fling(find.byType(PostDetail), const Offset(600, 0), 2000);
    await env.settle(tester, animating: true);
    expect(shownPost(tester), 31);
  });

  displayTest('a child of a cached family opens without waiting', (
    tester,
  ) async {
    await showFamily(tester);

    await tester.tap(
      find.byWidgetPredicate((e) => e is PostThumbnail && e.id == 32),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(shownPost(tester), 32);
    await env.settle(tester, animating: true);
  });

  displayTest('the last child ends the gallery', (tester) async {
    await showFamily(tester);
    await openChild(tester, 33);

    await tester.fling(
      find.byType(PostDetail).first,
      const Offset(-600, 0),
      2000,
    );
    await env.settle(tester, animating: true);

    expect(shownPost(tester), 33);
    expect(
      tester
          .getTopLeft(
            find.byWidgetPredicate((e) => e is PostDetail && e.post.id == 33),
          )
          .dx
          .abs(),
      lessThan(2),
    );
  });

  displayTest('a child the search leaves out opens alone', (tester) async {
    await showFamily(tester, deleted: {32});

    await openChild(tester, 32);

    expect(find.byType(PostLoadingPage), findsOneWidget);
    expect(shownPost(tester), 32);
  });

  displayTest('a pool names itself, its kind and the page of this post', (
    tester,
  ) async {
    env.client.pools.poolCache.set(
      samplePool(id: 30, name: 'sample_pool', postIds: const [21, 10, 23]),
    );
    env.client.pools.poolCache.set(
      samplePool(
        id: 31,
        name: 'sample_collection',
        postIds: const [10, 22],
      ).copyWith(category: PoolCategory.collection),
    );

    await show(
      tester,
      PostPoolsSection(post: samplePost(id: 10, pools: const [30, 31])),
    );

    expect(find.text('sample pool'), findsOneWidget);
    expect(find.text('Series · page 2 of 3'), findsOneWidget);
    expect(find.text('Collection · page 1 of 2'), findsOneWidget);
  });

  displayTest('the pools of a post arrive in one request', (tester) async {
    env.fake.state.pools
      ..clear()
      ..addAll([
        poolJson(40, 'first_pool', posts: const [10]),
        poolJson(41, 'second_pool', posts: const [10]),
      ]);

    await show(
      tester,
      PostPoolsSection(post: samplePost(id: 10, pools: const [40, 41])),
    );

    expect(find.text('first pool'), findsOneWidget);
    expect(find.text('second pool'), findsOneWidget);
    expect(
      env.fake.requests
          .where((e) => e.path.startsWith('/pools'))
          .map((e) => (e.path, e.query['search[id]'])),
      [('/pools.json', '40,41')],
    );
  });

  displayTest('a collapsed pool section reads the pool and the page alone', (
    tester,
  ) async {
    env.client.pools.poolCache.set(
      samplePool(id: 30, name: 'sample_pool', postIds: const [21, 10, 23]),
    );
    env.settings.collapsedPostSections.value = [PostSection.pools.name];

    await show(
      tester,
      PostPoolsSection(post: samplePost(id: 10, pools: const [30])),
    );

    expect(find.text('sample pool · page 2 of 3'), findsOneWidget);
  });

  displayTest('pools wait as tiles while they load', (tester) async {
    env.fake.state.pools
      ..clear()
      ..add(poolJson(30, 'sample_pool', posts: [1000, 1021]));
    final Post post = samplePost(
      id: 1000,
      pools: const [30],
      tags: const {
        'artist': ['tag_32'],
      },
    );
    await tester.runAsync(
      () => tester.pumpWidget(
        env.app(
          Scaffold(
            body: Column(children: [PostPoolsSection(post: post)]),
          ),
        ),
      ),
    );

    expect(
      skeletons(find.byType(PostThumbnail)),
      findsNWidgets(PostPoolEntry.strip),
    );
    await env.settle(tester);
    expect(skeletons(find.byType(PostThumbnail)), findsNothing);
  });

  displayTest('each artist name opens its own search', (tester) async {
    await show(
      tester,
      PostDetailHeader(
        post: samplePost(
          tags: const {
            'artist': ['first_artist', 'second_artist'],
          },
        ),
      ),
    );

    await tester.tap(find.textContaining('second artist'));
    await env.settle(tester);

    expect(
      tester.widget<PostsPage>(find.byType(PostsPage)).params?.tags,
      'second_artist',
    );
  });

  displayTest('a long artist name ends before the votes', (tester) async {
    await show(
      tester,
      PostDetailHeader(
        post: samplePost(
          tags: const {
            'artist': [
              'an_artist_whose_name_runs_far_past_the_width_of_the_screen',
            ],
          },
        ),
      ),
    );

    expect(
      tester.getRect(find.textContaining('an artist')).right,
      lessThanOrEqualTo(tester.getRect(find.byType(VoteDisplay)).left),
    );
  });

  displayTest('a post whose artist tags are all warnings reads no artist', (
    tester,
  ) async {
    await show(
      tester,
      PostDetailHeader(
        post: samplePost(
          tags: const {
            'artist': ['conditional_dnp', 'sound_warning'],
          },
        ),
      ),
    );

    expect(find.text('no artist'), findsOneWidget);
    expect(find.textContaining('conditional'), findsNothing);
  });

  displayTest('the pool strip shows the neighbours of this post and rings it', (
    tester,
  ) async {
    env.client.pools.poolCache.set(
      samplePool(id: 30, postIds: List.generate(9, (i) => i + 1)),
    );
    env.client.posts.postCache.savePage([
      for (int id = 1; id <= 9; id++) samplePost(id: id),
    ]);

    for (final (int current, List<int> expected) in [
      (5, [3, 4, 5, 6, 7]),
      (1, [1, 2, 3, 4, 5]),
      (9, [5, 6, 7, 8, 9]),
    ]) {
      await show(
        tester,
        PostPoolsSection(
          key: ValueKey(current),
          post: samplePost(id: current, pools: const [30]),
        ),
      );

      expect(thumbnails(tester), expected);
      expect(
        tester
            .widgetList<PostThumbnail>(find.byType(PostThumbnail))
            .where(
              (thumbnail) => find
                  .descendant(
                    of: find.byWidget(thumbnail),
                    matching: find.byWidgetPredicate(
                      (e) =>
                          e is DecoratedBox &&
                          e.decoration is BoxDecoration &&
                          (e.decoration as BoxDecoration).border != null,
                    ),
                  )
                  .evaluate()
                  .isNotEmpty,
            )
            .map((e) => e.id),
        [current],
      );
    }
  });

  displayTest('tags group by category with artists first and general last', (
    tester,
  ) async {
    await show(
      tester,
      PostTagsSection(
        post: samplePost(
          tags: const {
            'general': ['solo'],
            'species': ['riolu'],
            'artist': ['sample_artist'],
          },
        ),
      ),
    );

    expect(
      tester
          .widgetList<PostSectionTitle>(find.byType(PostSectionTitle))
          .map((e) => e.label),
      ['Tags', 'artist', 'species', 'general'],
    );
    expect(
      tester.widgetList<QueryChip>(find.byType(QueryChip)).map((e) => e.term),
      ['sample_artist', 'riolu', 'solo'],
    );
  });

  displayTest('a tag you blacklisted, subscribed to or saved shows it in a '
      'stripe as tall as the chip', (tester) async {
    await tester.runAsync(() async {
      await env.client.follows.create(tags: 'riolu', type: FollowType.update);
      await env.client.follows.create(tags: 'solo', type: FollowType.bookmark);
    });
    env.client.traits.value = env.client.traits.value.copyWith(
      denylist: ['spider'],
    );
    await show(
      tester,
      PostTagsSection(
        post: samplePost(
          tags: const {
            'species': ['riolu', 'spider'],
            'general': ['solo', 'aura'],
          },
        ),
      ),
    );

    IconData? icon(String tag) => tester
        .widgetList<Icon>(
          find.descendant(
            of: find.widgetWithText(QueryChip, tag),
            matching: find.byType(Icon),
          ),
        )
        .firstOrNull
        ?.icon;
    expect(icon('riolu'), Icons.notifications);
    expect(icon('solo'), Icons.bookmark);
    expect(icon('spider'), Icons.block);
    expect(icon('aura'), isNull);
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.byIcon(Icons.notifications),
                  matching: find.byType(Container),
                )
                .first,
          )
          .height,
      tester.getSize(find.widgetWithText(QueryChip, 'riolu')).height,
    );
  });

  displayTest('holding a tag opens its actions', (tester) async {
    await show(
      tester,
      PostTagsSection(
        post: samplePost(
          tags: const {
            'species': ['riolu'],
          },
        ),
      ),
    );

    await tester.longPress(find.widgetWithText(QueryChip, 'riolu'));
    await env.settle(tester, animating: true);

    expect(tester.widget<TagSheet>(find.byType(TagSheet)).tag, 'riolu');
  });

  displayTest('a collapsed section stays collapsed on the next post', (
    tester,
  ) async {
    final Post first = samplePost(
      tags: const {
        'general': ['solo'],
      },
    );
    await show(tester, PostTagsSection(post: first));

    await tester.tap(find.byIcon(Icons.expand_less));
    await tester.pump();
    await show(
      tester,
      PostTagsSection(
        key: const ValueKey(2),
        post: first.copyWith(
          id: 2,
          tags: const {
            'general': ['duo'],
          },
        ),
      ),
    );

    expect(env.settings.collapsedPostSections.value, ['tags']);
    expect(find.byType(QueryChip), findsNothing);
    expect(find.text('duo'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
  });

  Post describedIn(int lines) => samplePost().copyWith(
    description: List.filled(lines, 'A line of the description.').join('\n'),
  );

  double descriptionHeight(WidgetTester tester) =>
      tester.getSize(find.byType(HeightLimit)).height;

  displayTest('a long description shows 15 lines and opens on Show more', (
    tester,
  ) async {
    await show(tester, PostDescription(post: describedIn(30)));

    expect(descriptionHeight(tester), 22.0 * 15);

    await tester.tap(find.text('Show more'));
    await tester.pump();

    expect(descriptionHeight(tester), 22.0 * 30);
    expect(find.text('Show less'), findsOneWidget);
  });

  displayTest('a description a fold would hide four lines of shows in full', (
    tester,
  ) async {
    await show(tester, PostDescription(post: describedIn(19)));

    expect(descriptionHeight(tester), 22.0 * 19);
    expect(find.text('Show more'), findsNothing);
  });

  testWidgets('a long description is at its preview height from the start', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PostDescription(
            post: samplePost().copyWith(
              description: List.filled(30, 'A line').join('\n'),
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(HeightLimit)).height, 22.0 * 15);
  });

  Post commentedPost(int count) {
    final Map<String, Object?> template = loadFixtureList(
      'comments.json',
    ).first;
    env.fake.state.comments
      ..clear()
      ..addAll([
        for (int i = 1; i <= count; i++)
          {
            ...template,
            'id': i,
            'post_id': 1000,
            'creator_id': 100 + i,
            'creator_name': 'commenter_$i',
            'body': 'Comment $i',
          },
      ]);
    return samplePost(id: 1000).copyWith(commentCount: count);
  }

  List<String> commenters(WidgetTester tester) => [
    for (final PostCommentPreview preview in tester.widgetList(
      find.byType(PostCommentPreview),
    ))
      preview.comment.creatorName,
  ];

  displayTest(
    'the comments section shows the five newest its filter allows, oldest '
    'first, and links to the rest',
    (tester) async {
      final Post post = commentedPost(7);
      env.traits.value = env.traits.value.copyWith(denylist: ['user:107']);

      await show(tester, PostCommentsSection(post: post));

      expect(commenters(tester), [
        'commenter_3',
        'commenter_4',
        'commenter_5',
        'commenter_6',
      ]);
      expect(find.text('All 7 comments'), findsOneWidget);
      expect(
        env.fake.requests
            .where((e) => e.path == '/comments.json')
            .map((e) => e.query['limit']),
        everyElement('5'),
      );
    },
  );

  displayTest('a comment preview opens its commenter from the avatar', (
    tester,
  ) async {
    await show(tester, PostCommentsSection(post: commentedPost(1)));

    await tester.tap(find.byType(UserSummaryAvatar));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(UserLoadingPage), findsOneWidget);
    expect(find.byType(PostCommentsPage), findsNothing);
  });

  displayTest('comment avatars ask for their users in one request', (
    tester,
  ) async {
    await show(tester, PostCommentsSection(post: commentedPost(4)));

    final List<String?> asked = env.fake.requests
        .where((e) => e.path == '/users.json')
        .map((e) => e.query['search[id]'])
        .toList();

    expect(asked, hasLength(1));
    expect(asked.single!.split(',').toSet(), {'101', '102', '103', '104'});
  });

  displayTest('a post with five comments or fewer shows them all, no link', (
    tester,
  ) async {
    await show(tester, PostCommentsSection(post: commentedPost(2)));

    expect(commenters(tester), ['commenter_1', 'commenter_2']);
    expect(find.textContaining('All 2'), findsNothing);
  });

  displayTest('comment previews wait at their count while loading', (
    tester,
  ) async {
    final Post post = commentedPost(3);
    await tester.runAsync(
      () => tester.pumpWidget(
        env.app(Scaffold(body: PostCommentsSection(post: post))),
      ),
    );

    expect(skeletons(find.byType(PostCommentPreview)), findsNWidgets(3));
    await env.settle(tester);
    expect(skeletons(find.byType(PostCommentPreview)), findsNothing);
    expect(find.byType(PostCommentPreview), findsNWidgets(3));
  });

  displayTest('comments that did not load offer a retry that loads them', (
    tester,
  ) async {
    final Post post = commentedPost(2);
    env.fake.failing.add('/comments.json');

    await show(tester, PostCommentsSection(post: post));

    expect(find.text('Comments did not load.'), findsOneWidget);

    env.fake.failing.clear();
    await tester.tap(find.byType(RetryButton));
    await env.settle(tester);

    expect(commenters(tester), ['commenter_1', 'commenter_2']);
  });

  displayTest('a post opened from a link waits as the page it will be', (
    tester,
  ) async {
    await tester.runAsync(
      () => tester.pumpWidget(env.app(const PostLoadingPage(1000))),
    );

    expect(skeletons(find.byType(PostDetail)), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await env.settle(tester, animating: true);

    expect(skeletons(find.byType(PostDetail)), findsNothing);
    expect(find.byType(PostDetail), findsOneWidget);
  });

  displayTest('a post that did not load says so and loads on a retry', (
    tester,
  ) async {
    env.fake.failing.add('/posts.json');
    await tester.runAsync(
      () => tester.pumpWidget(env.app(const PostLoadingPage(1000))),
    );
    await env.settle(tester, animating: true);

    expect(find.text('Post #1000 did not load'), findsOneWidget);

    env.fake.failing.clear();
    await tester.tap(find.text('Retry'));
    await env.settle(tester, animating: true);

    expect(skeletons(find.byType(PostDetail)), findsNothing);
    expect(find.byType(PostDetail), findsOneWidget);
  });

  displayTest('a post that does not exist says there is none', (tester) async {
    await tester.runAsync(
      () => tester.pumpWidget(env.app(const PostLoadingPage(999999))),
    );
    await env.settle(tester, animating: true);

    expect(find.text('There is no post #999999'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  displayTest('sources group per site and the summary names each site', (
    tester,
  ) async {
    env.settings.collapsedPostSections.value = [PostSection.sources.name];
    const List<String> links = [
      'https://x.com/artist/status/1',
      'https://www.furaffinity.net/view/2',
      'https://pbs.twimg.com/media/a.png',
      'https://d.furaffinity.net/art/b.png',
    ];

    await show(
      tester,
      PostSourcesSection(post: samplePost().copyWith(sources: links)),
    );

    expect(find.text('x.com · furaffinity.net'), findsOneWidget);

    env.settings.collapsedPostSections.value = [];
    await tester.pump();

    expect(
      tester
          .widgetList<PostSourceRow>(find.byType(PostSourceRow))
          .map((e) => e.link),
      [links[0], links[2], links[1], links[3]],
    );
  });

  displayTest('details read the file as type, size and weight', (tester) async {
    await show(
      tester,
      PostDetailsSection(
        post: samplePost(ext: 'png', width: 2480, height: 3508, size: 2516582),
      ),
    );

    expect(find.text('PNG · 2480 × 3508 · 2.4 MB'), findsOneWidget);
  });

  displayTest('More opens its menu above the tab navigator', (tester) async {
    await show(
      tester,
      SizedBox(
        height: 400,
        child: Navigator(
          onGenerateRoute: (_) => MaterialPageRoute(
            builder: (context) => Align(
              alignment: Alignment.bottomCenter,
              child: PostToolbar(post: samplePost()),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();

    final NavigatorState root = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    expect(Navigator.of(tester.element(find.text('Edit'))), same(root));
  });

  displayTest('the comments action carries the comment count', (tester) async {
    await show(
      tester,
      PostToolbar(post: samplePost().copyWith(commentCount: 148)),
    );

    expect(
      find.descendant(
        of: find.byType(PostToolbarCount),
        matching: find.text('148'),
      ),
      findsOneWidget,
    );

    await show(
      tester,
      PostToolbar(post: samplePost().copyWith(commentCount: 0)),
    );

    expect(find.byType(PostToolbarCount), findsNothing);
  });

  displayTest('More offers edit, report, flag and browse', (tester) async {
    await show(tester, PostToolbar(post: samplePost()));

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();

    expect(
      tester
          .widgetList(find.byWidgetPredicate((e) => e is PopupMenuTile))
          .map((e) => (e as PopupMenuTile).title),
      ['Edit', 'Report', 'Flag', 'Browse'],
    );
  });

  displayTest('the favorite button is pink only for a favorite', (
    tester,
  ) async {
    for (final (bool favorited, IconData icon, Color? color) in [
      (true, Icons.favorite, Colors.pinkAccent),
      (false, Icons.favorite_border, null),
    ]) {
      await show(
        tester,
        PostToolbar(
          key: ValueKey(favorited),
          post: samplePost(isFavorited: favorited),
        ),
      );

      final Icon heart = tester.widget<Icon>(
        find.descendant(
          of: find.byType(FavoriteButton),
          matching: find.byType(Icon),
        ),
      );
      expect(heart.icon, icon);
      expect(heart.color == Colors.pinkAccent, color == Colors.pinkAccent);
    }
  });

  displayTest('the favorite button is at the edge of the holding hand', (
    tester,
  ) async {
    for (final (Handedness hand, bool left) in [
      (Handedness.right, false),
      (Handedness.left, true),
    ]) {
      env.settings.handedness.value = hand;
      await show(tester, PostToolbar(post: samplePost()));

      final double favorite = tester.getCenter(find.byType(FavoriteButton)).dx;
      final double share = tester.getCenter(find.byIcon(Icons.share)).dx;
      expect(favorite < share, left, reason: hand.name);
    }
  });

  displayTest('a post named in text shows as hidden when the blacklist hides '
      'it', (tester) async {
    env.traits.value = env.traits.value.copyWith(denylist: ['tag_48']);
    await tester.runAsync(
      () => tester.pumpWidget(
        env.app(
          const Scaffold(
            body: DText('thumb #1021 thumb #1000', selectable: false),
          ),
        ),
      ),
    );
    await env.settle(tester);

    expect(
      find.descendant(
        of: find.byType(PostRelationPreview),
        matching: find.byIcon(Icons.block),
      ),
      findsOneWidget,
    );
    expect(find.byType(PostImageWidget), findsOneWidget);
  });
}
