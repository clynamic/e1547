import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<ScrollPosition> pumpPage(
    WidgetTester tester, {
    Future<void> Function()? onRefresh,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LargeTitleScrollView(
            title: 'Page',
            onRefresh: onRefresh,
            slivers: [
              SliverList.list(
                children: [
                  for (int i = 0; i < 40; i++)
                    SizedBox(height: 100, child: Text('row $i')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return tester.state<ScrollableState>(find.byType(Scrollable)).position;
  }

  testWidgets('a large title snaps to whichever state is nearer', (
    tester,
  ) async {
    final ScrollPosition position = await pumpPage(tester);
    final double range = largeTitleRange(tester.element(find.text('row 0')));

    await tester.drag(find.text('row 0'), Offset(0, -range / 3));
    await tester.pumpAndSettle();
    expect(position.pixels, 0);

    await tester.drag(find.text('row 0'), Offset(0, -range * 2 / 3));
    await tester.pumpAndSettle();
    expect(position.pixels, range);
  });

  test(
    'a release in the title area springs to the state its fling stops nearer',
    () {
      double range() => 200;
      const ScrollPhysics free = ClampingScrollPhysics();
      final ScrollPhysics snap = LargeTitleSnapPhysics(
        range: range,
        parent: free,
      );
      ScrollMetrics at(double pixels) => FixedScrollMetrics(
        minScrollExtent: 0,
        maxScrollExtent: 4000,
        pixels: pixels,
        viewportDimension: 800,
        axisDirection: AxisDirection.down,
        devicePixelRatio: 1,
      );
      double rest(ScrollPhysics physics, double pixels, double velocity) =>
          physics.createBallisticSimulation(at(pixels), velocity)!.x(10);

      expect(rest(free, 40, 800), lessThan(range()));
      expect(rest(free, 40, 800), greaterThan(range() / 2));
      expect(rest(snap, 40, 800), range());
      expect(rest(snap, 160, -800), 0);
      expect(rest(snap, 80, 0), 0);
      expect(rest(snap, 120, 0), range());
      expect(rest(snap, 40, 4000), rest(free, 40, 4000));
    },
  );

  testWidgets('a release in the title area settles within 300 ms', (
    tester,
  ) async {
    final ScrollPosition position = await pumpPage(tester);
    final double range = largeTitleRange(tester.element(find.text('row 0')));
    final TestGesture finger = await tester.startGesture(
      tester.getCenter(find.text('row 3')),
    );
    for (int i = 0; i < 6; i++) {
      await finger.moveBy(Offset(0, -range * 0.1));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 100));
    await finger.up();
    for (int i = 0; i < 19; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(position.pixels, closeTo(range, 1));
  });

  testWidgets('a list that scrolls a little still collapses the title', (
    tester,
  ) async {
    final double height =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final double list = height * (1 - largeTitleShare) + 20;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LargeTitleScrollView(
            title: 'Page',
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(height: list, child: const Text('rows')),
              ),
            ],
          ),
        ),
      ),
    );
    final ScrollPosition position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final double range = largeTitleRange(tester.element(find.text('Page')));

    await tester.drag(find.text('rows'), Offset(0, -range));
    await tester.pumpAndSettle();

    expect(position.pixels, range);
  });

  testWidgets('a list that fits the screen does not scroll', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LargeTitleScrollView(
            title: 'Page',
            slivers: [SliverToBoxAdapter(child: Text('rows'))],
          ),
        ),
      ),
    );

    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position
          .maxScrollExtent,
      0,
    );
  });

  testWidgets('the list starts under the title area at 40% of the screen', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(
      tester.getTopLeft(find.text('row 0')).dy,
      tester.view.physicalSize.height /
          tester.view.devicePixelRatio *
          largeTitleShare,
    );
  });

  for (final bool refreshes in [false, true]) {
    testWidgets(
      'the title moves from the middle of the area into the bar${refreshes ? ' of a page that refreshes' : ''}',
      (tester) async {
        final ScrollPosition position = await pumpPage(
          tester,
          onRefresh: refreshes ? () async {} : null,
        );
        final double width =
            tester.view.physicalSize.width / tester.view.devicePixelRatio;
        final Rect open = tester.getRect(find.text('Page'));

        expect(open.center.dx, closeTo(width / 2, 1));

        position.jumpTo(largeTitleRange(tester.element(find.text('Page'))));
        await tester.pump();
        final Rect closed = tester.getRect(find.text('Page'));

        expect(closed.left, 16);
        expect(closed.center.dy, closeTo(largeTitleBarHeight / 2, 1));
        expect(
          open.height / closed.height,
          closeTo(largeTitleExpandedFontSize / largeTitleBarFontSize, 0.01),
        );

        position.jumpTo(position.pixels + 1000);
        await tester.pump();

        expect(tester.getRect(find.text('Page')), closed);
      },
    );
  }

  testWidgets('a long title wraps in the area and takes one line in the bar', (
    tester,
  ) async {
    const String title =
        'Privacy and security for every account kept on this device';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LargeTitleScrollView(
            title: title,
            slivers: [
              SliverList.list(
                children: [
                  for (int i = 0; i < 40; i++)
                    SizedBox(height: 100, child: Text('row $i')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final ScrollPosition position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final double width =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final Finder open = find.byWidgetPredicate(
      (e) => e is Text && e.data == title && e.textAlign == TextAlign.center,
    );
    final Finder bar = find.byWidgetPredicate(
      (e) => e is Text && e.data == title && e.textAlign != TextAlign.center,
    );
    double opacity(Finder text) => tester
        .widget<Opacity>(
          find.ancestor(of: text, matching: find.byType(Opacity)).first,
        )
        .opacity;

    final Rect wrapped = tester.getRect(open);
    expect(wrapped.height, closeTo(2 * 40, 1));
    expect(wrapped.left, greaterThanOrEqualTo(24));
    expect(wrapped.right, lessThanOrEqualTo(width - 24));
    expect(opacity(open), 1);
    expect(opacity(bar), 0);

    final double range = largeTitleRange(tester.element(open));
    final double expanded = largeTitleExpanded(tester.element(open));
    position.jumpTo(range * 0.75);
    await tester.pump();

    expect(
      tester.getRect(bar).center.dy,
      closeTo(expanded - range * 0.75 - largeTitleBarHeight / 2, 1),
    );

    position.jumpTo(range);
    await tester.pump();

    final Rect line = tester.getRect(bar);
    expect(line.height, lessThan(30));
    expect(line.center.dy, closeTo(largeTitleBarHeight / 2, 1));
    expect(opacity(open), 0);
    expect(opacity(bar), 1);
  });

  testWidgets('a title in the bar ends before the actions', (tester) async {
    tester.view.physicalSize =
        const Size(390, 844) * tester.view.devicePixelRatio;
    addTearDown(tester.view.resetPhysicalSize);
    const String long =
        'Thumbnails not loading on pool pages after the last update of the '
        'script, on every pool with more than eighty pages';
    for (final String title in ['Forum', long]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LargeTitleScrollView(
              title: title,
              actions: [
                TextButton(onPressed: () {}, child: const Text('Oldest first')),
                TextButton(onPressed: () {}, child: const Text('Reply')),
              ],
              slivers: [
                SliverList.list(
                  children: [
                    for (int i = 0; i < 40; i++)
                      SizedBox(height: 100, child: Text('row $i')),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      final Finder bar = find.byWidgetPredicate(
        (e) => e is Text && e.data == title && e.textAlign != TextAlign.center,
      );
      tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position
          .jumpTo(largeTitleRange(tester.element(bar)));
      await tester.pump();

      expect(
        tester.getRect(bar).right,
        lessThanOrEqualTo(
          tester.getTopLeft(find.widgetWithText(TextButton, 'Oldest first')).dx,
        ),
        reason: title,
      );
    }
  });

  testWidgets('the title reads regular in the area and medium in the bar', (
    tester,
  ) async {
    final ScrollPosition position = await pumpPage(tester);
    FontWeight? weight() =>
        tester.widget<Text>(find.text('Page')).style?.fontWeight;

    expect(weight(), FontWeight.w400);

    position.jumpTo(largeTitleRange(tester.element(find.text('Page'))));
    await tester.pump();

    expect(weight(), FontWeight.w500);
  });

  testWidgets('Back and the actions keep 4 from the edges', (tester) async {
    final GlobalKey<NavigatorState> navigator = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const SizedBox()),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          body: LargeTitleScrollView(
            title: 'Page',
            actions: [
              IconButton(onPressed: () {}, icon: const Icon(Icons.share)),
            ],
            slivers: const [],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final double width =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;

    expect(tester.getTopLeft(find.byType(BackButton)).dx, 4);
    expect(tester.getTopRight(find.byType(IconButton).last).dx, width - 4);
  });

  testWidgets('a mark sits above the title, then beside it in the bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LargeTitleScrollView(
            title: 'Page',
            mark: const ColoredBox(key: Key('mark'), color: Colors.red),
            slivers: [
              SliverList.list(
                children: [
                  for (int i = 0; i < 40; i++) const SizedBox(height: 100),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final double width =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    Rect mark() => tester.getRect(find.byKey(const Key('mark')));

    expect(mark().center.dx, closeTo(width / 2, 1));
    expect(mark().width, largeTitleMarkSize);
    expect(
      mark().bottom + largeTitleMarkGap,
      closeTo(tester.getRect(find.text('Page')).top, 1),
    );

    tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position
        .jumpTo(largeTitleRange(tester.element(find.text('Page'))));
    await tester.pump();

    expect(mark().left, 16);
    expect(mark().width, closeTo(largeTitleBarMarkSize, 0.01));
    expect(
      tester.getRect(find.text('Page')).left,
      16 + largeTitleBarMarkSize + largeTitleBarMarkGap,
    );
    expect(mark().center.dy, closeTo(largeTitleBarHeight / 2, 1));
  });

  testWidgets('a background fills the title area and fades as it collapses', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LargeTitleScrollView(
            title: 'Page',
            background: const ColoredBox(key: Key('bg'), color: Colors.red),
            slivers: [
              SliverList.list(
                children: [
                  for (int i = 0; i < 40; i++) const SizedBox(height: 100),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final Size screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    double shown() => tester
        .widget<Opacity>(
          find.ancestor(
            of: find.byKey(const Key('bg')),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;

    expect(
      tester.getRect(find.byKey(const Key('bg'))),
      Rect.fromLTWH(0, 0, screen.width, screen.height * largeTitleShare),
    );
    expect(shown(), 1);

    tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position
        .jumpTo(largeTitleRange(tester.element(find.text('Page'))));
    await tester.pump();

    expect(shown(), 0);
  });

  testWidgets('only a page with one beneath it offers Back', (tester) async {
    final GlobalKey<NavigatorState> navigator = GlobalKey();
    Widget page(String title) => Scaffold(
      body: LargeTitleScrollView(title: title, slivers: const []),
    );
    final ValueNotifier<int> rebuild = ValueNotifier(0);
    addTearDown(rebuild.dispose);
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: ValueListenableBuilder<int>(
          valueListenable: rebuild,
          builder: (context, value, child) => page('Root'),
        ),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (context) => page('Pushed')),
    );
    await tester.pumpAndSettle();
    rebuild.value++;
    await tester.pump();
    Finder back(String title) => find.descendant(
      of: find.ancestor(
        of: find.text(title, skipOffstage: false),
        matching: find.byType(LargeTitleScrollView, skipOffstage: false),
      ),
      matching: find.byType(BackButton, skipOffstage: false),
    );

    expect(back('Root'), findsNothing);
    expect(back('Pushed'), findsOneWidget);
  });

  testWidgets('a pull opens under the title area and refreshes past the line', (
    tester,
  ) async {
    int refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LargeTitleScrollView(
            title: 'Page',
            onRefresh: () async => refreshes++,
            slivers: [
              SliverList.list(
                children: [
                  for (int i = 0; i < 40; i++)
                    SizedBox(height: 100, child: Text('row $i')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final double area =
        tester.view.physicalSize.height /
        tester.view.devicePixelRatio *
        largeTitleShare;
    final Rect title = tester.getRect(find.text('Page'));

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('row 0')),
    );
    for (int i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(0, 60));
      await tester.pump();
    }

    expect(tester.getRect(find.text('Page')), title);
    expect(
      tester.getTopLeft(find.byType(HexagonalLoadingIndicator).first).dy,
      greaterThanOrEqualTo(area),
    );

    await gesture.up();
    await tester.pumpAndSettle();

    expect(refreshes, 1);
  });

  testWidgets('a fling back to the top shows no pull and refreshes nothing', (
    tester,
  ) async {
    int refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LargeTitleScrollView(
            title: 'Page',
            onRefresh: () async => refreshes++,
            slivers: [
              SliverList.list(
                children: [
                  for (int i = 0; i < 40; i++)
                    SizedBox(height: 100, child: Text('row $i')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final ScrollPosition position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    position.jumpTo(1200);
    await tester.pump();

    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 600),
      8000,
    );
    bool shown = false;
    bool overscrolled = false;
    for (int i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      overscrolled |= position.pixels < 0;
      shown |= find.byType(HexagonalLoadingIndicator).evaluate().isNotEmpty;
    }
    await tester.pumpAndSettle();

    expect(overscrolled, isTrue);
    expect(shown, isFalse);
    expect(refreshes, 0);
  });

  testWidgets('the shade and the title fade in once the page has arrived', (
    tester,
  ) async {
    final GlobalKey<NavigatorState> navigator = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const SizedBox()),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => const Scaffold(
          body: LargeTitleScrollView(
            title: 'Page',
            background: ColoredBox(color: Colors.red),
            slivers: [],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    double title() => tester
        .widget<FadeTransition>(
          find
              .descendant(
                of: find.ancestor(
                  of: find.text('Page'),
                  matching: find.byType(ArrivalFade),
                ),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    double shade() => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byWidgetPredicate(
                  (e) =>
                      e is DecoratedBox &&
                      e.decoration is BoxDecoration &&
                      (e.decoration as BoxDecoration).gradient != null,
                ),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    expect(title(), 0);
    expect(shade(), 0);

    await tester.pumpAndSettle();

    expect(title(), 1);
    expect(shade(), 1);
  });

  testWidgets('the subtitle is gone a fifth of the way into the collapse', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LargeTitleScrollView(
            title: 'Page',
            subtitle: const Text('line'),
            slivers: [
              SliverList.list(
                children: [
                  for (int i = 0; i < 40; i++) const SizedBox(height: 100),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final ScrollPosition position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final double range = largeTitleRange(tester.element(find.text('Page')));
    double shown() => tester
        .widget<Opacity>(
          find.ancestor(of: find.text('line'), matching: find.byType(Opacity)),
        )
        .opacity;

    position.jumpTo(range * 0.1);
    await tester.pump();
    expect(shown(), greaterThan(0));

    position.jumpTo(range * 0.2);
    await tester.pump();
    expect(shown(), 0);
  });
}
