import 'dart:async';

import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class CountedHeader extends StatefulWidget {
  const CountedHeader({super.key});

  static int created = 0;

  @override
  State<CountedHeader> createState() => _CountedHeaderState();
}

class _CountedHeaderState extends State<CountedHeader> {
  @override
  void initState() {
    super.initState();
    CountedHeader.created++;
  }

  @override
  Widget build(BuildContext context) => const Text('header');
}

void main() {
  Future<void> pumpList(
    WidgetTester tester,
    Future<void> Function() onRefresh, {
    RefreshNoteController? note,
    NavBarReselectController? reselect,
    Widget header = const Text('header'),
  }) => tester.pumpWidget(
    MaterialApp(
      home: ListenableProvider<RefreshNoteController?>.value(
        value: note,
        child: Scaffold(
          body: NavBarReselect(
            controller: reselect ?? NavBarReselectController(),
            child: RefreshShortcuts(
              onRefresh: onRefresh,
              child: CustomScrollView(
                physics: refreshPhysics,
                slivers: [
                  SliverHexagonRefresh(
                    onRefresh: onRefresh,
                    headerExtent: 72,
                    header: header,
                  ),
                  SliverList.list(
                    children: [
                      const SizedBox(key: ValueKey('first'), height: 100),
                      for (int i = 0; i < 19; i++) const SizedBox(height: 100),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  HexagonalLoadingPainter? painter(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((e) => e.painter)
      .whereType<HexagonalLoadingPainter>()
      .firstOrNull;

  testWidgets('a long pull refreshes and holds the hexagon while loading', (
    tester,
  ) async {
    final Completer<void> loading = Completer();
    int refreshes = 0;
    await pumpList(tester, () {
      refreshes++;
      return loading.future;
    });

    await tester.drag(find.text('header'), const Offset(0, 500));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(refreshes, 1);
    expect(painter(tester)?.state, HexagonState.loading);
    expect(
      tester.getTopLeft(find.byType(HexagonalLoadingIndicator)).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('header')).dy),
    );

    loading.complete();
    await tester.pumpAndSettle();

    expect(find.byType(HexagonalLoadingIndicator), findsNothing);
  });

  testWidgets('a note left by the refresh shows where the pull opened', (
    tester,
  ) async {
    final RefreshNoteController note = RefreshNoteController();
    addTearDown(note.dispose);
    await pumpList(tester, () async {
      note.value = (context, refresh) => const Text('nothing new');
    }, note: note);

    await tester.drag(find.text('header'), const Offset(0, 500));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('nothing new'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('nothing new')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('header')).dy),
    );

    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('nothing new'), findsOneWidget);

    await tester.pump(refreshNoteDuration);
    await tester.pumpAndSettle();

    expect(find.text('nothing new'), findsNothing);
    expect(find.byType(HexagonalLoadingIndicator), findsNothing);
  });

  testWidgets('a touch closes the note left by the refresh', (tester) async {
    final RefreshNoteController note = RefreshNoteController();
    addTearDown(note.dispose);
    await pumpList(tester, () async {
      note.value = (context, refresh) => const Text('nothing new');
    }, note: note);
    await tester.drag(find.text('header'), const Offset(0, 500));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('nothing new'), findsOneWidget);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('header')),
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('nothing new'), findsNothing);
  });

  testWidgets('a drag that starts below the top crosses it unrefreshed', (
    tester,
  ) async {
    int refreshes = 0;
    await pumpList(tester, () async => refreshes++);
    await tester.drag(find.text('header'), const Offset(0, -300));
    await tester.pumpAndSettle();

    final TestGesture finger = await tester.startGesture(
      tester.getCenter(find.byType(CustomScrollView)),
    );
    for (int step = 0; step < 12; step++) {
      await finger.moveBy(const Offset(0, 60));
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(find.byType(HexagonalLoadingIndicator), findsNothing);
    await finger.up();
    await tester.pumpAndSettle();

    expect(refreshes, 0);
  });

  testWidgets('a pull past the line refreshes once it is let go', (
    tester,
  ) async {
    int refreshes = 0;
    await pumpList(tester, () async => refreshes++);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('header')),
    );
    for (int i = 0; i < 4; i++) {
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 100));

    expect(painter(tester)?.state, HexagonState.armed);
    expect(refreshes, 0);

    await gesture.up();
    await tester.pump();
    await tester.pump();

    expect(refreshes, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('a pull taken back under the line refreshes nothing', (
    tester,
  ) async {
    int refreshes = 0;
    await pumpList(tester, () async => refreshes++);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('header')),
    );
    for (int i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 50));
      await tester.pump();
    }
    for (int i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -50));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(refreshes, 0);
  });

  testWidgets('a short pull raises the hexagon up from the edge of the list', (
    tester,
  ) async {
    await pumpList(tester, () async {});

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('header')),
    );
    await gesture.moveBy(const Offset(0, 20));
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump();

    final double edge = tester
        .getTopLeft(find.byKey(const ValueKey('first')))
        .dy;
    expect(edge, inExclusiveRange(72, 72 + hexagonRefreshSize));
    final Rect hexagon = tester.getRect(find.byType(HexagonalLoadingIndicator));
    expect(hexagon.bottom, closeTo(edge, 0.5));
    expect(hexagon.height, hexagonRefreshSize);

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a short pull draws part of the outline and refreshes nothing', (
    tester,
  ) async {
    int refreshes = 0;
    await pumpList(tester, () async => refreshes++);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('header')),
    );
    await gesture.moveBy(const Offset(0, 20));
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();

    expect(painter(tester)?.state, HexagonState.tracing);
    expect(painter(tester)?.progress, inExclusiveRange(0, 1));
    expect(tester.getTopLeft(find.text('header')).dy, 0);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(refreshes, 0);
  });

  testWidgets('reselecting the tab refreshes through the shortcuts', (
    tester,
  ) async {
    final NavBarReselectController reselect = NavBarReselectController();
    int refreshes = 0;
    await tester.pumpWidget(
      NavBarReselect(
        controller: reselect,
        child: RefreshShortcuts(
          onRefresh: () async => refreshes++,
          child: const SizedBox(),
        ),
      ),
    );

    await reselect.reselect();

    expect(refreshes, 1);
  });

  testWidgets('the tab and F5 refresh under the hexagon, held while loading', (
    tester,
  ) async {
    final NavBarReselectController reselect = NavBarReselectController();
    Completer<void> loading = Completer();
    int refreshes = 0;
    await pumpList(tester, () {
      refreshes++;
      return loading.future;
    }, reselect: reselect);

    for (final Future<void> Function() trigger in [
      () async => unawaited(reselect.reselect()),
      () => tester.sendKeyEvent(LogicalKeyboardKey.f5),
    ]) {
      await trigger();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(painter(tester)?.state, HexagonState.loading);

      loading.complete();
      await tester.pumpAndSettle();
      loading = Completer();

      expect(find.byType(HexagonalLoadingIndicator), findsNothing);
    }
    expect(refreshes, 2);
  });

  testWidgets('F5 refreshes only the page in view', (tester) async {
    final List<String> refreshed = [];
    final GlobalKey<NavigatorState> navigator = GlobalKey();
    Widget page(String name) => RefreshShortcuts(
      onRefresh: () async => refreshed.add(name),
      child: Text(name),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            Expanded(
              child: TickerMode(enabled: false, child: page('hidden tab')),
            ),
            Expanded(
              child: Navigator(
                key: navigator,
                onGenerateRoute: (_) =>
                    MaterialPageRoute(builder: (context) => page('covered')),
              ),
            ),
          ],
        ),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute(builder: (context) => page('on top')),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.f5);

    expect(refreshed, ['on top']);
  });

  testWidgets('after a rebuild, F5 and the tab reach the newest refresh', (
    tester,
  ) async {
    final NavBarReselectController reselect = NavBarReselectController();
    final List<String> refreshed = [];
    Widget page(String name) => MaterialApp(
      home: NavBarReselect(
        controller: reselect,
        child: RefreshShortcuts(
          onRefresh: () async => refreshed.add(name),
          child: const SizedBox(),
        ),
      ),
    );
    await tester.pumpWidget(page('first'));
    await tester.pumpWidget(page('second'));

    await tester.sendKeyEvent(LogicalKeyboardKey.f5);
    await reselect.reselect();

    expect(refreshed, ['second', 'second']);
  });

  testWidgets('the header keeps its state while the hexagon shows', (
    tester,
  ) async {
    CountedHeader.created = 0;
    await pumpList(tester, () async {}, header: const CountedHeader());
    expect(CountedHeader.created, 1);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('header')),
    );
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(find.byType(HexagonalLoadingIndicator), findsOneWidget);

    await gesture.moveBy(const Offset(0, -40));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(CountedHeader.created, 1);
  });

  testWidgets('a short pull shows the hexagon over a solid header', (
    tester,
  ) async {
    await pumpList(
      tester,
      () async {},
      header: const ColoredBox(
        color: Colors.black,
        child: SizedBox(height: 72, child: Text('header')),
      ),
    );

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('header')),
    );
    await gesture.moveBy(const Offset(0, 10));
    await gesture.moveBy(const Offset(0, 10));
    await tester.pump();

    final Rect hexagon = tester.getRect(find.byType(HexagonalLoadingIndicator));
    expect(hexagon.center.dy, lessThan(72));
    expect(
      find.byType(HexagonalLoadingIndicator).hitTestable(),
      findsOneWidget,
    );

    await gesture.up();
    await tester.pumpAndSettle();
  });
}
