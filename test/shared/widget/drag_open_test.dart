import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const double sheetHeight = 300;

  Future<void> pumpDock(
    WidgetTester tester, {
    WidgetBuilder? builder,
    VoidCallback? onDockTap,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: DragToOpen(
            sheet: () => AppSheet<void>(
              floating: true,
              builder:
                  builder ??
                  (context) => const SizedBox(
                    height: sheetHeight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [Text('sheet top'), Text('sheet bottom')],
                    ),
                  ),
            ),
            child: GestureDetector(
              onTap: onDockTap,
              child: const SizedBox(height: 72, child: Text('dock')),
            ),
          ),
        ),
      ),
    ),
  );

  double screenHeight(WidgetTester tester) =>
      tester.view.physicalSize.height / tester.view.devicePixelRatio;

  Rect card(WidgetTester tester) => tester.getRect(
    find
        .ancestor(
          of: find.text('sheet bottom'),
          matching: find.byType(Material),
        )
        .first,
  );

  double restingTop(WidgetTester tester) =>
      screenHeight(tester) - 16 - sheetHeight;

  Future<TestGesture> lift(WidgetTester tester, double distance) async {
    final TestGesture finger = await tester.startGesture(
      tester.getCenter(find.text('dock')),
    );
    for (double moved = 0; moved < distance; moved += 10) {
      await finger.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    return finger;
  }

  testWidgets('dragging the dock up opens the sheet', (tester) async {
    await pumpDock(tester);

    await tester.drag(find.text('dock'), const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(find.text('sheet top'), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.text('sheet top'))).canPop(),
      isTrue,
    );
  });

  testWidgets('a dragged-open sheet closes and leaves nothing behind', (
    tester,
  ) async {
    await pumpDock(tester);
    await tester.drag(find.text('dock'), const Offset(0, -300));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.text('sheet top'), findsNothing);
    expect(Navigator.of(tester.element(find.text('dock'))).canPop(), isFalse);
  });

  testWidgets('the sheet stretches up from the dock under the finger, its '
      'bottom showing first', (tester) async {
    await pumpDock(tester);
    final double dockTop = tester.getTopLeft(find.text('dock')).dy;

    final TestGesture finger = await lift(tester, 100);

    final Rect stretched = card(tester);
    expect(stretched.top, closeTo(dockTop - 100, 12));
    expect(stretched.bottom, screenHeight(tester) - 16);
    expect(
      stretched.contains(tester.getCenter(find.text('sheet bottom'))),
      isTrue,
    );
    expect(
      stretched.contains(tester.getCenter(find.text('sheet top'))),
      isFalse,
    );

    await finger.moveBy(const Offset(0, -40));
    await tester.pump();
    expect(card(tester).top, closeTo(stretched.top - 40, 1));
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a sheet let go part way opens on from there without a jump', (
    tester,
  ) async {
    await pumpDock(tester);
    final TestGesture finger = await lift(tester, 160);
    await tester.pump(const Duration(milliseconds: 100));
    double last = card(tester).top;
    final double released = last;

    await finger.up();
    await tester.pump(const Duration(milliseconds: 16));
    expect(card(tester).top, closeTo(released, 30));
    for (int i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final double now = card(tester).top;
      expect(now, lessThanOrEqualTo(last + 0.5));
      last = now;
    }
    await tester.pumpAndSettle();

    expect(card(tester).top, closeTo(restingTop(tester), 1));
    expect(
      Navigator.of(tester.element(find.text('sheet top'))).canPop(),
      isTrue,
    );
  });

  testWidgets('a sheet let go open is the open sheet within half a second', (
    tester,
  ) async {
    await pumpDock(tester);
    final TestGesture finger = await lift(tester, 160);
    await tester.pump(const Duration(milliseconds: 100));

    await finger.up();
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(
      Navigator.of(tester.element(find.text('sheet top'))).canPop(),
      isTrue,
    );
    expect(find.text('sheet top'), findsOneWidget);
  });

  testWidgets('a touch while the sheet springs open opens it at once and '
      'reaches nothing under it', (tester) async {
    int taps = 0;
    await pumpDock(tester, onDockTap: () => taps++);
    final TestGesture finger = await lift(tester, 160);
    await tester.pump(const Duration(milliseconds: 100));
    await finger.up();
    await tester.pump(const Duration(milliseconds: 32));

    await tester.tapAt(tester.getCenter(find.text('dock')));
    await tester.pump();

    expect(taps, 0);
    expect(
      Navigator.of(tester.element(find.text('sheet top'))).canPop(),
      isTrue,
    );
    expect(card(tester).top, closeTo(restingTop(tester), 1));
    await tester.pumpAndSettle();
  });

  testWidgets('a short slow drag opens nothing', (tester) async {
    await pumpDock(tester);
    final TestGesture finger = await lift(tester, 50);
    await tester.pump(const Duration(milliseconds: 500));
    await finger.up();
    await tester.pumpAndSettle();

    expect(find.text('sheet top'), findsNothing);
    expect(find.text('sheet bottom'), findsNothing);
    expect(Navigator.of(tester.element(find.text('dock'))).canPop(), isFalse);
  });

  testWidgets('a drag down on the dock opens nothing', (tester) async {
    await pumpDock(tester);

    await tester.drag(find.text('dock'), const Offset(0, 200));
    await tester.pumpAndSettle();

    expect(find.text('sheet bottom'), findsNothing);
  });

  testWidgets('the sheet takes focus only once it has opened', (tester) async {
    await pumpDock(
      tester,
      builder: (context) => const SizedBox(
        height: sheetHeight,
        child: Column(children: [Text('sheet bottom'), _ArrivingField()]),
      ),
    );
    bool focused() => find
        .byType(EditableText)
        .evaluate()
        .any((e) => (e.widget as EditableText).focusNode.hasFocus);

    final TestGesture finger = await lift(tester, 200);
    await tester.pump();
    expect(focused(), isFalse);

    await finger.up();
    await tester.pumpAndSettle();
    expect(focused(), isTrue);
  });
}

class _ArrivingField extends StatefulWidget {
  const _ArrivingField();

  @override
  State<_ArrivingField> createState() => _ArrivingFieldState();
}

class _ArrivingFieldState extends State<_ArrivingField> with FocusOnArrival {
  @override
  final FocusNode arrivalFocus = FocusNode();

  @override
  void dispose() {
    arrivalFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(focusNode: arrivalFocus);
}
