import 'package:e1547/follow/follow.dart';
import 'package:e1547/history/history.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/fake_e621.dart';
import '../../_support/harness.dart';
import '../../_support/pools.dart';
import '../../_support/posts.dart';

void main() {
  group('QueryLine', () {
    testWidgets('a query shows each tag with its prefix and spaces', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: QueryLine(query: 'riolu -human ~hi_res')),
        ),
      );

      expect(find.text('riolu', findRichText: true), findsOneWidget);
      expect(find.text('\u2212human', findRichText: true), findsOneWidget);
      expect(find.text('~hi res', findRichText: true), findsOneWidget);
    });

    testWidgets('an empty query shows the search hint', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: QueryLine(query: '  ')),
        ),
      );

      expect(find.text('Search'), findsOneWidget);
    });

    testWidgets('a group in a search row reads as words', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: QueryLine(
              query: 'riolu ( ~solo ~duo ) -( ~sketch ~comic ) ~( fox duo )',
            ),
          ),
        ),
      );

      expect(find.text('any of solo, duo', findRichText: true), findsOneWidget);
      expect(
        find.text('none of sketch, comic', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('~all of fox, duo', findRichText: true), findsOneWidget);
      expect(find.text('(', findRichText: true), findsNothing);
    });
  });

  group('PostSearchSheet', () {
    late TestEnvironment env;

    setUpAll(initializeTestApp);

    setUp(() async {
      env = await TestEnvironment.start();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('flutter_keyboard_visibility'),
            (call) async => null,
          );
      env.fake.state.tags.addAll([
        for (final (int index, String name) in [
          'riolu',
          'solo',
          'aura',
        ].indexed)
          {
            'id': index + 1,
            'name': name,
            'category': TagCategory.species.id,
            'post_count': 9800,
          },
      ]);
    });

    tearDown(() => env.dispose());

    Future<List<String>> openSheet(
      WidgetTester tester, {
      List<Post> posts = const [],
      ValueChanged<Pool>? onOpenPool,
    }) async {
      final List<String> submitted = [];
      await env.showSheet(
        tester,
        (context) => PostSearchSheet(
          query: 'riolu',
          posts: posts,
          onSubmit: submitted.add,
          onAllRecent: () {},
          onOpenPool: onOpenPool,
        ),
      );
      return submitted;
    }

    Future<void> search(String tags, DateTime at) => env.client.histories.add(
      HistoryRequest(
        visitedAt: at,
        link: Uri(path: '/posts', queryParameters: {'tags': tags}).toString(),
        category: HistoryCategory.searches,
        type: HistoryType.posts,
      ),
    );

    displayTest('the search mark submits the query and closes the sheet', (
      tester,
    ) async {
      final List<String> submitted = await openSheet(tester);

      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);

      expect(submitted, ['riolu']);
      expect(find.byType(PostSearchSheet), findsNothing);
    });

    displayTest('the keyboard search action submits what was typed', (
      tester,
    ) async {
      final List<String> submitted = await openSheet(tester);

      await tester.enterText(find.byType(TextField), 'solo');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await env.settle(tester);

      expect(submitted, ['riolu solo']);
    });

    List<String> members(WidgetTester tester) => [
      for (final QueryChip chip in tester.widgetList<QueryChip>(
        find.descendant(
          of: find.byType(QueryGroupFrame),
          matching: find.byType(QueryChip),
        ),
      ))
        chip.term,
    ];

    Future<void> groupRiolu(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(QueryChip, 'riolu'));
      await env.settle(tester);
      await tester.tap(find.text('Any of'));
      await env.settle(tester);
      await tester.enterText(find.byType(TextField), 'lucario ');
      await env.settle(tester);
    }

    displayTest('Any of on a chip opens a group that takes the next term', (
      tester,
    ) async {
      final List<String> submitted = await openSheet(tester);

      await groupRiolu(tester);

      expect(find.text('any of'), findsOneWidget);
      expect(members(tester), ['riolu', 'lucario']);

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await env.settle(tester);

      expect(submitted, ['( ~riolu ~lucario )']);
    });

    displayTest('a typed bracket opens a group that holds what is typed until '
        'it closes', (tester) async {
      final List<String> submitted = await openSheet(tester);

      await tester.enterText(find.byType(TextField), '( ');
      await env.settle(tester);
      expect(find.text('all of'), findsOneWidget);
      expect(members(tester), isEmpty);

      for (final String word in ['solo ', '-duo ', ') ', 'feral']) {
        await tester.enterText(find.byType(TextField), word);
        await env.settle(tester);
      }
      expect(members(tester), ['solo', '-duo']);

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await env.settle(tester);

      expect(submitted, ['riolu ( solo -duo ) feral']);
    });

    displayTest('a group typed with ~ is marked as one of the ~ choices', (
      tester,
    ) async {
      await openSheet(tester);

      await tester.enterText(find.byType(TextField), '~( ');
      await env.settle(tester);
      await tester.enterText(find.byType(TextField), 'solo ');
      await env.settle(tester);

      expect(find.text('~ all of', findRichText: true), findsOneWidget);
    });

    displayTest('a member tapped can leave its group', (tester) async {
      final List<String> submitted = await openSheet(tester);
      await groupRiolu(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(QueryGroupFrame),
          matching: find.widgetWithText(QueryChip, 'lucario'),
        ),
      );
      await env.settle(tester);
      expect(find.text('Any of'), findsNothing);
      await tester.tap(find.text('Leave group'));
      await env.settle(tester);

      expect(find.byType(QueryGroupFrame), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await env.settle(tester);
      expect(submitted, ['riolu lucario']);
    });

    displayTest('a group excluded on its label reads none of', (tester) async {
      final List<String> submitted = await openSheet(tester);
      await groupRiolu(tester);

      await tester.tap(find.text('any of'));
      await env.settle(tester);
      await tester.tap(find.text('Exclude'));
      await env.settle(tester);

      expect(find.text('none of'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await env.settle(tester);
      expect(submitted, ['-( ~riolu ~lucario )']);
    });

    displayTest('Or on a group label makes it one of the ~ choices, in place '
        'of Exclude', (tester) async {
      final List<String> submitted = await openSheet(tester);
      await groupRiolu(tester);
      await tester.tap(find.text('any of'));
      await env.settle(tester);
      await tester.tap(find.text('Exclude'));
      await env.settle(tester);

      await tester.tap(find.text('Or'));
      await env.settle(tester);

      expect(find.text('~ any of', findRichText: true), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await env.settle(tester);
      expect(submitted, ['~( ~riolu ~lucario )']);
    });

    displayTest('Or on a ~ group takes its ~ away', (tester) async {
      final List<String> submitted = await openSheet(tester);
      await tester.enterText(find.byType(TextField), '~( ');
      await env.settle(tester);
      await tester.enterText(find.byType(TextField), 'solo ');
      await env.settle(tester);
      await tester.tap(find.text('~ all of', findRichText: true));
      await env.settle(tester);

      await tester.tap(find.text('Or'));
      await env.settle(tester);

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await env.settle(tester);
      expect(submitted, ['riolu ( solo )']);
    });

    displayTest('the dock row draws a group as one frame', (tester) async {
      await tester.pumpWidget(
        env.app(
          const Scaffold(body: QueryChipRow(query: 'riolu ( ~solo ~duo )')),
        ),
      );
      await env.settle(tester);

      expect(members(tester), ['solo', 'duo']);
      expect(
        tester.widgetList<QueryChip>(find.byType(QueryChip)).map((e) => e.term),
        ['riolu', 'solo', 'duo'],
      );
    });

    displayTest('Recent lists each search once, newest nearest the field', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await search('lucario', DateTime(2026, 10));
        await search('riolu_solo', DateTime(2026, 10, 2));
        await search('lucario', DateTime(2026, 10, 3));
      });
      await openSheet(tester);

      final Finder older = find.text('riolu solo', findRichText: true);
      final Finder newer = find.text('lucario', findRichText: true);
      expect(older, findsOneWidget);
      expect(newer, findsOneWidget);
      expect(
        tester.getTopLeft(newer).dy,
        greaterThan(tester.getTopLeft(older).dy),
      );
    });

    displayTest('Recent shows the five newest and links to the rest', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (int i = 1; i <= 7; i++) {
          await search('tag_$i', DateTime(2026, 10, i));
        }
      });
      await openSheet(tester);

      expect(find.text('All searches in History'), findsOneWidget);
      expect(find.byType(SheetEntry), findsNWidgets(5));
      expect(find.text('tag 7', findRichText: true), findsOneWidget);
      expect(find.text('tag 2', findRichText: true), findsNothing);
    });

    displayTest('the query field spans the sheet', (tester) async {
      await openSheet(tester);

      expect(
        tester.getSize(find.byType(QueryField)).width,
        tester.getSize(find.byType(PostSearchSheet)).width - 24,
      );
    });

    displayTest('a tapped recent search is submitted', (tester) async {
      await tester.runAsync(() => search('lucario', DateTime(2026, 10)));
      final List<String> submitted = await openSheet(tester);

      await tester.tap(find.text('lucario', findRichText: true));
      await env.settle(tester);

      expect(submitted, ['lucario']);
    });

    displayTest('Saved lists follows and submits the one tapped', (
      tester,
    ) async {
      await tester.runAsync(
        () => env.client.follows.create(
          tags: 'pool:30',
          type: FollowType.bookmark,
          title: 'Saved pool',
        ),
      );
      final List<String> submitted = await openSheet(tester);

      await tester.tap(find.text('Saved'));
      await env.settle(tester);
      await tester.tap(find.text('Saved pool'));
      await env.settle(tester);

      expect(submitted, ['pool:30']);
    });

    displayTest('In results adds a tapped tag and excludes a held one', (
      tester,
    ) async {
      final List<String> submitted = await openSheet(
        tester,
        posts: [
          samplePost(
            tags: const {
              'general': ['solo', 'aura'],
            },
          ),
          samplePost(
            id: 2,
            tags: const {
              'general': ['solo'],
            },
          ),
        ],
      );

      await tester.tap(find.text('In results'));
      await env.settle(tester);
      await tester.tap(find.text('solo'));
      await env.settle(tester);
      await tester.longPress(find.text('aura'));
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);

      expect(submitted, ['riolu solo -aura']);
    });

    displayTest('typing asks for tag suggestions once it pauses', (
      tester,
    ) async {
      await openSheet(tester);

      for (final String typed in ['t', 'ta', 'tag', 'tag_', 'tag_3']) {
        await tester.enterText(find.byType(TextField), typed);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await env.settle(tester);

      expect(
        [
          for (final FakeRequest request in env.fake.requests)
            if (request.path == '/tags/autocomplete.json')
              request.query['search[name_matches]'],
        ],
        ['tag_3'],
      );
    });

    displayTest('typing shows matching tags in place of the tabs', (
      tester,
    ) async {
      await openSheet(tester);

      await tester.enterText(find.byType(TextField), 'tag_3');
      await env.settle(tester);

      expect(find.text('tag 37', findRichText: true), findsOneWidget);
      expect(find.text('Recent'), findsNothing);
    });

    displayTest('typed recent searches read their tags with a mark', (
      tester,
    ) async {
      await tester.runAsync(() => search('riolu tag_3', DateTime(2026, 10)));
      await openSheet(tester);

      await tester.enterText(find.byType(TextField), 'tag_3');
      await env.settle(tester);

      expect(
        find.descendant(
          of: find.widgetWithText(SuggestionRow, 'Recent'),
          matching: find.byType(QueryToken),
        ),
        findsNWidgets(2),
      );
    });

    displayTest('a suggestion keeps the exclusion being typed', (tester) async {
      final List<String> submitted = await openSheet(tester);

      await tester.enterText(find.byType(TextField), '-tag_3');
      await env.settle(tester);
      await tester.tap(find.text('\u2212tag 37', findRichText: true));
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);

      expect(submitted, ['riolu -tag_37']);
    });

    displayTest('rating offers its values in words', (tester) async {
      await openSheet(tester);

      await tester.enterText(find.byType(TextField), 'rating:');
      await env.settle(tester);

      expect(find.text('Safe'), findsOneWidget);
      expect(find.text('Questionable'), findsOneWidget);
      expect(find.text('Explicit'), findsOneWidget);
    });

    displayTest('Exclude on a tapped chip shows as on and excludes it', (
      tester,
    ) async {
      final List<String> submitted = await openSheet(tester);
      bool excludeOn() => tester
          .widget<QueryChipAction>(
            find.widgetWithText(QueryChipAction, 'Exclude'),
          )
          .active;

      await tester.tap(find.widgetWithText(QueryChip, 'riolu'));
      await env.settle(tester);
      expect(excludeOn(), isFalse);
      await tester.tap(find.text('Exclude'));
      await env.settle(tester);

      expect(excludeOn(), isTrue);

      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);

      expect(submitted, ['-riolu']);
    });

    displayTest('Remove takes the chip out of the query', (tester) async {
      final List<String> submitted = await openSheet(tester);

      await tester.tap(find.widgetWithText(QueryChip, 'riolu'));
      await env.settle(tester);
      await tester.tap(find.text('Remove'));
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);

      expect(submitted, ['']);
    });

    displayTest('a tag without posts offers close matches to replace it', (
      tester,
    ) async {
      final List<String> submitted = await openSheet(tester);

      await tester.enterText(find.byType(TextField), 'tag_3 ');
      await env.settle(tester);

      expect(
        find.text('tag 3 has no posts. Did you mean one of these?'),
        findsOneWidget,
      );

      await tester.tap(find.text('tag 37', findRichText: true));
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton));
      await env.settle(tester);

      expect(submitted, ['riolu tag_37']);
    });

    displayTest('the add button opens the filter catalog over the lists', (
      tester,
    ) async {
      await tester.runAsync(() => search('lucario', DateTime(2026, 10)));
      await openSheet(tester);
      expect(find.text('lucario', findRichText: true), findsOneWidget);

      await tester.tap(find.text('Filters'));
      await env.settle(tester);

      expect(find.byType(MetaCatalog), findsOneWidget);
      expect(find.text('lucario', findRichText: true), findsNothing);
    });

    displayTest('switching filters grows the panel over time, the field '
        'staying put', (tester) async {
      await openSheet(tester);
      await tester.tap(find.text('Filters'));
      await env.settle(tester);
      final double field = tester.getTopLeft(find.byType(TextField)).dy;
      double top() => tester
          .getTopLeft(
            find.ancestor(
              of: find.byType(MetaPanel),
              matching: find.byType(AnimatedSize),
            ),
          )
          .dy;
      final double catalog = top();

      await tester.tap(find.text('People'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final double midway = top();
      await env.settle(tester);
      final double people = top();

      expect(people, isNot(catalog));
      expect(
        midway,
        inExclusiveRange(
          catalog < people ? catalog : people,
          catalog < people ? people : catalog,
        ),
      );
      expect(tester.getTopLeft(find.byType(TextField)).dy, field);
    });

    displayTest('a metatag chip opens its builder', (tester) async {
      await openSheet(tester);
      await tester.enterText(find.byType(TextField), 'order:score ');
      await env.settle(tester);

      await tester.tap(find.widgetWithText(QueryChip, 'highest score first'));
      await env.settle(tester);

      expect(find.byType(OrderBuilder), findsOneWidget);
      expect(find.byType(QueryChipActions), findsNothing);
    });

    displayTest('the filters open above the field, step aside while it is '
        'typed in, and return to the builder they showed', (tester) async {
      await openSheet(tester);
      await tester.tap(find.text('Filters'));
      await env.settle(tester);
      await tester.tap(find.text('Counts'));
      await env.settle(tester);
      expect(
        tester.getBottomLeft(find.byType(CountsBuilder)).dy,
        lessThan(tester.getTopLeft(find.byType(TextField)).dy),
      );

      await tester.tap(find.byType(TextField));
      await env.settle(tester);
      expect(find.byType(MetaPanel), findsNothing);
      expect(tester.testTextInput.isVisible, isTrue);

      FocusManager.instance.primaryFocus?.unfocus();
      await env.settle(tester);
      expect(find.byType(CountsBuilder), findsOneWidget);
    });

    displayTest('a chip takes the colour of its tag category', (tester) async {
      await openSheet(tester);
      await tester.tap(find.text('In results'));
      await env.settle(tester);

      await tester.enterText(find.byType(TextField), 'tag_37 ');
      await env.settle(tester);

      final Container stripe = tester.widget<Container>(
        find.descendant(
          of: find.widgetWithText(QueryChip, 'tag 37'),
          matching: find.byType(Container),
        ),
      );
      expect(
        (stripe.decoration! as BoxDecoration).color,
        TagCategory.species.colorFor(Brightness.light),
      );
    });

    Future<PostParamsController> openFromPage(
      WidgetTester tester, {
      bool settled = true,
    }) async {
      final PostParamsController params = PostParamsController(
        initial: const PostParams(tags: 'riolu'),
      );
      addTearDown(params.dispose);
      await tester.pumpWidget(
        env.app(
          FilterControllerProvider(
            create: (_) => PostFilter(env.client),
            child: ChangeNotifierProvider.value(
              value: params,
              child: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showPostSearchSheet(context),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      if (settled) await env.settle(tester);
      return params;
    }

    bool fieldFocused(WidgetTester tester) => tester
        .widget<EditableText>(find.byType(EditableText))
        .focusNode
        .hasFocus;

    displayTest('the query field takes focus once the sheet has opened', (
      tester,
    ) async {
      await openFromPage(tester, settled: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(fieldFocused(tester), isFalse);

      await env.settle(tester);

      expect(fieldFocused(tester), isTrue);
    });

    displayTest('a changed search opens a new page above the old one', (
      tester,
    ) async {
      final PostParamsController params = await openFromPage(tester);

      await tester.enterText(find.byType(TextField), 'solo ');
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton).last);
      await env.settle(tester);

      expect(
        tester.widget<PostsPage>(find.byType(PostsPage).last).params?.tags,
        'riolu solo',
      );
      expect(params.value.tags, 'riolu');
    });

    displayTest('committing the same search stays on the page', (tester) async {
      await openFromPage(tester);

      await tester.tap(find.byType(SheetSearchButton).last);
      await env.settle(tester);

      expect(find.byType(PostsPage), findsNothing);
      expect(find.text('open'), findsOneWidget);
    });

    void addPools() => env.fake.state.pools
      ..clear()
      ..addAll([
        poolJson(40, 'river_story', posts: [1, 2, 3]),
        poolJson(41, 'river_sketches', posts: [1, 2, 3]),
      ]);

    displayTest(
      'recent searches read their tags and pools as text with a mark',
      (tester) async {
        addPools();
        await tester.runAsync(
          () => search('riolu rating:s pool:41', DateTime(2026, 10)),
        );
        await openSheet(tester);

        final Finder entry = find.byType(SheetEntry);
        expect(
          find.descendant(of: entry, matching: find.byType(QueryChip)),
          findsNothing,
        );
        Color? mark(String token) {
          final Container box = tester.widget<Container>(
            find.descendant(
              of: find.ancestor(
                of: find.textContaining(token),
                matching: find.byType(QueryToken),
              ),
              matching: find.byType(Container),
            ),
          );
          return (box.decoration! as BoxDecoration).color;
        }

        expect(mark('riolu'), TagCategory.species.colorFor(Brightness.light));
        expect(mark('rating:s'), Colors.grey);
        expect(mark('#41'), TagCategory.general.colorFor(Brightness.light));
        expect(
          env.fake.requests.where((e) => e.path.startsWith('/pools')),
          isEmpty,
        );
      },
    );

    displayTest('a pool chip names its pool', (tester) async {
      addPools();
      await openSheet(tester);

      await tester.enterText(find.byType(TextField), 'pool:41 ');
      await env.settle(tester);

      expect(find.widgetWithText(QueryChip, 'river sketches'), findsOneWidget);
    });

    displayTest('typing pool: suggests pools and writes the picked id', (
      tester,
    ) async {
      addPools();
      final List<String> submitted = await openSheet(tester);

      await tester.enterText(find.byType(TextField), 'pool:sketch');
      await env.settle(tester);
      expect(find.text('pool:river story', findRichText: true), findsNothing);
      await tester.tap(find.text('pool:river sketches', findRichText: true));
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton).last);
      await env.settle(tester);

      expect(submitted, ['riolu pool:41']);
    });

    Future<void> typeAndSettle(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await env.settle(tester);
    }

    Finder row(String label) => find.ancestor(
      of: find.text(label, findRichText: true),
      matching: find.byType(MetaSuggestionRow),
    );

    displayTest('the start of a metatag offers it with what was typed in '
        'amber, and picking it waits for a value', (tester) async {
      await openSheet(tester);

      await typeAndSettle(tester, 'ord');
      final List<TextSpan> spans = [];
      tester
          .widget<RichText>(
            find.descendant(
              of: row('order:'),
              matching: find.text('order:', findRichText: true),
            ),
          )
          .text
          .visitChildren((span) {
            if (span case TextSpan(:final String text) when text.isNotEmpty) {
              spans.add(span);
            }
            return true;
          });
      final Color amber = Theme.of(
        tester.element(row('order:')),
      ).colorScheme.primary;
      expect(
        [
          for (final TextSpan span in spans)
            (span.text, span.style?.color == amber),
        ],
        [('ord', true), ('er:', false)],
      );
      expect(
        find.descendant(
          of: row('order:'),
          matching: find.text('Sort the results'),
        ),
        findsOneWidget,
      );

      await tester.tap(row('order:'));
      await env.settle(tester);

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        endsWith('order:'),
      );
      expect(find.text('Highest score first'), findsOneWidget);
    });

    displayTest('order values read in words and narrow as their value or '
        'words are typed', (tester) async {
      final List<String> submitted = await openSheet(tester);

      await typeAndSettle(tester, 'order:');
      expect(
        [
          for (final String words in [
            'Highest score first',
            'Most favourited first',
            'Newest first',
            'Latest comments first',
            'A random order',
          ])
            find.text(words).evaluate().length,
        ],
        [1, 1, 1, 1, 1],
      );
      expect(find.text('Lowest score first'), findsNothing);

      await typeAndSettle(tester, 'order:r');
      expect(
        tester
            .widgetList<MetaSuggestionRow>(find.byType(MetaSuggestionRow))
            .map((e) => e.words),
        unorderedEquals(['A random order', 'Hottest first']),
      );

      await typeAndSettle(tester, 'order:most');
      expect(
        tester
            .widgetList<MetaSuggestionRow>(find.byType(MetaSuggestionRow))
            .map((e) => e.words),
        unorderedEquals(['Most favourited first', 'Most comments first']),
      );

      await typeAndSettle(tester, 'order:sc');
      expect(find.byType(MetaSuggestionRow), findsNWidgets(2));
      expect(find.text('Lowest score first'), findsOneWidget);

      await tester.tap(find.text('Lowest score first'));
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton).last);
      await env.settle(tester);

      expect(submitted, ['riolu order:score_asc']);
    });

    displayTest('rating: shows its three values', (tester) async {
      await openSheet(tester);

      await typeAndSettle(tester, 'rating:');

      expect(
        tester
            .widgetList<MetaSuggestionRow>(find.byType(MetaSuggestionRow))
            .map((e) => e.words),
        containsAll(['Safe', 'Questionable', 'Explicit']),
      );
      expect(find.byType(MetaSuggestionRow), findsNWidgets(3));
    });

    displayTest('date: offers common values and Pick dates by the field', (
      tester,
    ) async {
      await openSheet(tester);

      await typeAndSettle(tester, 'date:');
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Past week'), findsOneWidget);
      expect(find.text('Past month'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Pick dates')).dy,
        greaterThan(tester.getTopLeft(find.text('Today')).dy),
      );

      await tester.tap(find.text('Pick dates'));
      await env.settle(tester);

      expect(find.byType(DateBuilder), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isNot(contains('date:')),
      );
    });

    displayTest('fav: puts you by the field, then people by name from the '
        'third letter', (tester) async {
      await tester.runAsync(() => env.signIn(credentials: true));
      env.fake.state.users.addAll([
        {'id': 990101, 'name': 'tester', 'avatar_id': null},
        {'id': 990102, 'name': 'testreader', 'avatar_id': null},
        {'id': 990103, 'name': 'testwriter', 'avatar_id': null},
        {'id': 990104, 'name': 'archivist', 'avatar_id': null},
      ]);
      final List<String> submitted = await openSheet(tester);

      await typeAndSettle(tester, 'fav:te');
      expect(row('fav:tester'), findsOneWidget);
      expect(find.text('PEOPLE'), findsNothing);

      await typeAndSettle(tester, 'fav:tes');
      await env.settle(tester);

      expect(
        find.descendant(
          of: row('fav:tester'),
          matching: find.text('Your favourites'),
        ),
        findsOneWidget,
      );
      expect(row('fav:testreader'), findsOneWidget);
      expect(row('fav:testwriter'), findsOneWidget);
      expect(find.byType(MetaSuggestionRow), findsNWidgets(3));
      double top(Finder finder) => tester.getTopLeft(finder).dy;
      expect(top(find.text('YOU')), greaterThan(top(find.text('PEOPLE'))));
      expect(top(row('fav:tester')), greaterThan(top(row('fav:testreader'))));
      expect(top(row('fav:tester')), greaterThan(top(row('fav:testwriter'))));

      await tester.tap(row('fav:testreader'));
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton).last);
      await env.settle(tester);
      expect(submitted, ['riolu fav:testreader']);
    });

    displayTest('pool: lists the pools you visited apart from the recently '
        'updated', (tester) async {
      addPools();
      await tester.runAsync(
        () => env.client.histories.add(
          HistoryRequest(
            visitedAt: DateTime(2026, 10),
            link: '/pools/41',
            category: HistoryCategory.items,
            type: HistoryType.pools,
            title: 'river_sketches',
          ),
        ),
      );
      await openSheet(tester);

      await typeAndSettle(tester, 'pool:river');

      Finder section(String label) => find.ancestor(
        of: find.text(label),
        matching: find.byType(SuggestionSection),
      );
      expect(
        find.descendant(
          of: section('YOURS'),
          matching: find.text('pool:river sketches', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: section('RECENTLY UPDATED'),
          matching: find.byType(MetaSuggestionRow),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: section('RECENTLY UPDATED'),
          matching: find.text('pool:river story', findRichText: true),
        ),
        findsOneWidget,
      );
    });

    displayTest('the pools builder holds the room of its pools while they '
        'load', (tester) async {
      env.fake.state.pools.addAll([
        poolJson(1, 'river_story'),
        poolJson(2, 'snowbound', category: 'collection'),
      ]);
      await openSheet(tester);
      await tester.tap(find.text('Filters'));
      await env.settle(tester);
      await tester.tap(find.text('Pools'));
      await tester.pump();
      await tester.pump();

      final Finder row = find
          .ancestor(
            of: skeletons(find.byType(PoolChoice)).first,
            matching: find.byType(Row),
          )
          .first;
      final double loading = tester.getSize(row).height;
      await env.settle(tester);

      expect(skeletons(find.byType(PoolChoice)), findsNothing);
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.byType(PoolChoice).first,
                    matching: find.byType(Row),
                  )
                  .first,
            )
            .height,
        loading,
      );
    });

    displayTest('the pools builder picks a pool from its list', (tester) async {
      addPools();
      final List<Pool> opened = [];
      await openSheet(tester, onOpenPool: opened.add);
      await tester.tap(find.text('Filters'));
      await env.settle(tester);
      await tester.tap(find.text('Pools'));
      await env.settle(tester);

      await tester.tap(find.text('river story'));
      await env.settle(tester);

      expect(find.widgetWithText(QueryChip, 'river story'), findsOneWidget);
      await tester.tap(find.text('Open the pool as pages'));
      expect(opened.map((e) => e.id), [40]);
    });

    displayTest('the Filters button counts the filters in use', (tester) async {
      await openSheet(tester);
      await tester.enterText(find.byType(TextField), 'order:score rating:s ');
      await env.settle(tester);

      expect(
        find.descendant(
          of: find.byType(SheetFiltersButton),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
    });

    displayTest('signed out, the filters leave out Sets', (tester) async {
      await openSheet(tester);
      await tester.tap(find.text('Filters'));
      await env.settle(tester);

      expect(find.text('Pools'), findsOneWidget);
      expect(find.text('Sets'), findsNothing);
    });

    displayTest('signed in, the sets builder shows rows while loading and '
        'picks one of your sets', (tester) async {
      env.fake.state.sets.add(
        setJson(5, 'wallpapers', creator: 3044, public: false, count: 1),
      );
      await tester.runAsync(() => env.signIn(username: 'user_34'));
      final List<String> submitted = await openSheet(tester);
      await tester.tap(find.text('Filters'));
      await env.settle(tester);
      await tester.tap(find.text('Sets'));
      await tester.pump();
      await tester.pump();
      expect(skeletons(find.byType(CoverRow)), findsNWidgets(3));
      await env.settle(tester);
      expect(skeletons(find.byType(CoverRow)), findsNothing);
      await tester.tap(find.text('wallpapers'));
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton).last);
      await env.settle(tester);

      expect(submitted, ['riolu set:wallpapers']);
    });

    displayTest('a second tap on the picked set takes it out', (tester) async {
      env.fake.state.sets.add(
        setJson(5, 'wallpapers', creator: 3044, public: false, count: 1),
      );
      await tester.runAsync(() => env.signIn(username: 'user_34'));
      final List<String> submitted = await openSheet(tester);
      await tester.tap(find.text('Filters'));
      await env.settle(tester);
      await tester.tap(find.text('Sets'));
      await env.settle(tester);

      final Finder row = find.descendant(
        of: find.byType(OwnSetChoices),
        matching: find.text('wallpapers'),
      );
      await tester.tap(row);
      await env.settle(tester);
      await tester.tap(row);
      await env.settle(tester);
      await tester.tap(find.byType(SheetSearchButton).last);
      await env.settle(tester);

      expect(submitted, ['riolu']);
    });
  });
}
