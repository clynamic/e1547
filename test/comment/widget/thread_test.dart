import 'package:e1547/comment/comment.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/fixtures.dart';
import '../../_support/harness.dart';
import '../../_support/posts.dart';

Comment sampleComment({
  String creatorName = 'commenter',
  DateTime? createdAt,
  DateTime? updatedAt,
  bool hidden = false,
}) {
  final DateTime created = createdAt ?? DateTime(2026, 3);
  return Comment(
    id: 1,
    postId: 1000,
    body: 'Hello',
    createdAt: created,
    updatedAt: updatedAt ?? created,
    creatorId: 1,
    creatorName: creatorName,
    score: 0,
    vote: null,
    warning: null,
    hidden: hidden,
  );
}

void main() {
  final DateTime now = DateTime(2026, 3, 1, 12);

  test('a comment says when it was written, then what sets it apart', () {
    expect(
      commentMeta(
        sampleComment(createdAt: now.subtract(const Duration(hours: 6))),
        now: now,
      ),
      '6 h',
    );
    expect(
      commentMeta(
        sampleComment(
          createdAt: DateTime(2023, 3, 14),
          updatedAt: DateTime(2023, 3, 15),
        ),
        now: now,
      ),
      '${DateFormatting.day(DateTime(2023, 3, 14))} · edited',
    );
    expect(
      commentMeta(
        sampleComment(creatorName: 'me'),
        username: 'me',
        now: now,
      ),
      '12 h · you',
    );
    expect(
      commentMeta(
        sampleComment(creatorName: 'nullma'),
        artists: ['nullma'],
        now: now,
      ),
      '12 h · artist',
    );
  });

  test('the comments line counts them and names the artist', () {
    expect(
      commentsWords(
        samplePost(
          id: 1000,
          tags: {
            'artist': ['nullma'],
          },
        ).copyWith(commentCount: 148),
      ),
      '148 · on a post by nullma',
    );
    expect(
      commentsWords(samplePost(id: 1000).copyWith(commentCount: 3)),
      '3 · on post #1000',
    );
    expect(
      commentsWords(
        samplePost(id: 1000).copyWith(commentCount: 3),
        order: CommentOrder.newest,
      ),
      '3 · newest first',
    );
  });

  group('the thread', () {
    setUpAll(initializeTestApp);

    late TestEnvironment env;

    setUp(() async => env = await TestEnvironment.start());

    tearDown(() => env.dispose());

    Future<void> seed(
      WidgetTester tester, {
      required int count,
      bool signedIn = false,
    }) async {
      if (signedIn) {
        await tester.runAsync(
          () => env.signIn(username: 'tester', credentials: true),
        );
      }
      final Map<String, Object?> post = loadFixtureList('posts.json').first;
      env.fake.state.posts.add({
        ...post,
        'id': 990001,
        'stats': {...(post['stats']! as Map), 'comment_count': count},
        'tags': {
          ...(post['tags']! as Map),
          'artist': ['nullma'],
        },
      });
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
              'post_id': 990001,
              'creator_id': 100 + i,
              'creator_name': i == 2 ? 'tester' : 'commenter_$i',
              'body': 'Comment $i',
            },
        ]);
    }

    Future<void> show(WidgetTester tester) async {
      await tester.runAsync(
        () =>
            tester.pumpWidget(env.app(const PostCommentsPage(postId: 990001))),
      );
      await env.settle(tester, animating: true);
    }

    List<String> names(WidgetTester tester) => [
      for (final CommentTile tile in tester.widgetList(
        find.byType(CommentTile),
      ))
        tile.comment.creatorName,
    ];

    displayTest('the thread reads from the oldest under the post', (
      tester,
    ) async {
      await seed(tester, count: 3);
      await show(tester);

      expect(find.text('Comments'), findsOneWidget);
      expect(find.text('3 · on a post by nullma'), findsOneWidget);
      expect(names(tester), ['commenter_1', 'tester', 'commenter_3']);
    });

    displayTest('a guest reads the thread but cannot write or reply', (
      tester,
    ) async {
      await seed(tester, count: 2);
      await show(tester);

      expect(find.byType(CommentTile), findsNWidgets(2));
      expect(find.text('Write'), findsNothing);
      expect(find.text('Reply'), findsNothing);
    });

    displayTest('holding a comment offers what can be done with it', (
      tester,
    ) async {
      await seed(tester, count: 2, signedIn: true);
      await show(tester);
      expect(find.text('Write'), findsOneWidget);

      await tester.longPress(find.text('Comment 1'));
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        tester
            .widgetList<SheetAction>(find.byType(SheetAction))
            .map((e) => e.title),
        [
          'Reply with quote',
          'Copy text',
          'Copy link',
          'View commenter_1',
          'Report',
        ],
      );

      Navigator.of(tester.element(find.byType(CommentSheet))).pop();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.longPress(find.text('Comment 2'));
      await tester.pump(const Duration(milliseconds: 500));

      final List<String> own = tester
          .widgetList<SheetAction>(find.byType(SheetAction))
          .map((e) => e.title)
          .toList();
      expect(own, contains('Edit'));
      expect(own, isNot(contains('Report')));
    });

    displayTest('the next comments load under the hexagon', (tester) async {
      await seed(tester, count: 90);
      await show(tester);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -20000));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.byWidgetPredicate(
          (e) => e is LoadMoreFooter && e.state == HexagonState.loading,
        ),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await env.settle(tester, animating: true);
    });

    (CommentOrder, bool)? segment(WidgetTester tester) {
      final Finder segments = find.byType(OrderSegments<CommentOrder>);
      if (find
          .descendant(of: segments, matching: find.text('Newest first'))
          .hitTestable()
          .evaluate()
          .isEmpty) {
        return null;
      }
      final OrderSegments<CommentOrder> row = tester.widget(segments);
      return (row.order, true);
    }

    bool dimmed(WidgetTester tester) =>
        tester.widget<SliverDim>(find.byType(SliverDim)).dimmed;

    displayTest('the order unfolds above the thread and turns it to the '
        'newest first', (tester) async {
      await seed(tester, count: 3);
      await show(tester);
      expect(segment(tester), isNull);

      await tester.tap(find.text('Oldest first'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(segment(tester), (CommentOrder.oldest, true));
      expect(dimmed(tester), isTrue);
      expect(find.byIcon(Icons.arrow_drop_up), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Newest first').hitTestable()).dy,
        lessThan(tester.getTopLeft(find.text('Comment 1')).dy),
      );

      await tester.tap(find.text('Newest first').hitTestable());
      await env.settle(tester, animating: true);

      expect(names(tester), ['commenter_3', 'tester', 'commenter_1']);
      expect(find.text('3 · newest first'), findsOneWidget);
      expect(segment(tester), isNull);
      expect(dimmed(tester), isFalse);
      expect(find.byIcon(Icons.arrow_drop_down), findsOneWidget);
    });

    displayTest('a tap on the dimmed thread folds the order away', (
      tester,
    ) async {
      await seed(tester, count: 3);
      await show(tester);
      await tester.tap(find.text('Oldest first'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(segment(tester), isNotNull);

      await tester.tapAt(tester.getCenter(find.text('Comment 2')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(segment(tester), isNull);
      expect(dimmed(tester), isFalse);
      expect(names(tester), ['commenter_1', 'tester', 'commenter_3']);
    });

    displayTest('scrolled, the order unfolds under the collapsed bar', (
      tester,
    ) async {
      await seed(tester, count: 30);
      await show(tester);
      final ScrollPosition position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      position.jumpTo(1500);
      await tester.pump();

      await tester.tap(find.text('Oldest first'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        tester.getTopLeft(find.byType(OrderSegments<CommentOrder>)).dy,
        closeTo(largeTitleBarHeight, 1),
      );
      expect(segment(tester), (CommentOrder.oldest, true));
    });

    displayTest('pulling the thread down says when nothing is new', (
      tester,
    ) async {
      await seed(tester, count: 3);
      await show(tester);

      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.text('Comment 1')),
      );
      for (int i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, 60));
        await tester.pump();
      }
      await gesture.up();
      await env.settle(tester, animating: true);
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        tester.getTopLeft(find.text('Up to date')).dy,
        greaterThanOrEqualTo(
          largeTitleExpanded(tester.element(find.text('Comments'))),
        ),
      );
      await tester.pump(refreshNoteDuration);
      await env.settle(tester, animating: true);
    });

    displayTest('the avatar and name of a commenter open their page', (
      tester,
    ) async {
      await seed(tester, count: 1);
      await show(tester);

      await tester.tap(find.text('commenter_1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(UserLoadingPage), findsOneWidget);

      Navigator.of(tester.element(find.byType(UserLoadingPage))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.byType(UserSummaryAvatar));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(UserLoadingPage), findsOneWidget);
      expect(find.byType(PostLoadingPage), findsNothing);
    });

    displayTest('the thread covers the tab bar', (tester) async {
      await seed(tester, count: 1);
      final NavBarCover cover = NavBarCover();
      addTearDown(cover.dispose);
      await tester.runAsync(
        () => tester.pumpWidget(
          env.app(
            NavBarCoverScope(
              cover: cover,
              child: const PostCommentsPage(postId: 990001),
            ),
          ),
        ),
      );
      await env.settle(tester, animating: true);

      expect(cover.covered, isTrue);
    });

    displayTest('the post image flies into the header', (tester) async {
      await seed(tester, count: 1);
      await show(tester);

      expect(
        tester.widget<ContentHero>(find.byType(ContentHero)).tag,
        '/posts/990001',
      );
    });
  });
}
