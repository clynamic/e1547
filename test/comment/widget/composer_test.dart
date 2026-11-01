import 'package:e1547/comment/comment.dart';
import 'package:e1547/markup/markup.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/fixtures.dart';
import '../../_support/harness.dart';
import '../../_support/posts.dart';
import 'thread_test.dart' show sampleComment;

void main() {
  test('the composer names what is written and where', () {
    final Comment comment = sampleComment();
    expect(commentComposerTitle(), 'Comment');
    expect(commentComposerTitle(replyTo: comment), 'Reply to commenter');
    expect(commentComposerTitle(editing: comment), 'Edit comment');
    expect(
      commentComposerSubtitle(
        samplePost(
          id: 1000,
          tags: {
            'artist': ['nullma'],
          },
        ),
        1000,
      ),
      'On a post by nullma',
    );
    expect(
      commentComposerSubtitle(samplePost(id: 1000), 1000),
      'On post #1000',
    );
  });

  group('the composer', () {
    setUpAll(initializeTestApp);

    late TestEnvironment env;

    setUp(() async => env = await TestEnvironment.start());

    tearDown(() => env.dispose());

    Future<void> show(WidgetTester tester, {int count = 3}) async {
      await tester.runAsync(
        () => env.signIn(username: 'tester', credentials: true),
      );
      final Map<String, Object?> post = loadFixtureList('posts.json').first;
      env.fake.state.posts.add({
        ...post,
        'id': 990001,
        'comment_count': count,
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
      await tester.runAsync(
        () =>
            tester.pumpWidget(env.app(const PostCommentsPage(postId: 990001))),
      );
      await env.settle(tester, animating: true);
    }

    Future<void> open(WidgetTester tester, Finder button) async {
      await tester.tap(button);
      await env.settle(tester, animating: true);
    }

    VoidCallback? post(WidgetTester tester, [String label = 'Post']) => tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, label))
        .onPressed;

    Color? shade(WidgetTester tester, String body) =>
        (tester
                    .widget<Ink>(
                      find
                          .ancestor(
                            of: find.text(body, findRichText: true),
                            matching: find.byType(Ink),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration?)
            ?.color;

    displayTest('the composer covers the tab bar', (tester) async {
      await show(tester);
      final NavBarCover cover = NavBarCover();
      addTearDown(cover.dispose);
      await tester.runAsync(
        () => tester.pumpWidget(
          env.app(
            NavBarCoverScope(
              cover: cover,
              child: const CommentComposerPage(postId: 990001),
            ),
          ),
        ),
      );
      await env.settle(tester, animating: true);

      expect(cover.covered, isTrue);
    });

    displayTest('Post wakes once the comment has text', (tester) async {
      await show(tester);
      await open(tester, find.text('Write'));

      expect(find.text('Comment'), findsOneWidget);
      expect(find.text('On a post by nullma'), findsOneWidget);
      expect(post(tester), isNull);

      await tester.enterText(find.byType(TextField), 'Hello there');
      await tester.pump();

      expect(post(tester), isNotNull);
    });

    displayTest(
      'a posted comment is sent and shown marked at the end of the thread',
      (tester) async {
        await show(tester, count: 30);
        await open(tester, find.text('Write'));

        await tester.enterText(find.byType(TextField), 'Hello there');
        await tester.pump();
        await tester.tap(find.text('Post'));
        await env.settle(tester, animating: true);
        await tester.pump(const Duration(seconds: 1));
        await env.settle(tester, animating: true);

        expect(env.fake.state.comments.last['body'], 'Hello there');
        expect(find.byType(CommentComposerPage), findsNothing);
        expect(
          find.text('Hello there', findRichText: true).hitTestable(),
          findsOneWidget,
        );
        expect(shade(tester, 'Hello there'), isNotNull);
        await tester.scrollUntilVisible(
          find.text('Comment 29', findRichText: true),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(shade(tester, 'Comment 29'), isNull);
      },
    );

    displayTest('a reply sends the quote above the text', (tester) async {
      await show(tester);
      await open(tester, find.text('Reply').first);

      expect(find.text('Reply to commenter_1'), findsOneWidget);
      expect(find.text('Quoting commenter_1'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Agreed');
      await tester.pump();
      await tester.tap(find.text('Post'));
      await env.settle(tester, animating: true);

      expect(
        env.fake.state.comments.last['body'],
        '[quote]"commenter_1":/users/101 said:\nComment 1[/quote]\nAgreed',
      );
    });

    displayTest('a quote taken away sends the text alone', (tester) async {
      await show(tester);
      await open(tester, find.text('Reply').first);

      await tester.tap(find.byTooltip('Remove quote'));
      await tester.pump();
      expect(find.text('Quoting commenter_1'), findsNothing);

      await tester.enterText(find.byType(TextField), 'Agreed');
      await tester.pump();
      await tester.tap(find.text('Post'));
      await env.settle(tester, animating: true);

      expect(env.fake.state.comments.last['body'], 'Agreed');
    });

    displayTest('the preview shows the comment as it will read', (
      tester,
    ) async {
      await show(tester);
      await open(tester, find.text('Write'));

      await tester.enterText(find.byType(TextField), '[b]Bold[/b] words');
      await tester.pump();
      await tester.tap(find.text('Preview'));
      await tester.pump();

      expect(find.byType(TextField), findsNothing);
      expect(find.text('tester · now', findRichText: true), findsOneWidget);
      expect(
        tester.widget<DText>(find.byType(DText)).value,
        '[b]Bold[/b] words',
      );
      expect(find.text('Bold words', findRichText: true), findsOneWidget);

      await tester.tap(find.byTooltip('Italic'));
      await tester.pump();

      expect(find.byType(TextField), findsOneWidget);
    });

    displayTest('leaving with text asks before throwing it away', (
      tester,
    ) async {
      await show(tester);
      await open(tester, find.text('Write'));
      await tester.enterText(find.byType(TextField), 'Hello there');
      await tester.pump();

      await tester.tap(find.byTooltip('Close'));
      await env.settle(tester, animating: true);
      expect(find.text('Throw this comment away?'), findsOneWidget);

      await tester.tap(find.text('Keep writing'));
      await env.settle(tester, animating: true);
      expect(find.byType(CommentComposerPage), findsOneWidget);
      expect(find.text('Hello there'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await env.settle(tester, animating: true);
      await tester.tap(find.text('Throw away'));
      await env.settle(tester, animating: true);

      expect(find.byType(CommentComposerPage), findsNothing);
      expect(env.fake.state.comments, hasLength(3));
    });

    displayTest('leaving an empty comment closes it at once', (tester) async {
      await show(tester);
      await open(tester, find.text('Write'));

      await tester.tap(find.byTooltip('Close'));
      await env.settle(tester, animating: true);

      expect(find.byType(CommentComposerPage), findsNothing);
    });

    displayTest('an edit saves the changed text over the comment', (
      tester,
    ) async {
      await show(tester);
      await tester.longPress(find.text('Comment 2', findRichText: true));
      await tester.pump(const Duration(milliseconds: 500));
      await open(tester, find.text('Edit'));

      expect(find.text('Edit comment'), findsOneWidget);
      expect(find.text('Comment 2'), findsOneWidget);
      expect(post(tester, 'Save'), isNull);

      await tester.enterText(find.byType(TextField), ' ');
      await tester.pump();
      expect(post(tester, 'Save'), isNull);

      await tester.enterText(find.byType(TextField), 'Comment 2, fixed');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await env.settle(tester, animating: true);
      await tester.pump(const Duration(seconds: 1));

      expect(
        env.fake.state.comments.firstWhere((e) => e['id'] == 2)['body'],
        'Comment 2, fixed',
      );
      expect(find.byType(CommentComposerPage), findsNothing);
    });

    displayTest('a failed post keeps the text and says so', (tester) async {
      await show(tester);
      await open(tester, find.text('Write'));
      await tester.enterText(find.byType(TextField), 'Hello there');
      await tester.pump();

      env.fake.failing.add('/comments.json');
      await tester.tap(find.text('Post'));
      await env.settle(tester, animating: true);
      env.fake.failing.clear();

      expect(find.text('Failed to post comment'), findsOneWidget);
      expect(find.byType(CommentComposerPage), findsOneWidget);
      expect(find.text('Hello there'), findsOneWidget);
      expect(post(tester), isNotNull);
      await tester.pump(const Duration(seconds: 2));
    });
  });
}
