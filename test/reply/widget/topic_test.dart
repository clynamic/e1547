import 'package:e1547/app/app.dart';
import 'package:e1547/reply/reply.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';

void main() {
  test('the opening post is first when oldest first, last of the last page '
      'when newest first', () {
    expect(
      replyOpens(order: ReplyOrder.oldest, index: 0, count: 3, hasMore: true),
      isTrue,
    );
    expect(
      replyOpens(order: ReplyOrder.oldest, index: 2, count: 3, hasMore: false),
      isFalse,
    );
    expect(
      replyOpens(order: ReplyOrder.newest, index: 2, count: 3, hasMore: false),
      isTrue,
    );
    expect(
      replyOpens(order: ReplyOrder.newest, index: 2, count: 3, hasMore: true),
      isFalse,
    );
  });

  test('a reply says when it was edited or is hidden', () {
    final DateTime now = DateTime(2026, 10, 2, 12);
    Reply reply({Duration edited = Duration.zero, bool hidden = false}) =>
        Reply(
          id: 1,
          creatorId: 1,
          creator: 'starter',
          createdAt: now.subtract(const Duration(hours: 2)),
          updaterId: 1,
          updater: 'starter',
          updatedAt: now.subtract(const Duration(hours: 2)).add(edited),
          body: 'text',
          topicId: 7,
          warning: null,
          hidden: hidden,
        );

    expect(replyMeta(reply(), now: now), '2 h');
    expect(
      replyMeta(reply(edited: const Duration(minutes: 5)), now: now),
      '2 h · edited',
    );
    expect(replyMeta(reply(hidden: true), now: now), '2 h · hidden');
  });

  group('the topic page', () {
    setUpAll(initializeTestApp);

    late TestEnvironment env;

    setUp(() async => env = await TestEnvironment.start(signedIn: true));

    tearDown(() => env.dispose());

    Topic topic({bool locked = false}) => Topic(
      id: 7,
      creatorId: 1,
      creator: 'starter',
      createdAt: DateTime.utc(2026, 10),
      updaterId: 2,
      updater: 'replier',
      updatedAt: DateTime.utc(2026, 10, 2),
      title: 'Thumbnails not loading',
      responseCount: 3,
      sticky: false,
      locked: locked,
      hidden: false,
      categoryId: 11,
    );

    Map<String, Object?> reply(int id, String creator, String body) => {
      'id': id,
      'created_at': '2026-10-0${id}T12:00:00.000Z',
      'updated_at': '2026-10-0${id}T12:00:00.000Z',
      'body': body,
      'creator_id': id,
      'updater_id': id,
      'topic_id': 7,
      'is_hidden': false,
      'warning_type': null,
      'warning_user_id': null,
      'creator_name': creator,
      'updater_name': creator,
    };

    Future<void> open(WidgetTester tester, {bool locked = false}) async {
      env.fake.state.replies
        ..clear()
        ..addAll([
          reply(1, 'starter', 'Thumbnails stopped loading.'),
          reply(2, 'replier', 'Does it happen without the script?'),
          reply(3, 'starter', 'Only with it on.'),
        ]);
      final NavBarDocks docks = NavBarDocks();
      await tester.pumpWidget(
        env.app(
          Column(
            children: [
              Expanded(
                child: NavBarDockScope(
                  docks: docks,
                  child: TopicRepliesPage(topic: topic(locked: locked)),
                ),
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
      await env.settle(tester);
    }

    Finder row(String body) => find.ancestor(
      of: find.textContaining(body, findRichText: true),
      matching: find.byType(ReplyRow),
    );

    bool opens(WidgetTester tester, String body) =>
        tester.widget<ReplyRow>(row(body)).opening;

    displayTest('the title names the topic, its category and its replies '
        'without the opening post', (tester) async {
      await open(tester);

      expect(find.text('Thumbnails not loading'), findsWidgets);
      expect(find.text('Bugs and features · 2 replies'), findsOneWidget);
    });

    displayTest('the opening post says it started the topic, in either '
        'order', (tester) async {
      await open(tester);
      expect(opens(tester, 'Thumbnails stopped'), isTrue);
      expect(opens(tester, 'Only with it on'), isFalse);
      expect(
        find.descendant(
          of: row('Thumbnails stopped'),
          matching: find.textContaining('started this', findRichText: true),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Oldest first'));
      await env.settle(tester);
      await tester.tap(find.text('Newest first'));
      await env.settle(tester);

      expect(
        env.fake.requests
            .where((e) => e.path == '/forum_posts.json')
            .last
            .query['search[order]'],
        'id_desc',
      );
      expect(opens(tester, 'Thumbnails stopped'), isTrue);
      expect(opens(tester, 'Only with it on'), isFalse);
    });

    displayTest('an open topic offers Reply, a locked one says replies are '
        'closed instead', (tester) async {
      await open(tester);
      expect(find.widgetWithText(TitleAction, 'Reply'), findsOneWidget);
      expect(find.text('Locked · replies are closed'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await open(tester, locked: true);
      expect(find.widgetWithText(TitleAction, 'Reply'), findsNothing);
      expect(find.text('Locked · replies are closed'), findsOneWidget);
    });

    displayTest('a topic opened by number waits as its page', (tester) async {
      await tester.runAsync(
        () => tester.pumpWidget(env.app(const TopicLoadingPage(1140))),
      );

      expect(skeletons(find.byType(ReplyRow)), findsWidgets);
      await env.settle(tester);
      expect(skeletons(find.byType(ReplyRow)), findsNothing);
      expect(find.text('Title 1'), findsWidgets);
    });

    displayTest('a topic that does not exist says there is none', (
      tester,
    ) async {
      await tester.runAsync(
        () => tester.pumpWidget(env.app(const TopicLoadingPage(999999))),
      );
      await env.settle(tester);

      expect(find.text('There is no such topic'), findsOneWidget);
    });
  });
}
