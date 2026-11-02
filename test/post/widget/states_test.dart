import 'dart:math';

import 'package:dio/dio.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';
import '../../_support/posts.dart';

void main() {
  late TestEnvironment env;

  setUpAll(initializeTestApp);

  setUp(
    () async => env = await TestEnvironment.start(denylist: ['gore', 'spider']),
  );

  tearDown(() => env.dispose());

  bool animating = false;

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    PostFilter? filter,
    PostParamsController? params,
  }) async {
    final PostFilter postFilter = filter ?? PostFilter(env.client);
    await tester.pumpWidget(
      env.app(
        FilterControllerProvider<PostFilter, Post>.value(
          value: postFilter,
          child: ChangeNotifierProvider.value(
            value: params ?? PostParamsController(),
            child: Scaffold(body: child),
          ),
        ),
      ),
    );
    await env.settle(tester, animating: animating);
  }

  displayTest('a cover shows the image of its post, or why it has none', (
    tester,
  ) async {
    env.client.posts.postCache.savePage([
      samplePost(id: 8, file: 'http://example.invalid/8.jpg'),
      samplePost(id: 9),
      samplePost(id: 10, isDeleted: true),
      samplePost(
        id: 11,
        file: 'http://example.invalid/11.jpg',
        tags: const {
          'general': ['spider'],
        },
      ),
    ]);
    await show(
      tester,
      const Row(
        children: [
          SizedBox.square(dimension: 64, child: PostCover(id: 8)),
          SizedBox.square(dimension: 64, child: PostCover(id: 9)),
          SizedBox.square(dimension: 64, child: PostCover(id: 10)),
          SizedBox.square(dimension: 64, child: PostCover(id: 11)),
          SizedBox.square(dimension: 64, child: PostCover(id: 12)),
        ],
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester
          .widgetList<PostCover>(
            find.ancestor(
              of: find.byType(PostImageWidget),
              matching: find.byType(PostCover),
            ),
          )
          .map((e) => e.id),
      [8],
    );
    expect(
      {
        for (final IconData icon in [Icons.lock, Icons.delete, Icons.block])
          icon: tester
              .widgetList<PostCover>(
                find.ancestor(
                  of: find.byIcon(icon),
                  matching: find.byType(PostCover),
                ),
              )
              .map((e) => e.id)
              .toList(),
      },
      {
        Icons.lock: [9, 12],
        Icons.delete: [10],
        Icons.block: [11],
      },
    );
  });

  displayTest('covers shown together load in one request', (tester) async {
    final List<int> ids = [
      for (final Map<String, Object?> post in env.fake.state.posts.take(3))
        post['id']! as int,
    ];

    await show(
      tester,
      Row(
        children: [
          for (final int id in ids)
            SizedBox.square(dimension: 64, child: PostCover(id: id)),
        ],
      ),
    );

    expect(
      env.fake.requests
          .where((e) => e.path == '/posts.json')
          .map((e) => e.query['tags']),
      ['id:${ids.join(',')} status:any'],
    );
    expect(find.byType(PostImageWidget), findsNWidgets(3));
  });

  Future<List<Rect>> showSkeleton(
    WidgetTester tester,
    GridQuilt stagger,
  ) async {
    animating = true;
    addTearDown(() => animating = false);
    await show(
      tester,
      TileLayout(
        tileSize: 200,
        stagger: stagger,
        child: CustomScrollView(
          slivers: [
            PostGridSliver(
              state: PagingState<int, Post>(isLoading: true),
              fetchNextPage: () {},
            ),
          ],
        ),
      ),
    );
    final Finder tiles = skeletons(find.byType(PostImageTile));
    return [
      for (int i = 0; i < tiles.evaluate().length; i++)
        tester.getRect(tiles.at(i)),
    ];
  }

  testWidgets(
    'a square grid loads behind placeholder tiles the size of its posts',
    (tester) async {
      final List<Rect> tiles = await showSkeleton(tester, GridQuilt.square);
      await show(
        tester,
        TileLayout(
          tileSize: 200,
          child: CustomScrollView(
            slivers: [
              PostGridSliver(
                state: PagingState<int, Post>(
                  pages: [
                    [samplePost(), samplePost(id: 2)],
                  ],
                  keys: const [1],
                ),
                fetchNextPage: () {},
              ),
            ],
          ),
        ),
      );
      final Size post = tester.getSize(find.byType(PostImageTile).first);

      expect(tiles, isNotEmpty);
      for (final Rect tile in tiles) {
        expect(tile.size, post);
      }
    },
  );

  testWidgets(
    'a masonry grid loads behind placeholder columns that start at the top',
    (tester) async {
      final List<Rect> tiles = await showSkeleton(tester, GridQuilt.vertical);

      final double top = tiles.map((e) => e.top).reduce(min);
      final Set<double> columns = tiles.map((e) => e.left).toSet();
      expect(columns, hasLength(4));
      for (final double left in columns) {
        expect(
          tiles.where((e) => e.left == left).map((e) => e.top).reduce(min),
          top,
        );
      }
      expect(tiles.map((e) => e.height).toSet().length, greaterThan(1));
    },
  );

  testWidgets('a feed loads behind placeholder feed posts', (tester) async {
    animating = true;
    addTearDown(() => animating = false);
    await show(
      tester,
      CustomScrollView(
        slivers: [
          PostTimelineSliver(
            state: PagingState<int, Post>(isLoading: true),
            fetchNextPage: () {},
          ),
        ],
      ),
    );

    expect(skeletons(find.byType(PostFeedTile)), findsWidgets);
    expect(skeletons(find.byType(PostTile)), findsNothing);
  });

  displayTest('no posts offers to remove the last term in a new page', (
    tester,
  ) async {
    final PostParamsController params = PostParamsController(
      initial: const PostParams(tags: 'riolu solo rating:s'),
    );
    addTearDown(params.dispose);
    await show(tester, const PostResultsEmpty(), params: params);

    expect(find.text('No posts'), findsOneWidget);
    await tester.tap(find.text('Remove rating:s'));
    await env.settle(tester, animating: animating);

    expect(
      tester.widget<PostsPage>(find.byType(PostsPage).last).params?.tags,
      'riolu solo',
    );
    expect(params.value.tags, 'riolu solo rating:s');
  });

  testWidgets('no posts sits above the bars over the bottom of the page', (
    tester,
  ) async {
    await show(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(padding: const EdgeInsets.only(bottom: 120)),
          child: TileLayout(
            child: CustomScrollView(
              slivers: [
                PostGridSliver(
                  state: PagingState<int, Post>(
                    pages: const [[]],
                    keys: const [1],
                    hasNextPage: false,
                  ),
                  fetchNextPage: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(
      tester.getBottomLeft(find.text('No posts')).dy,
      lessThanOrEqualTo(tester.getSize(find.byType(Scaffold)).height - 120),
    );
  });

  testWidgets('a feed with no posts offers nothing to remove', (tester) async {
    final PostParamsController params = PostParamsController(
      initial: const PostParams(tags: 'order:rank'),
      canSearch: false,
    );
    addTearDown(params.dispose);
    await show(tester, const PostResultsEmpty(), params: params);

    expect(find.text('No posts'), findsOneWidget);
    expect(find.textContaining('Remove'), findsNothing);
  });

  displayTest('a page the blacklist emptied names its lines and shows them', (
    tester,
  ) async {
    final PostFilter filter = PostFilter(env.client)
      ..track('page', [
        samplePost(
          tags: const {
            'general': ['spider'],
          },
        ),
        samplePost(
          id: 2,
          tags: const {
            'general': ['spider', 'gore'],
          },
        ),
      ]);
    addTearDown(filter.dispose);
    await show(tester, const PostResultsEmpty(), filter: filter);

    expect(find.text('2 posts hidden'), findsOneWidget);
    expect(find.text('No posts'), findsNothing);
    expect(
      tester.getTopLeft(find.text('spider')).dy,
      lessThan(tester.getTopLeft(find.text('gore')).dy),
    );
    await tester.tap(find.text('Show 2 posts'));

    expect(filter.denying, isFalse);
  });

  testWidgets('a lost connection says the host did not answer', (tester) async {
    int retries = 0;
    await show(
      tester,
      LoadFailure(
        error: DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.connectionError,
        ),
        onRetry: () => retries++,
      ),
    );

    expect(find.text('No connection'), findsOneWidget);
    expect(
      find.text('${Uri.parse(env.fake.url).host} did not answer.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('a server error says the page did not load', (tester) async {
    await show(
      tester,
      LoadFailure(
        error: DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: RequestOptions(), statusCode: 503),
        ),
      ),
    );

    expect(find.text('Did not load'), findsOneWidget);
    expect(find.text('No connection'), findsNothing);
  });

  int fetches = 0;

  Future<void> showGrid(
    WidgetTester tester,
    PagingState<int, Post> state,
  ) async {
    fetches = 0;
    final PostFilter filter = PostFilter(env.client)
      ..track('page', [
        samplePost(
          id: 7,
          tags: const {
            'general': ['spider'],
          },
        ),
      ]);
    addTearDown(filter.dispose);
    await show(
      tester,
      TileLayout(
        child: CustomScrollView(
          slivers: [
            PostGridSliver(state: state, fetchNextPage: () => fetches++),
          ],
        ),
      ),
      filter: filter,
    );
    await tester.scrollUntilVisible(
      find.byType(LoadMoreFooter),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }

  final List<Post> shown = [samplePost(id: 3), samplePost(id: 4)];

  displayTest('a later page loads under a moving hexagon', (tester) async {
    animating = true;
    addTearDown(() => animating = false);
    await showGrid(
      tester,
      PagingState(pages: [shown], keys: const [1], isLoading: true),
    );

    final LoadMoreFooter footer = tester.widget(find.byType(LoadMoreFooter));
    expect(footer.state, HexagonState.loading);
  });

  displayTest('a page that did not load names itself and retries', (
    tester,
  ) async {
    await showGrid(
      tester,
      PagingState(
        pages: [shown, shown],
        keys: const [1, 2],
        error: Exception('failed'),
      ),
    );

    expect(find.text('Page 3 did not load'), findsOneWidget);
    final int before = fetches;
    await tester.tap(find.text('Retry'));
    expect(fetches, before + 1);
  });

  displayTest('the end of the results closes the hexagon', (tester) async {
    await showGrid(
      tester,
      PagingState(pages: [shown], keys: const [1], hasNextPage: false),
    );

    final LoadMoreFooter footer = tester.widget(find.byType(LoadMoreFooter));
    expect(footer.state, HexagonState.end);
    expect(find.text('No more posts'), findsOneWidget);
  });

  Future<void> pull(WidgetTester tester) async {
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, 500),
    );
    await tester.pump();
    await env.settle(tester, animating: true);
  }

  displayTest('a refresh that ends after its page closed leaves quietly', (
    tester,
  ) async {
    await show(tester, const PostsPage());

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, 500),
    );
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await env.settle(tester, animating: true);

    expect(tester.takeException(), isNull);
  });

  displayTest('a refresh that brings nothing new says so', (tester) async {
    await show(tester, const PostsPage());
    expect(find.byType(PostTile), findsWidgets);

    await pull(tester);

    expect(find.text('Up to date'), findsOneWidget);
    await tester.pump(refreshNoteDuration);
    await tester.pumpAndSettle();
    expect(find.text('Up to date'), findsNothing);
  });

  displayTest('a refresh that fails keeps the page and offers a retry', (
    tester,
  ) async {
    await show(tester, const PostsPage());
    final int shown = find.byType(PostTile).evaluate().length;
    final String host = Uri.parse(env.fake.url).host;
    await tester.runAsync(env.fake.stop);

    await pull(tester);

    expect(find.text('$host did not answer.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RefreshFailedNote),
        matching: find.text('Retry'),
      ),
      findsOneWidget,
    );
    expect(find.byType(PostTile).evaluate().length, shown);
    await tester.pump(refreshNoteDuration);
    await tester.pumpAndSettle();
  });

  displayTest('holding a post turns the dock into the selection bar', (
    tester,
  ) async {
    final NavBarDocks docks = NavBarDocks();
    addTearDown(docks.dispose);
    await show(tester, NavBarDockScope(docks: docks, child: const PostsPage()));
    expect(docks.full, isFalse);
    expect(docks.current, isNotNull);

    await tester.longPress(find.byType(PostTile).first);
    await tester.pump();
    await tester.pump();

    expect(docks.full, isTrue);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Builder(builder: docks.current!)),
      ),
    );
    expect(find.text('1 post'), findsOneWidget);
  });

  displayTest(
    "a card cover takes its post's shape in a staggered grid and the tile's "
    'shape in a square one',
    (tester) async {
      Future<Size> cover(GridQuilt stagger) async {
        await show(
          tester,
          TileLayout(
            tileSize: 200,
            stagger: stagger,
            child: const Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 280, child: CardCover(id: 1042)),
            ),
          ),
        );
        return tester.getSize(find.byType(CardCover));
      }

      expect((await cover(GridQuilt.vertical)).height, closeTo(280 / 1.4, 1));
      expect((await cover(GridQuilt.square)).height, closeTo(280 * 1.2, 1));
    },
  );
}
