import 'package:e1547/shared/shared.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/gestures.dart';

void main() {
  late ZoomController zoom;
  late List<Offset> spare;
  late Velocity? ended;

  Future<void> pump(
    WidgetTester tester, {
    Size content = const Size(1600, 800),
  }) async {
    zoom = ZoomController();
    addTearDown(zoom.dispose);
    spare = [];
    ended = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Zoomable(
          controller: zoom,
          content: content,
          onSpare: spare.add,
          onSpareEnd: (velocity) => ended = velocity,
          child: Container(color: Colors.red),
        ),
      ),
    );
  }

  double horizontal() => spare.fold<double>(0, (sum, e) => sum + e.dx);
  double vertical() => spare.fold<double>(0, (sum, e) => sum + e.dy);

  Offset under(Offset point) => zoom.transformation.toScene(point);

  Future<void> zoomInTo(WidgetTester tester, double scale) async {
    final Offset centre = tester.getCenter(find.byType(Zoomable));
    zoom.transformation.value = Matrix4.identity()
      ..translateByDouble(
        centre.dx * (1 - scale) - 40,
        centre.dy * (1 - scale),
        0,
        1,
      )
      ..scaleByDouble(scale, scale, 1, 1);
    await tester.pump();
  }

  testWidgets('passes a vertical drag on at rest scale', (tester) async {
    await pump(tester);

    await tester.drag(find.byType(Zoomable), const Offset(0, 120));
    await tester.pumpAndSettle();

    expect(vertical(), closeTo(100, 2));
    expect(horizontal(), 0);
    expect(ended, isNotNull);
  });

  testWidgets('a drag that begins away from an edge stays a pan', (
    tester,
  ) async {
    await pump(tester);
    zoom.transformation.value = Matrix4.identity()
      ..translateByDouble(-400, -300, 0, 1)
      ..scaleByDouble(2, 2, 1, 1);
    await tester.pump();

    await tester.drag(find.byType(Zoomable), const Offset(500, 600));
    await tester.pumpAndSettle();

    expect(spare, isEmpty);
    expect(zoom.transformation.value.getTranslation().y, -200);
  });

  testWidgets('a zoomed image keeps a vertical drag at its edge', (
    tester,
  ) async {
    await pump(tester);
    zoom.transformation.value = Matrix4.identity()..scaleByDouble(2, 2, 1, 1);
    await tester.pump();

    await tester.drag(find.byType(Zoomable), const Offset(0, 300));
    await tester.pumpAndSettle();

    expect(spare, isEmpty);
  });

  testWidgets('scrolling the mouse wheel zooms in', (tester) async {
    await pump(tester);
    final Offset centre = tester.getCenter(find.byType(Zoomable));
    final TestPointer mouse = TestPointer(1, PointerDeviceKind.mouse);
    mouse.hover(centre);
    for (int turn = 0; turn < 5; turn++) {
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -120)));
      await tester.pump();
    }

    expect(zoom.scale, greaterThan(1));
  });

  testWidgets('a zoom too small to count still passes a drag on', (
    tester,
  ) async {
    await pump(tester);
    zoom.transformation.value = Matrix4.identity()
      ..scaleByDouble(1.05, 1.05, 1, 1);
    await tester.pump();
    expect(zoom.isZoomed, isFalse);

    await tester.drag(find.byType(Zoomable), const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(vertical(), greaterThan(300));
  });

  testWidgets('a double tap after a free zoom returns to rest', (tester) async {
    await pump(tester);
    zoom.transformation.value = Matrix4.identity()
      ..translateByDouble(-100, -100, 0, 1)
      ..scaleByDouble(3.3, 3.3, 1, 1);
    await tester.pump();

    await doubleTap(tester, const Offset(400, 300));

    expect(zoom.transformation.value, Matrix4.identity());
  });

  testWidgets('a double tap zooms in on the tapped point', (tester) async {
    await pump(tester, content: const Size(1600, 1200));

    await doubleTap(tester, const Offset(300, 200));

    expect(zoom.scale, closeTo(2.5, 0.001));
    expect(under(const Offset(300, 200)).dx, closeTo(300, 1));
    expect(under(const Offset(300, 200)).dy, closeTo(200, 1));
  });

  testWidgets('a double tap near an edge is clamped to the image', (
    tester,
  ) async {
    await pump(tester);

    await doubleTap(tester, const Offset(40, 120));

    expect(zoom.scale, closeTo(1.5, 0.001));
    expect(under(const Offset(40, 120)).dx, closeTo(40, 1));
    expect(
      zoom.transformation.value.getTranslation().y,
      closeTo(-100 * 1.5, 0.01),
    );
  });

  testWidgets('a double tap on the letterbox zooms the image centre', (
    tester,
  ) async {
    await pump(tester);

    await doubleTap(tester, const Offset(300, 40));

    expect(zoom.scale, closeTo(1.5, 0.001));
    expect(under(const Offset(400, 300)).dx, closeTo(400, 1));
    expect(under(const Offset(400, 300)).dy, closeTo(300, 1));
  });

  for (final (String name, Size content, List<double> stages) in [
    ('fill, then original size', const Size(3200, 1600), [1.5, 4]),
    ('original size below the fill', const Size(1600, 320), [3.75, 2]),
    (
      'original size clamped to the deepest zoom',
      const Size(16000, 8000),
      [1.5, 9],
    ),
    ('a step when both match', const Size(1200, 600), [1.5, 2.5]),
    ('original size alone', const Size(2400, 1800), [3]),
    ('a step for a barely larger image', const Size(880, 660), [2.5]),
    ('the fill alone when it passes the step', const Size(500, 100), [3.75]),
    (
      'the fill alone when the step is close to it',
      const Size(320, 100),
      [2.4],
    ),
  ]) {
    testWidgets('double taps walk the zoom stages and reset: $name', (
      tester,
    ) async {
      await pump(tester, content: content);

      for (final double stage in stages) {
        await doubleTap(tester, const Offset(300, 280));
        expect(zoom.scale, closeTo(stage, 0.001));
      }
      await doubleTap(tester, const Offset(300, 280));

      expect(zoom.transformation.value, Matrix4.identity());
    });
  }

  testWidgets('a double tap skips a stage the image already shows', (
    tester,
  ) async {
    await pump(tester, content: const Size(1120, 750));
    await zoomInTo(tester, 1.06);

    await doubleTap(tester, const Offset(400, 300));

    expect(zoom.scale, closeTo(2.5, 0.001));
  });

  testWidgets('a double tap after moving a zoom stage returns to rest', (
    tester,
  ) async {
    await pump(tester);
    await doubleTap(tester, const Offset(400, 300));
    await tester.drag(find.byType(Zoomable), const Offset(-60, 0));
    await tester.pumpAndSettle();

    await doubleTap(tester, const Offset(400, 300));

    expect(zoom.transformation.value, Matrix4.identity());
  });

  testWidgets('a pinch takes over a double tap in flight', (tester) async {
    await pump(tester);
    await zoomInTo(tester, 4);
    await tester.tapAt(const Offset(400, 300));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(const Offset(400, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));

    final TestGesture left = await tester.startGesture(const Offset(350, 300));
    final TestGesture right = await tester.startGesture(const Offset(450, 300));
    await left.moveBy(const Offset(-20, 0));
    await right.moveBy(const Offset(20, 0));
    final double held = zoom.scale;
    expect(held, greaterThan(1.5));
    await tester.pump(const Duration(milliseconds: 100));

    expect(zoom.scale, held);
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
  });

  late PageController pages;

  Future<void> pumpPages(
    WidgetTester tester, {
    Size content = const Size(1600, 800),
  }) async {
    zoom = ZoomController();
    addTearDown(zoom.dispose);
    pages = PageController(initialPage: 1);
    addTearDown(pages.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: PageView(
          controller: pages,
          children: [
            const Text('before'),
            Zoomable(
              controller: zoom,
              content: content,
              child: Container(color: Colors.red),
            ),
            const Text('after'),
          ],
        ),
      ),
    );
  }

  Future<TestGesture> swipe(WidgetTester tester, List<Offset> moves) async {
    final TestGesture finger = await tester.startGesture(
      const Offset(400, 300),
    );
    for (final Offset move in moves) {
      final int steps = (move.distance / 5).ceil();
      for (int step = 0; step < steps; step++) {
        await finger.moveBy(move / steps.toDouble());
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    return finger;
  }

  Future<void> zoomTo(WidgetTester tester, double shiftX) async {
    zoom.transformation.value = Matrix4.identity()
      ..translateByDouble(shiftX, 0, 0, 1)
      ..scaleByDouble(2, 2, 1, 1);
    await tester.pump();
  }

  double shiftX() => zoom.transformation.value.getTranslation().x;

  testWidgets(
    'a zoomed image at its edge passes an outward swipe to the pages',
    (tester) async {
      await pumpPages(tester);
      await zoomTo(tester, -800);

      final TestGesture finger = await swipe(tester, [const Offset(-500, 0)]);
      expect(pages.page, greaterThan(1.5));
      expect(shiftX(), -800);
      await finger.up();
      await tester.pumpAndSettle();

      expect(pages.page, 2);
    },
  );

  testWidgets(
    'a swipe that starts inward stays on the image after a reversal',
    (tester) async {
      await pumpPages(tester);
      await zoomTo(tester, -800);

      final TestGesture finger = await swipe(tester, [
        const Offset(100, 0),
        const Offset(-400, 0),
      ]);
      expect(pages.page, 1);
      expect(shiftX(), -800);
      await finger.up();
      await tester.pumpAndSettle();

      expect(pages.page, 1);
    },
  );

  testWidgets('a zoomed image away from its edges keeps every swipe', (
    tester,
  ) async {
    await pumpPages(tester);
    await zoomTo(tester, -400);

    final TestGesture finger = await swipe(tester, [const Offset(-300, 0)]);
    expect(pages.page, 1);
    expect(shiftX(), lessThan(-600));
    await finger.up();
    await tester.pumpAndSettle();

    expect(pages.page, 1);
  });

  testWidgets('a mostly vertical move at the edge stays on the image', (
    tester,
  ) async {
    await pumpPages(tester);
    await zoomTo(tester, -800);

    final TestGesture finger = await swipe(tester, [const Offset(-60, -200)]);
    expect(pages.page, 1);
    await finger.up();
    await tester.pumpAndSettle();

    expect(pages.page, 1);
  });

  testWidgets('a zoomed image stops at its own edges', (tester) async {
    await pump(tester);
    zoom.transformation.value = Matrix4.identity()
      ..translateByDouble(-400, -300, 0, 1)
      ..scaleByDouble(2, 2, 1, 1);
    await tester.pump();

    await tester.drag(find.byType(Zoomable), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(zoom.transformation.value.getTranslation().y, -200);

    await tester.drag(find.byType(Zoomable), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(zoom.transformation.value.getTranslation().y, -400);
  });

  testWidgets('an image narrower than the screen stays centred', (
    tester,
  ) async {
    await pump(tester, content: const Size(800, 1600));
    zoom.transformation.value = Matrix4.identity()
      ..translateByDouble(0, -150, 0, 1)
      ..scaleByDouble(1.5, 1.5, 1, 1);
    await tester.pump();

    await tester.drag(find.byType(Zoomable), const Offset(-200, -100));
    await tester.pumpAndSettle();

    expect(zoom.transformation.value.getTranslation().x, closeTo(-200, 0.01));
    expect(zoom.transformation.value.getTranslation().y, lessThan(-150));
  });

  testWidgets('a second finger settles the pull instead of releasing it', (
    tester,
  ) async {
    int cancelled = 0;
    zoom = ZoomController();
    addTearDown(zoom.dispose);
    spare = [];
    ended = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Zoomable(
          controller: zoom,
          content: const Size(1600, 800),
          onSpare: spare.add,
          onSpareEnd: (velocity) => ended = velocity,
          onSpareCancel: () => cancelled++,
          child: Container(color: Colors.red),
        ),
      ),
    );

    final TestGesture first = await dragSlowly(
      tester,
      const Offset(400, 300),
      const Offset(0, 15),
      steps: 10,
      pace: const Duration(milliseconds: 16),
    );
    expect(vertical(), greaterThan(100));
    final TestGesture second = await tester.startGesture(
      const Offset(300, 300),
    );
    await tester.pump();

    expect(cancelled, 1);
    expect(ended, isNull);
    await first.up();
    await second.up();
    await tester.pumpAndSettle();
  });

  Future<void> pinch(
    WidgetTester tester,
    double from,
    double to, {
    Offset centre = const Offset(400, 300),
  }) async {
    final TestGesture left = await tester.startGesture(
      centre - Offset(from / 2, 0),
    );
    final TestGesture right = await tester.startGesture(
      centre + Offset(from / 2, 0),
    );
    for (int step = 1; step <= 10; step++) {
      final double gap = from + (to - from) * step / 10;
      await left.moveTo(centre - Offset(gap / 2, 0));
      await right.moveTo(centre + Offset(gap / 2, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
  }

  testWidgets('a pinch from rest zooms around the fingers', (tester) async {
    await pump(tester);

    await pinch(tester, 200, 400, centre: const Offset(300, 300));

    expect(zoom.scale, greaterThan(1.5));
    expect(under(const Offset(300, 300)).dx, closeTo(300, 10));
    expect(under(const Offset(300, 300)).dy, closeTo(300, 10));
  });

  testWidgets('a pinch back in returns the image to its fitted place', (
    tester,
  ) async {
    await pump(tester);
    await pinch(tester, 200, 400);
    expect(zoom.isZoomed, isTrue);

    await pinch(tester, 400, 200);

    expect(zoom.scale, closeTo(1, 0.01));
    expect(zoom.transformation.value.getTranslation().x, closeTo(0, 0.01));
    expect(zoom.transformation.value.getTranslation().y, closeTo(0, 0.01));
  });

  testWidgets('a pinch on a letterboxed image is not pushed to cover it', (
    tester,
  ) async {
    await pump(tester, content: const Size(800, 1600));

    await pinch(tester, 200, 260);

    expect(zoom.scale, inExclusiveRange(1.05, 1.4));
  });
  Future<(TestGesture, TestGesture)> squeeze(
    WidgetTester tester, {
    required Offset left,
    required Offset right,
    Offset moveLeft = Offset.zero,
    Offset moveRight = Offset.zero,
  }) async {
    final TestGesture first = await tester.startGesture(left);
    final TestGesture second = await tester.startGesture(right);
    const int steps = 40;
    const Duration pace = Duration(milliseconds: 16);
    Duration at = Duration.zero;
    for (int step = 0; step < steps; step++) {
      at += pace;
      await first.moveBy(moveLeft / steps.toDouble(), timeStamp: at);
      await second.moveBy(moveRight / steps.toDouble(), timeStamp: at);
      await tester.pump(pace);
    }
    return (first, second);
  }

  testWidgets('every swipe at rest moves the pages', (tester) async {
    await pumpPages(tester);

    final TestGesture short = await swipe(tester, [const Offset(-200, 0)]);
    expect(pages.page, greaterThan(1.1));
    await short.up();
    await tester.pumpAndSettle();
    expect(pages.page, 1);

    final TestGesture finger = await swipe(tester, [const Offset(-500, 0)]);
    expect(pages.page, greaterThan(1.5));
    await finger.up();
    await tester.pumpAndSettle();

    expect(pages.page, 2);
  });

  testWidgets('a pinch at rest beside the screen edge zooms the image', (
    tester,
  ) async {
    await pumpPages(tester);

    final (TestGesture still, TestGesture moving) = await squeeze(
      tester,
      left: const Offset(780, 300),
      right: const Offset(500, 300),
      moveRight: const Offset(-200, 0),
    );

    expect(pages.page, 1);
    expect(zoom.scale, closeTo(480 / 280, 0.05));
    await still.up();
    await moving.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a pinch on a zoomed image at its edge zooms the image', (
    tester,
  ) async {
    await pumpPages(tester);
    await zoomTo(tester, -800);

    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(300, 300),
      right: const Offset(500, 300),
      moveLeft: const Offset(-100, 0),
      moveRight: const Offset(100, 0),
    );

    expect(pages.page, 1);
    expect(zoom.scale, closeTo(4, 0.1));
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'a wobbly double tap after a pan returns a zoomed image to rest',
    (tester) async {
      await pumpPages(tester);
      await zoomTo(tester, -400);
      final TestGesture pan = await swipe(tester, [const Offset(-100, 0)]);
      await pan.up();
      await tester.pumpAndSettle();
      expect(shiftX(), lessThan(-450));

      for (int tap = 0; tap < 2; tap++) {
        final TestGesture finger = await tester.startGesture(
          const Offset(400, 300),
        );
        await finger.moveBy(const Offset(8, 0));
        await finger.up();
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();

      expect(zoom.transformation.value, Matrix4.identity());
    },
  );

  testWidgets('a flung zoomed image drifts past where the finger let go', (
    tester,
  ) async {
    await pump(tester);
    zoom.transformation.value = Matrix4.identity()
      ..translateByDouble(-400, -300, 0, 1)
      ..scaleByDouble(2, 2, 1, 1);
    await tester.pump();

    await tester.fling(find.byType(Zoomable), const Offset(100, 0), 1000);
    await tester.pumpAndSettle();

    expect(shiftX(), greaterThan(-250));
  });

  testWidgets('a quick pinch keeps zooming after the fingers lift', (
    tester,
  ) async {
    await pump(tester);

    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(300, 300),
      right: const Offset(500, 300),
      moveLeft: const Offset(-200, 0),
      moveRight: const Offset(200, 0),
    );
    final double lifted = zoom.scale;
    await left.up();
    await right.up();
    await tester.pumpAndSettle();

    expect(zoom.scale, greaterThan(lifted + 0.01));
  });

  testWidgets('a trackpad scroll pans a zoomed image', (tester) async {
    await pump(tester);
    zoom.transformation.value = Matrix4.identity()
      ..translateByDouble(-400, -300, 0, 1)
      ..scaleByDouble(2, 2, 1, 1);
    await tester.pump();

    final TestPointer trackpad = TestPointer(1, PointerDeviceKind.trackpad);
    trackpad.hover(const Offset(400, 300));
    await tester.sendEventToBinding(trackpad.scroll(const Offset(30, 50)));
    await tester.pump();

    expect(zoom.scale, 2);
    expect(shiftX(), closeTo(-430, 0.01));
    expect(zoom.transformation.value.getTranslation().y, closeTo(-350, 0.01));
  });
  testWidgets(
    'a zoomed image narrower than the screen passes sideways swipes to the pages',
    (tester) async {
      await pumpPages(tester, content: const Size(800, 1600));
      zoom.transformation.value = Matrix4.identity()
        ..translateByDouble(-200, -150, 0, 1)
        ..scaleByDouble(1.5, 1.5, 1, 1);
      await tester.pump();

      final TestGesture finger = await swipe(tester, [const Offset(-500, 0)]);
      expect(pages.page, greaterThan(1.5));
      await finger.up();
      await tester.pumpAndSettle();

      expect(pages.page, 2);
    },
  );

  testWidgets('a pinch past the deepest zoom gives and springs back', (
    tester,
  ) async {
    await pump(tester);

    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(375, 300),
      right: const Offset(425, 300),
      moveLeft: const Offset(-375, 0),
      moveRight: const Offset(375, 0),
    );

    final double held = zoom.scale;
    expect(held, inExclusiveRange(1.5 * 6 + 0.5, 14));
    await tester.pump(const Duration(milliseconds: 200));
    await left.up();
    await right.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(zoom.scale, inExclusiveRange(1.5 * 6, held));
    await tester.pumpAndSettle();

    expect(zoom.scale, closeTo(1.5 * 6, 0.001));
  });

  testWidgets('a pinch in at rest gives and springs back to the fitted size', (
    tester,
  ) async {
    await pump(tester);

    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(200, 300),
      right: const Offset(600, 300),
      moveLeft: const Offset(150, 0),
      moveRight: const Offset(-150, 0),
    );

    expect(zoom.scale, inExclusiveRange(0.4, 0.9));
    await left.up();
    await right.up();
    await tester.pumpAndSettle();

    expect(zoom.transformation.value, Matrix4.identity());
  });

  testWidgets('a trackpad pinch inside the pages zooms the image', (
    tester,
  ) async {
    await pumpPages(tester);

    final TestGesture trackpad = await tester.createGesture(
      kind: PointerDeviceKind.trackpad,
    );
    await trackpad.panZoomStart(const Offset(400, 300));
    for (int step = 1; step <= 10; step++) {
      await trackpad.panZoomUpdate(
        const Offset(400, 300),
        scale: 1 + step / 10,
      );
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(pages.page, 1);
    expect(zoom.scale, greaterThan(1.5));
    await trackpad.panZoomEnd();
    await tester.pumpAndSettle();
  });

  Future<void> turn(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
  }

  double painted(WidgetTester tester) => tester
      .widgetList<Transform>(
        find.descendant(
          of: find.byType(Zoomable),
          matching: find.byType(Transform),
        ),
      )
      .first
      .transform
      .getMaxScaleOnAxis();

  testWidgets('a zoom stage stays the same stage through a turn', (
    tester,
  ) async {
    await turn(tester, const Size(412, 915));
    await pump(tester, content: const Size(2640, 1200));
    await doubleTap(tester, const Offset(206, 457));
    expect(zoom.scale, closeTo(915 / (412 / 2.2), 0.01));
    await turn(tester, const Size(915, 412));
    expect(zoom.scale, closeTo(915 / (412 * 2.2), 0.01));
    await turn(tester, const Size(412, 915));
    expect(zoom.scale, closeTo(915 / (412 / 2.2), 0.01));
    await doubleTap(tester, const Offset(206, 457));
    expect(zoom.scale, closeTo(2640 / 412, 0.01));
    await turn(tester, const Size(915, 412));
    expect(zoom.scale, closeTo(2640 / (412 * 2.2), 0.01));
  });

  testWidgets('a free zoom comes back unchanged after turning twice', (
    tester,
  ) async {
    await turn(tester, const Size(800, 400));
    await pump(tester);
    zoom.transformation.value = Matrix4.identity()..scaleByDouble(2, 2, 1, 1);
    await tester.pump();
    await turn(tester, const Size(400, 800));
    expect(zoom.scale, closeTo(2, 0.001));
    expect(under(const Offset(200, 400)).dx, closeTo(100, 0.5));
    await turn(tester, const Size(800, 400));
    expect(zoom.scale, closeTo(2, 0.001));
    expect(under(Offset.zero).distance, lessThan(0.5));
  });

  testWidgets('a resize is painted refitted in its first frame', (
    tester,
  ) async {
    await turn(tester, const Size(400, 800));
    await pump(tester, content: const Size(400, 500));
    await doubleTap(tester, const Offset(200, 400));
    tester.view.physicalSize = const Size(800, 400);
    await tester.pump();
    expect(painted(tester), closeTo(2.5, 0.001));
    expect(zoom.scale, closeTo(2.5, 0.001));
  });

  testWidgets('a pinch held through a resize carries on without a jump', (
    tester,
  ) async {
    await turn(tester, const Size(400, 800));
    await pump(tester, content: const Size(400, 500));
    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(150, 200),
      right: const Offset(250, 200),
      moveLeft: const Offset(-100, 0),
      moveRight: const Offset(100, 0),
    );
    await turn(tester, const Size(800, 400));
    final double scale = zoom.scale;
    final Offset scene = under(const Offset(200, 200));
    await left.moveBy(const Offset(-1, 0));
    await tester.pump();
    expect(zoom.scale, closeTo(scale, 0.05));
    expect((under(const Offset(200, 200)) - scene).distance, lessThan(2));
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
  });

  testWidgets('fingers meeting at one point squeeze and spring back', (
    tester,
  ) async {
    await pump(tester);
    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(300, 300),
      right: const Offset(500, 300),
      moveLeft: const Offset(100, 0),
      moveRight: const Offset(-100, 0),
    );
    expect(zoom.scale, inExclusiveRange(0.2, 0.3));
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(zoom.transformation.value, Matrix4.identity());
  });

  testWidgets(
    'a finger left over from a squeeze lets it spring back and only a '
    'fresh touch pulls',
    (tester) async {
      await pump(tester);
      final (TestGesture left, TestGesture right) = await squeeze(
        tester,
        left: const Offset(200, 300),
        right: const Offset(600, 300),
        moveLeft: const Offset(150, 0),
        moveRight: const Offset(-150, 0),
      );
      await right.up();
      for (int i = 0; i < 40; i++) {
        await left.moveBy(const Offset(0, 4));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(zoom.transformation.value, Matrix4.identity());
      expect(spare, isEmpty);
      await left.up();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Zoomable), const Offset(0, 120));
      await tester.pumpAndSettle();
      expect(vertical(), closeTo(100, 2));
    },
  );

  testWidgets(
    'a finger left over past the deepest zoom pans after the spring back',
    (tester) async {
      await pump(tester);
      final (TestGesture left, TestGesture right) = await squeeze(
        tester,
        left: const Offset(375, 300),
        right: const Offset(425, 300),
        moveLeft: const Offset(-375, 0),
        moveRight: const Offset(375, 0),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await right.up();
      for (int i = 0; i < 5; i++) {
        await left.moveBy(const Offset(4, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(zoom.scale, closeTo(9, 0.001));
      final double before = shiftX();
      await left.moveBy(const Offset(10, 0));
      await tester.pump();
      expect(shiftX() - before, closeTo(10, 0.5));
      await left.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets('a wheel turn makes the next double tap reset', (tester) async {
    await pump(tester);
    await doubleTap(tester, const Offset(400, 300));
    final TestPointer mouse = TestPointer(9, PointerDeviceKind.mouse);
    mouse.hover(const Offset(400, 300));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -40)));
    await tester.pump();
    await doubleTap(tester, const Offset(400, 300));
    expect(zoom.transformation.value, Matrix4.identity());
  });

  testWidgets(
    'an overstretched image springs back around the fingers and can be '
    'gripped again without a jump',
    (tester) async {
      await pump(tester);
      const Offset focus = Offset(300, 300);
      final (TestGesture left, TestGesture right) = await squeeze(
        tester,
        left: focus - const Offset(20, 0),
        right: focus + const Offset(20, 0),
        moveLeft: const Offset(-270, 0),
        moveRight: const Offset(270, 0),
      );
      final Offset scene = under(focus);
      await tester.pump(const Duration(milliseconds: 200));
      await left.up();
      await right.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      final double held = zoom.scale;
      expect(held, greaterThan(9.1));
      final TestGesture first = await tester.startGesture(
        const Offset(200, 300),
      );
      final TestGesture second = await tester.startGesture(
        const Offset(400, 300),
      );
      await first.moveBy(const Offset(-1, 0));
      await second.moveBy(const Offset(1, 0));
      await tester.pump(const Duration(milliseconds: 50));
      expect(zoom.scale, closeTo(held, 0.1));
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      expect(zoom.scale, closeTo(9, 0.001));
      expect((under(focus) - scene).distance, lessThan(2));
    },
  );

  testWidgets('a resize during a double tap zoom ends at the stage', (
    tester,
  ) async {
    await turn(tester, const Size(400, 800));
    await pump(tester, content: const Size(400, 500));
    await tester.tapAt(const Offset(300, 400));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(const Offset(300, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await turn(tester, const Size(800, 400));
    expect(zoom.scale, closeTo(2.5, 0.001));
  });

  testWidgets('a touch during a spring back to rest does not pull', (
    tester,
  ) async {
    await pump(tester);
    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(200, 300),
      right: const Offset(600, 300),
      moveLeft: const Offset(150, 0),
      moveRight: const Offset(-150, 0),
    );
    await left.up();
    await right.up();
    await tester.pump();

    final TestGesture finger = await tester.startGesture(
      const Offset(400, 300),
    );
    for (int i = 0; i < 20; i++) {
      await finger.moveBy(const Offset(0, 4));
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(spare, isEmpty);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a resize during a reset ends at rest', (tester) async {
    await turn(tester, const Size(400, 800));
    await pump(tester, content: const Size(400, 500));
    await zoomInTo(tester, 3);
    await tester.tapAt(const Offset(200, 400));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(const Offset(200, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    await turn(tester, const Size(800, 400));
    expect(zoom.transformation.value, Matrix4.identity());
  });
  testWidgets('a pan during a turn stays through the next turn', (
    tester,
  ) async {
    await turn(tester, const Size(400, 800));
    await pump(tester, content: const Size(400, 500));
    await zoomInTo(tester, 3);
    final TestGesture finger = await tester.startGesture(
      const Offset(200, 400),
    );
    for (int i = 0; i < 4; i++) {
      await finger.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await turn(tester, const Size(800, 400));
    for (int i = 0; i < 4; i++) {
      await finger.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    final double middle = (under(const Offset(400, 200)).dx - 240) / 320;
    await turn(tester, const Size(400, 800));
    expect(under(const Offset(200, 400)).dx / 400, closeTo(middle, 0.01));
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a squeeze held through a turn stays until released', (
    tester,
  ) async {
    await turn(tester, const Size(400, 800));
    await pump(tester, content: const Size(400, 500));
    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(100, 400),
      right: const Offset(300, 400),
      moveLeft: const Offset(50, 0),
      moveRight: const Offset(-50, 0),
    );
    final double held = zoom.scale;
    expect(held, lessThan(1));
    await turn(tester, const Size(800, 400));
    expect(zoom.scale, closeTo(held, 0.01));
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(zoom.transformation.value, Matrix4.identity());
  });

  testWidgets('a quick pinch past the deepest zoom springs back gradually', (
    tester,
  ) async {
    await pump(tester);
    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(375, 300),
      right: const Offset(425, 300),
      moveLeft: const Offset(-375, 0),
      moveRight: const Offset(375, 0),
    );
    final double held = zoom.scale;
    await left.up();
    await right.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(zoom.scale, inExclusiveRange(1.5 * 6 + 0.01, held));
    await tester.pumpAndSettle();
    expect(zoom.scale, closeTo(1.5 * 6, 0.001));
  });

  testWidgets('a touch during a spring back to rest does not slow it', (
    tester,
  ) async {
    await pump(tester);
    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(200, 300),
      right: const Offset(600, 300),
      moveLeft: const Offset(150, 0),
      moveRight: const Offset(-150, 0),
    );
    await left.up();
    await right.up();
    await tester.pump();
    final TestGesture finger = await tester.startGesture(
      const Offset(400, 300),
    );
    for (int i = 0; i < 3; i++) {
      await finger.moveBy(const Offset(0, 8));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await tester.pump(const Duration(milliseconds: 160));
    expect(zoom.transformation.value, Matrix4.identity());
  });

  testWidgets('a double tap during a pinch coast resets to rest', (
    tester,
  ) async {
    await pump(tester);
    final (TestGesture left, TestGesture right) = await squeeze(
      tester,
      left: const Offset(375, 300),
      right: const Offset(425, 300),
      moveLeft: const Offset(-160, 0),
      moveRight: const Offset(160, 0),
    );
    await left.up();
    await right.up();
    await tester.tapAt(const Offset(400, 300));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(const Offset(400, 300));
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(zoom.transformation.value, Matrix4.identity());
  });

  testWidgets('a trackpad pan makes the next double tap reset', (tester) async {
    await pump(tester);
    await doubleTap(tester, const Offset(400, 300));
    final TestPointer trackpad = TestPointer(9, PointerDeviceKind.trackpad);
    trackpad.hover(const Offset(400, 300));
    await tester.sendEventToBinding(trackpad.scroll(const Offset(30, 0)));
    await tester.pump();
    await doubleTap(tester, const Offset(400, 300));
    expect(zoom.transformation.value, Matrix4.identity());
  });

  testWidgets('an image reset after a turn rests through the next turn', (
    tester,
  ) async {
    await turn(tester, const Size(400, 800));
    await pump(tester, content: const Size(400, 500));
    await zoomInTo(tester, 3);
    await turn(tester, const Size(800, 400));
    await doubleTap(tester, const Offset(400, 200));
    await turn(tester, const Size(400, 800));
    expect(zoom.transformation.value, Matrix4.identity());
  });

  testWidgets('a zoom stage that fits one turn comes back on the next', (
    tester,
  ) async {
    await turn(tester, const Size(800, 600));
    await pump(tester, content: const Size(600, 800));
    await doubleTap(tester, const Offset(400, 150));
    expect(zoom.scale, closeTo(800 / 450, 0.001));
    await turn(tester, const Size(600, 800));
    expect(zoom.transformation.value, Matrix4.identity());
    await turn(tester, const Size(800, 600));
    expect(zoom.scale, closeTo(800 / 450, 0.001));
  });

  testWidgets('a pull held through a turn follows only the finger', (
    tester,
  ) async {
    await turn(tester, const Size(800, 600));
    await pump(tester);
    await zoomInTo(tester, 1.05);
    final TestGesture finger = await tester.startGesture(
      const Offset(400, 300),
    );
    for (int i = 0; i < 4; i++) {
      await finger.moveBy(const Offset(0, 10));
      await tester.pump();
    }
    await turn(tester, const Size(600, 800));
    await finger.moveBy(const Offset(0, 10));
    await tester.pump();
    expect(spare.last.dy, closeTo(10, 0.5));
    await finger.up();
    await tester.pumpAndSettle();
  });
}
