import 'dart:convert';

import 'package:e1547/app/app.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '_support/perf.dart';

const bool perfProfileBuilds = bool.fromEnvironment('PERF_PROFILE_BUILDS');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final results = <String, Object?>{'device': deviceFacts()};

  tearDownAll(() {
    binding.reportData = {...?binding.reportData, 'perf': results};
  });

  Future<void> openSearch(WidgetTester tester) async {
    await seedApp();
    await tester.pumpWidget(const App());
    await waitFor(tester, find.byTooltip('Search'));
    await settle(tester, timeout: const Duration(seconds: 5));
    await tester.tap(find.byTooltip('Search'));
    await waitFor(tester, find.byType(DragToOpen));
    await hold(tester, const Duration(seconds: 3));
  }

  Future<void> dragClosed(WidgetTester tester) async {
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(SheetGrip).last),
    );
    for (int i = 0; i < 40; i++) {
      await gesture.moveBy(const Offset(0, 15));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await gesture.up();
    await settle(tester, timeout: const Duration(seconds: 3));
  }

  Future<void> dragOpen(WidgetTester tester) async {
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(DragToOpen)),
    );
    for (int i = 0; i < 50; i++) {
      await gesture.moveBy(const Offset(0, -12));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await gesture.up();
    await settle(tester, timeout: const Duration(seconds: 3));
  }

  Future<void> record(
    WidgetTester tester,
    String name,
    Future<void> Function() body,
  ) async {
    final recorder = FrameRecorder(binding)..start();
    debugProfileBuildsEnabled = perfProfileBuilds;
    debugProfileLayoutsEnabled = perfProfileBuilds;
    await binding.traceAction(body, reportKey: 'timeline_$name');
    debugProfileBuildsEnabled = false;
    debugProfileLayoutsEnabled = false;
    recorder.stop();
    results[name] = recorder.summarize();
    debugPrint('PERF $name ${jsonEncode(results[name])}');
  }

  perfTest('drags the search sheet open from the dock', (tester) async {
    await openSearch(tester);
    await dragOpen(tester);
    await dragClosed(tester);

    await record(tester, 'drag_open', () async {
      for (int i = 0; i < (perfProfileBuilds ? 1 : 3); i++) {
        await dragOpen(tester);
        await hold(tester, const Duration(milliseconds: 500));
        await dragClosed(tester);
        await hold(tester, const Duration(milliseconds: 500));
      }
    });
  });

  perfTest('taps the search sheet open', (tester) async {
    await openSearch(tester);
    await tester.tap(find.byType(DragToOpen));
    await settle(tester, timeout: const Duration(seconds: 3));
    await dragClosed(tester);

    await record(tester, 'tap_open', () async {
      for (int i = 0; i < 3; i++) {
        await tester.tap(find.byType(DragToOpen));
        await settle(tester, timeout: const Duration(seconds: 3));
        await hold(tester, const Duration(milliseconds: 500));
        await dragClosed(tester);
        await hold(tester, const Duration(milliseconds: 500));
      }
    });
  });

  perfTest('scrolls the post grid', (tester) async {
    await openSearch(tester);
    await waitFor(tester, find.byType(PostTile));

    Future<void> flings() async {
      for (int i = 0; i < 3; i++) {
        await tester.fling(
          find.byType(Scrollable).first,
          const Offset(0, -500),
          2500,
        );
        await settle(tester, timeout: const Duration(seconds: 4));
      }
      for (int i = 0; i < 3; i++) {
        await tester.fling(
          find.byType(Scrollable).first,
          const Offset(0, 500),
          2500,
        );
        await settle(tester, timeout: const Duration(seconds: 4));
      }
    }

    await flings();
    await record(tester, 'grid', flings);
  });
}
