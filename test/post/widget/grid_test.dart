import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';
import '../../_support/posts.dart';

void main() {
  setUpAll(initializeTestApp);

  late TestEnvironment env;

  setUp(() async => env = await TestEnvironment.start());

  tearDown(() => env.dispose());

  Future<void> show(
    WidgetTester tester,
    PagingState<int, Post> state, {
    GridQuilt? stagger,
  }) => tester.pumpWidget(
    env.app(
      Scaffold(
        body: TileLayout(
          stagger: stagger,
          child: CustomScrollView(
            slivers: [PostGridSliver(state: state, fetchNextPage: () {})],
          ),
        ),
      ),
    ),
  );

  displayTest('a grid loading its first page shows ghost tiles', (
    tester,
  ) async {
    await show(tester, PagingState<int, Post>(isLoading: true));

    expect(skeletons(find.byType(PostImageTile)), findsWidgets);
  });

  displayTest('a loaded grid shows its posts and no ghosts', (tester) async {
    await show(
      tester,
      PagingState<int, Post>(
        pages: [
          [samplePost(id: 7)],
        ],
        keys: const [1],
        hasNextPage: false,
      ),
    );

    expect(find.byType(PostImageTile), findsOneWidget);
    expect(skeletons(find.byType(PostImageTile)), findsNothing);
  });

  displayTest('a staggered grid keeps each tile between half and twice as wide '
      'as it is tall', (tester) async {
    await show(
      tester,
      PagingState<int, Post>(
        pages: [
          [
            samplePost(id: 2, width: 10, height: 1000),
            samplePost(id: 3, width: 1000, height: 10),
            samplePost(id: 4, width: 0, height: 0),
          ],
        ],
        keys: const [1],
        hasNextPage: false,
      ),
      stagger: GridQuilt.vertical,
    );

    expect(
      [
        for (final Element tile in find.byType(PostTile).evaluate())
          tile.size!.aspectRatio,
      ],
      [0.5, 2, 1],
    );
  });
}
