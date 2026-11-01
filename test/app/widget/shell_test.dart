import 'package:e1547/app/app.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final Map<ShellTab, EdgeInsets> paddings = {};
  final List<EdgeInsets> detailPaddings = [];

  Widget root(BuildContext context, ShellTab tab) {
    final Widget page = Builder(
      builder: (context) {
        paddings[tab] = MediaQuery.paddingOf(context);
        return Scaffold(
          body: ListView(
            primary: true,
            children: [
              Text('${tab.label} root'),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) {
                      detailPaddings.add(MediaQuery.paddingOf(context));
                      return Scaffold(body: Text('${tab.label} detail'));
                    },
                  ),
                ),
                child: Text('open ${tab.label}'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  PageRouteBuilder<void>(
                    pageBuilder: (context, animation, secondary) =>
                        Scaffold(body: Text('${tab.label} plain')),
                  ),
                ),
                child: Text('plain ${tab.label}'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  PageRouteBuilder<void>(
                    pageBuilder: (context, animation, secondary) => NavBarDock(
                      builder: (context) => const Text('pushed dock'),
                      child: Scaffold(body: Text('${tab.label} docked')),
                    ),
                  ),
                ),
                child: Text('docked ${tab.label}'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => NavBarCovered(
                      child: Scaffold(
                        body: TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => const NavBarCovered(
                                child: Scaffold(body: Text('deeper')),
                              ),
                            ),
                          ),
                          child: const Text('covering'),
                        ),
                      ),
                    ),
                  ),
                ),
                child: Text('cover ${tab.label}'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => NavBarDock(
                      full: true,
                      builder: (context) => const Text('selection bar'),
                      child: Scaffold(
                        body: ListView(
                          primary: true,
                          children: [
                            for (int i = 0; i < 40; i++)
                              const SizedBox(height: 100),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                child: Text('full ${tab.label}'),
              ),
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  useRootNavigator: false,
                  builder: (context) =>
                      const AlertDialog(content: Text('dialog')),
                ),
                child: Text('dialog ${tab.label}'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  PageRouteBuilder<void>(
                    opaque: false,
                    pageBuilder: (context, animation, secondary) =>
                        const Text('overlay'),
                  ),
                ),
                child: Text('overlay ${tab.label}'),
              ),
              for (int i = 0; i < 40; i++) const SizedBox(height: 100),
            ],
          ),
        );
      },
    );
    if (tab == ShellTab.library) {
      return AdaptiveScaffold(
        endDrawer: const Drawer(child: Text('drawer')),
        floatingActionButton: FloatingActionButton(
          onPressed: () {},
          child: const Text('fab'),
        ),
        body: page,
      );
    }
    if (tab != ShellTab.search) return page;
    return NavBarDock(
      builder: (context) => const Text('search dock'),
      child: page,
    );
  }

  Future<ShellController> pumpShell(WidgetTester tester) async {
    late ShellController shell;
    await tester.pumpWidget(
      MaterialApp(
        home: ShellProvider(
          child: Builder(
            builder: (context) {
              shell = context.read<ShellController>();
              return AppShell(root: root);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return shell;
  }

  Finder tab(ShellTab tab) => find.descendant(
    of: find.byType(NavBar),
    matching: find.byTooltip(tab.label),
  );

  Finder card() => find
      .descendant(of: find.byType(NavBar), matching: find.byType(Material))
      .first;

  double barTop(WidgetTester tester) =>
      tester.getTopLeft(find.byType(NavBar)).dy;

  double screenHeight(WidgetTester tester) =>
      tester.view.physicalSize.height / tester.view.devicePixelRatio;

  testWidgets('only the open tab is tinted and underlined', (tester) async {
    await pumpShell(tester);
    final Color primary = Theme.of(
      tester.element(find.byType(NavBar)),
    ).colorScheme.primary;

    for (final NavBarTab tab in tester.widgetList<NavBarTab>(
      find.byType(NavBarTab),
    )) {
      final Finder self = find.byWidget(tab);
      final Icon icon = tester.widget<Icon>(
        find.descendant(of: self, matching: find.byType(Icon)),
      );
      final Finder line = find.descendant(
        of: self,
        matching: find.byType(Container),
      );
      expect(icon.color == primary, tab.chosen, reason: tab.tab.label);
      expect(line.evaluate().isNotEmpty, tab.chosen, reason: tab.tab.label);
    }
  });

  testWidgets('a full dock takes the whole card and stays while scrolling', (
    tester,
  ) async {
    await pumpShell(tester);
    await tester.tap(find.text('full Browse'));
    await tester.pumpAndSettle();

    expect(find.text('selection bar'), findsOneWidget);
    expect(find.byType(NavBarTab), findsNothing);
    expect(
      tester.getSize(find.byType(NavBar)).height,
      navBarFullHeight + navBarBottomMargin,
    );

    final double top = tester.getTopLeft(find.text('selection bar')).dy;
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('selection bar')).dy, top);
  });

  testWidgets('each tab keeps its own stack', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.text('open Browse'));
    await tester.pumpAndSettle();
    await tester.tap(tab(ShellTab.search));
    await tester.pumpAndSettle();

    expect(find.text('Search root'), findsOneWidget);

    await tester.tap(tab(ShellTab.browse));
    await tester.pumpAndSettle();

    expect(find.text('Browse detail'), findsOneWidget);
  });

  testWidgets('a tab switch fades the old tab out before it leaves', (
    tester,
  ) async {
    await pumpShell(tester);

    await tester.tap(tab(ShellTab.search));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final Iterable<double> fades = tester
        .widgetList<FadeTransition>(
          find.ancestor(
            of: find.text('Browse root'),
            matching: find.byType(FadeTransition),
          ),
        )
        .map((fade) => fade.opacity.value);
    expect(fades, contains(inExclusiveRange(0, 1)));

    await tester.pumpAndSettle();

    expect(find.text('Browse root'), findsNothing);
    expect(find.text('Search root'), findsOneWidget);
  });

  testWidgets('tapping the active tab returns it to its root', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.text('open Browse'));
    await tester.pumpAndSettle();
    await tester.tap(tab(ShellTab.browse));
    await tester.pumpAndSettle();

    expect(find.text('Browse root'), findsOneWidget);
    expect(find.text('Browse detail'), findsNothing);
  });

  testWidgets('tapping the active tab at its root scrolls it to the top', (
    tester,
  ) async {
    await pumpShell(tester);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 200));
    await tester.pumpAndSettle();
    final ScrollPosition position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    expect(position.pixels, greaterThan(0));

    await tester.tap(tab(ShellTab.browse));
    await tester.pumpAndSettle();

    expect(position.pixels, 0);
  });

  Future<void> backGesture(WidgetTester tester) async {
    const StandardMethodCodec codec = StandardMethodCodec();
    Future<void> send(String method, [Object? arguments]) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'flutter/backgesture',
          codec.encodeMethodCall(MethodCall(method, arguments)),
          (_) {},
        );
    await send('startBackGesture', {
      'touchOffset': [5.0, 300.0],
      'progress': 0.0,
      'swipeEdge': 0,
    });
    await tester.pump();
    await send('updateBackGestureProgress', {
      'touchOffset': [150.0, 300.0],
      'progress': 0.5,
      'swipeEdge': 0,
    });
    await tester.pump();
    await send('commitBackGesture');
    await tester.pumpAndSettle();
  }

  testWidgets('a back gesture pops the open tab and leaves the others', (
    tester,
  ) async {
    final ShellController shell = await pumpShell(tester);
    await tester.tap(tab(ShellTab.library));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open Library'));
    await tester.pumpAndSettle();
    await tester.tap(tab(ShellTab.search));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open Search'));
    await tester.pumpAndSettle();

    await backGesture(tester);

    expect(shell.tab, ShellTab.search);
    expect(find.text('Search root'), findsOneWidget);
    await tester.tap(tab(ShellTab.library));
    await tester.pumpAndSettle();
    expect(find.text('Library detail'), findsOneWidget);
  });

  testWidgets('back pops the active tab, then goes to Browse', (tester) async {
    final ShellController shell = await pumpShell(tester);

    await tester.tap(tab(ShellTab.search));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open Search'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(shell.tab, ShellTab.search);
    expect(find.text('Search root'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(shell.tab, ShellTab.browse);
    expect(find.text('Browse root'), findsOneWidget);
  });

  testWidgets('the bar leaves on a scroll down and returns on a scroll up', (
    tester,
  ) async {
    await pumpShell(tester);
    final double shown = barTop(tester);

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester)));

    await tester.drag(find.byType(ListView), const Offset(0, 200));
    await tester.pumpAndSettle();

    expect(barTop(tester), shown);
  });

  testWidgets('a floating button drops with the bar and returns with it', (
    tester,
  ) async {
    await pumpShell(tester);
    await tester.tap(tab(ShellTab.library));
    await tester.pumpAndSettle();
    final double shown = tester.getTopLeft(find.text('fab')).dy;
    final Finder list = find.byType(ListView).hitTestable().first;

    await tester.drag(list, const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('fab')).dy,
      shown + navBarHeight + navBarBottomMargin,
    );

    await tester.drag(list, const Offset(0, 300));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('fab')).dy, shown);
  });

  testWidgets('a hidden bar stays hidden when a page without a dock comes and '
      'goes', (tester) async {
    await pumpShell(tester);
    await tester.tap(tab(ShellTab.search));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(ListView).hitTestable().first,
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester)));

    Navigator.of(
      tester.element(find.byType(ListView).hitTestable().first),
    ).push(
      MaterialPageRoute<void>(
        builder: (context) => const Scaffold(body: Text('undocked')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester)));
  });

  ScrollPosition listPosition(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(ListView).hitTestable().first,
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;

  Future<void> hide(WidgetTester tester) async {
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester)));
  }

  Future<TestGesture> climb(WidgetTester tester, List<double> moves) async {
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(ListView).hitTestable().first),
    );
    await gesture.moveBy(const Offset(0, kTouchSlop + 1));
    await tester.pump();
    for (final double move in moves) {
      await gesture.moveBy(Offset(0, move));
      await tester.pump();
    }
    return gesture;
  }

  testWidgets('a hidden bar returns when a scroll up shorter than the reveal '
      'reaches the top', (tester) async {
    await pumpShell(tester);
    final double shown = barTop(tester);
    final TestGesture down = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await down.moveBy(const Offset(0, -(kTouchSlop + 1)));
    await down.moveBy(const Offset(0, -20));
    await tester.pump(const Duration(milliseconds: 500));
    await down.up();
    await tester.pumpAndSettle();
    expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester)));
    expect(listPosition(tester).pixels, lessThan(navBarRevealDistance));

    await tester.drag(find.byType(ListView), const Offset(0, 40));
    await tester.pumpAndSettle();

    expect(barTop(tester), shown);
  });

  testWidgets('a hidden bar returns on a drag over a page too short to '
      'scroll', (tester) async {
    await pumpShell(tester);
    final double shown = barTop(tester);
    await hide(tester);
    Navigator.of(tester.element(find.byType(ListView))).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          body: ListView(primary: true, children: const [Text('short')]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester)));

    await tester.drag(find.text('short'), const Offset(0, -100));
    await tester.pumpAndSettle();

    expect(barTop(tester), shown);
  });

  testWidgets('a hidden bar stays hidden while a page opened at its top '
      'scrolls down', (tester) async {
    await pumpShell(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(ListView))).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          body: ListView(
            primary: true,
            children: [
              for (int i = 0; i < 40; i++)
                SizedBox(height: 100, child: Text('row $i')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('row 2')),
    );
    for (int i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
      expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester)));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester)));
  });

  testWidgets('a scroll up shorter than the reveal leaves the bar hidden', (
    tester,
  ) async {
    await pumpShell(tester);
    await hide(tester);

    final double start = listPosition(tester).pixels;
    final TestGesture gesture = await climb(tester, [
      navBarRevealDistance - kTouchSlop - 1 - 2,
    ]);
    expect(start - listPosition(tester).pixels, lessThan(navBarRevealDistance));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester)));
  });

  testWidgets(
    'a scroll up of 24 dp brings the bar back at once, the finger still down',
    (tester) async {
      await pumpShell(tester);
      final double shown = barTop(tester);
      await hide(tester);

      final TestGesture gesture = await climb(tester, [24 - kTouchSlop - 1]);
      await tester.pump(navBarSettleDuration);

      expect(barTop(tester), shown);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(barTop(tester), shown);
    },
  );

  testWidgets(
    'a small dip while scrolling up keeps counting toward the reveal',
    (tester) async {
      await pumpShell(tester);
      final double shown = barTop(tester);
      await hide(tester);

      final TestGesture gesture = await climb(tester, [
        navBarRevealDistance - kTouchSlop - 1 - 3,
        -navBarRevealSlack / 2,
        6,
      ]);
      await tester.pump(navBarSettleDuration);

      expect(barTop(tester), shown);
      await gesture.moveBy(const Offset(0, -navBarRevealSlack / 2));
      await tester.pump();
      expect(barTop(tester), shown);
      await gesture.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets('letting go after a short scroll down hides the bar', (
    tester,
  ) async {
    await pumpShell(tester);
    final double shown = barTop(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.drag(find.byType(ListView), const Offset(0, 200));
    await tester.pumpAndSettle();
    expect(barTop(tester), shown);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await gesture.moveBy(const Offset(0, -(kTouchSlop + 1)));
    await gesture.moveBy(const Offset(0, -20));
    await tester.pump();
    expect(barTop(tester), inExclusiveRange(shown, screenHeight(tester)));

    await tester.pump(const Duration(milliseconds: 500));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester)));
  });

  testWidgets('the bar moves pixel for pixel with the scroll, docked or not', (
    tester,
  ) async {
    for (final ShellTab open in [ShellTab.browse, ShellTab.search]) {
      await tester.pumpWidget(const SizedBox());
      await pumpShell(tester);
      await tester.tap(tab(open));
      await tester.pumpAndSettle();
      final Finder list = find.byType(ListView).hitTestable().first;
      ScrollPosition position() => tester
          .state<ScrollableState>(
            find.descendant(of: list, matching: find.byType(Scrollable)).first,
          )
          .position;

      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(list),
      );
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump();
      final double top = barTop(tester);
      final double scrolled = position().pixels;
      await gesture.moveBy(const Offset(0, -30));
      await tester.pump();

      expect(position().pixels - scrolled, 30, reason: open.label);
      expect(barTop(tester) - top, 30, reason: open.label);

      await gesture.up();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a page with a dock shows it in the bar above the tabs', (
    tester,
  ) async {
    await pumpShell(tester);
    expect(find.text('search dock'), findsNothing);

    await tester.tap(tab(ShellTab.search));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(NavBar),
        matching: find.text('search dock'),
      ),
      findsOneWidget,
    );
    expect(
      tester.getBottomLeft(find.text('search dock')).dy,
      lessThan(tester.getTopLeft(tab(ShellTab.search)).dy),
    );
  });

  testWidgets('a dock that changes keeps showing its latest content', (
    tester,
  ) async {
    final ShellController shell = await pumpShell(tester);
    final ValueNotifier<int> count = ValueNotifier(0);
    addTearDown(count.dispose);
    shell.navigator!.push(
      MaterialPageRoute(
        builder: (context) => ValueListenableBuilder<int>(
          valueListenable: count,
          builder: (context, value, child) => NavBarDock(
            builder: (context) => Text('dock $value'),
            child: const Scaffold(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('dock 0'), findsOneWidget);

    count.value = 1;
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byType(NavBar), matching: find.text('dock 1')),
      findsOneWidget,
    );
  });

  testWidgets('a pushed page without a dock leaves only the tabs', (
    tester,
  ) async {
    final ShellController shell = await pumpShell(tester);
    await tester.tap(tab(ShellTab.search));
    await tester.pumpAndSettle();

    for (final String page in ['open Search', 'plain Search']) {
      await tester.tap(find.text(page));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(NavBar),
          matching: find.text('search dock'),
        ),
        findsNothing,
        reason: page,
      );
      expect(find.byType(NavBarTab), findsNWidgets(ShellTab.values.length));

      shell.navigator!.pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the page on top shows its own dock until it leaves', (
    tester,
  ) async {
    final ShellController shell = await pumpShell(tester);
    await tester.tap(tab(ShellTab.search));
    await tester.pumpAndSettle();
    Finder docked(String text) =>
        find.descendant(of: find.byType(NavBar), matching: find.text(text));

    await tester.tap(find.text('docked Search'));
    await tester.pumpAndSettle();

    expect(docked('pushed dock'), findsOneWidget);
    expect(docked('search dock'), findsNothing);

    shell.navigator!.pop();
    await tester.pumpAndSettle();

    expect(docked('search dock'), findsOneWidget);
    expect(docked('pushed dock'), findsNothing);
  });

  testWidgets('a docked page gets room for the dock below its content', (
    tester,
  ) async {
    await pumpShell(tester);
    await tester.tap(tab(ShellTab.search));
    await tester.pumpAndSettle();
    final double docked = paddings[ShellTab.search]!.bottom;
    final double dockedCard = tester.getSize(card()).height;

    await tester.tap(tab(ShellTab.browse));
    await tester.pumpAndSettle();

    expect(
      docked - paddings[ShellTab.browse]!.bottom,
      dockedCard - tester.getSize(card()).height,
    );
  });

  testWidgets('a page pushed over a docked page gets no room for the dock', (
    tester,
  ) async {
    await pumpShell(tester);
    final double bare = paddings[ShellTab.browse]!.bottom;
    await tester.tap(tab(ShellTab.search));
    await tester.pumpAndSettle();
    detailPaddings.clear();

    await tester.tap(find.text('open Search'));
    await tester.pumpAndSettle();

    expect(detailPaddings, isNotEmpty);
    expect(detailPaddings.map((e) => e.bottom).toSet(), {bare});
  });

  testWidgets('a dialog inside a tab hides the bar until it closes', (
    tester,
  ) async {
    await pumpShell(tester);

    await tester.tap(find.text('dialog Browse'));
    await tester.pumpAndSettle();

    expect(find.byType(NavBar), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(NavBar), findsOneWidget);
  });

  testWidgets('moving between two covering pages keeps the bar hidden', (
    tester,
  ) async {
    await pumpShell(tester);
    await tester.tap(find.text('cover Browse'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('covering'));
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.byType(NavBar), findsNothing);
    }
  });

  testWidgets('a covering page in one tab leaves the bar on another', (
    tester,
  ) async {
    final ShellController shell = await pumpShell(tester);
    await tester.tap(find.text('cover Browse'));
    await tester.pumpAndSettle();

    shell.select(ShellTab.search);
    await tester.pumpAndSettle();

    expect(find.byType(NavBar), findsOneWidget);
  });

  testWidgets('a see-through route inside a tab hides the bar', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.text('overlay Browse'));
    await tester.pumpAndSettle();

    expect(find.byType(NavBar), findsNothing);
  });

  testWidgets('an open drawer hides the bar until it closes', (tester) async {
    final ShellController shell = await pumpShell(tester);
    shell.select(ShellTab.library);
    await tester.pumpAndSettle();

    tester
        .firstState<ScaffoldState>(
          find.descendant(
            of: find.byType(AdaptiveScaffold),
            matching: find.byWidgetPredicate((widget) => widget is Scaffold),
          ),
        )
        .openEndDrawer();
    await tester.pumpAndSettle();
    expect(find.byType(NavBar), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(NavBar), findsOneWidget);
  });

  testWidgets('a hidden bar takes its shadow below the screen', (tester) async {
    await pumpShell(tester);

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(barTop(tester), greaterThanOrEqualTo(screenHeight(tester) + 24));
  });

  testWidgets('a covering page hides the bar until it closes', (tester) async {
    await pumpShell(tester);
    expect(find.byType(NavBar), findsOneWidget);

    await tester.tap(find.text('cover Browse'));
    await tester.pumpAndSettle();

    expect(find.byType(NavBar), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(NavBar), findsOneWidget);
  });

  testWidgets('Escape closes the page open in a tab', (tester) async {
    final GlobalKey<NavigatorState> navigator = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        builder: (context, child) =>
            WindowShortcuts(navigatorKey: navigator, child: child!),
        home: ShellProvider(child: AppShell(root: root)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open Browse'));
    await tester.pumpAndSettle();
    expect(find.text('Browse detail'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('Browse detail'), findsNothing);
    expect(find.text('Browse root'), findsOneWidget);
  });

  testWidgets('a reset selects a tab and returns it to its root', (
    tester,
  ) async {
    final ShellController shell = await pumpShell(tester);

    await tester.tap(find.text('open Browse'));
    await tester.pumpAndSettle();
    await tester.tap(tab(ShellTab.you));
    await tester.pumpAndSettle();
    showModalBottomSheet<void>(
      context: tester.element(find.text('You root')),
      useRootNavigator: true,
      builder: (context) => const Text('sheet'),
    );
    await tester.pumpAndSettle();

    final NavigatorState? navigator = await shell.reset(ShellTab.browse);
    await tester.pumpAndSettle();

    expect(shell.tab, ShellTab.browse);
    expect(navigator!.canPop(), isFalse);
    expect(find.text('Browse root'), findsOneWidget);
    expect(find.text('sheet'), findsNothing);
  });

  testWidgets('a reset opens a tab never visited before', (tester) async {
    final ShellController shell = await pumpShell(tester);

    final Future<NavigatorState?> reset = shell.reset(ShellTab.library);
    await tester.pumpAndSettle();
    final NavigatorState? navigator = await reset;

    expect(navigator, isNotNull);
    expect(find.text('Library root'), findsOneWidget);
  });

  testWidgets('an open keyboard covers the room kept for the bar', (
    tester,
  ) async {
    await pumpShell(tester);
    expect(paddings[ShellTab.browse]!.bottom, greaterThan(0));

    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    expect(paddings[ShellTab.browse]!.bottom, 0);
  });
}
