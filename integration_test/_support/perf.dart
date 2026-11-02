import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:e1547/app/app.dart';
import 'package:e1547/identity/identity.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:notified_preferences/notified_preferences.dart';

const int frameBudgetMicros = int.fromEnvironment(
  'PERF_BUDGET_MICROS',
  defaultValue: 8333,
);

const String perfOnly = String.fromEnvironment('PERF_ONLY');

void perfTest(String description, WidgetTesterCallback body) {
  if (perfOnly.isNotEmpty && !description.contains(perfOnly)) return;
  testWidgets(description, body);
}

const String perfHost = String.fromEnvironment(
  'PERF_HOST',
  defaultValue: 'http://192.168.1.106:8080',
);

const int perfHistory = int.fromEnvironment('PERF_HISTORY');

Future<void> seedApp() async {
  SharedPreferences.setMockInitialValues({});
  await initializeAppInfo();
  final storage = await initializeAppStorage();
  await storage.sqlite.customStatement('DELETE FROM identities_table');
  await storage.sqlite.customStatement('DELETE FROM query_storage_table');
  final identity = await IdentityRepository(storage.sqlite)
      .add(const IdentityRequest(host: perfHost));
  await storage.preferences.setInt('identity', identity.id);
  await storage.preferences.setBool('onboardingSeen', true);
  await storage.sqlite.customStatement('DELETE FROM histories_table');
  if (perfHistory > 0) {
    await storage.sqlite.customStatement('''
      WITH RECURSIVE seq(x) AS (
        SELECT 1 UNION ALL SELECT x + 1 FROM seq WHERE x < $perfHistory
      )
      INSERT INTO histories_table
        (visited_at, link, category, type, title, subtitle, thumbnails)
      SELECT
        strftime('%s', 'now') - x * 37,
        '/posts/' || (x * 7),
        CASE x % 4 WHEN 0 THEN 'searches' ELSE 'items' END,
        'posts',
        NULL,
        NULL,
        '[]'
      FROM seq
    ''');
    await storage.sqlite.customStatement('''
      INSERT INTO histories_identities_table (identity, history)
      SELECT ${identity.id}, id FROM histories_table
    ''');
    final rows = await storage.sqlite
        .customSelect('SELECT count(*) AS c FROM histories_table')
        .getSingle();
    debugPrint('PERF history_rows ${rows.data['c']}');
  }
  await storage.close();
}

Future<void> measure(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester, {
  required String name,
  required Future<void> Function() body,
  Future<void> Function()? warmup,
}) async {
  if (warmup != null) {
    await warmup();
    await tester.pumpAndSettle();
  }
  await binding.traceAction(body, reportKey: name);
}

Future<void> settle(
  WidgetTester tester, {
  Duration timeout = const Duration(seconds: 30),
  bool Function()? until,
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (until != null && until()) return;
    if (until == null && !tester.binding.hasScheduledFrame) return;
  }
  if (until != null) {
    throw TimeoutException('condition not met within $timeout');
  }
}

Future<void> hold(WidgetTester tester, Duration duration) async {
  final deadline = DateTime.now().add(duration);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) =>
    settle(tester, timeout: timeout, until: () => finder.evaluate().isNotEmpty);

class FrameRecorder {
  FrameRecorder(this.binding);

  final IntegrationTestWidgetsFlutterBinding binding;
  final List<FrameTiming> timings = [];

  late final TimingsCallback _callback = timings.addAll;

  void start() {
    timings.clear();
    binding.addTimingsCallback(_callback);
  }

  void stop() => binding.removeTimingsCallback(_callback);

  Map<String, Object?> summarize() {
    final build = timings.map((e) => e.buildDuration.inMicroseconds).toList()
      ..sort();
    final raster = timings.map((e) => e.rasterDuration.inMicroseconds).toList()
      ..sort();
    final total = timings.map((e) => e.totalSpan.inMicroseconds).toList()
      ..sort();
    final vsync = timings.map((e) => e.vsyncOverhead.inMicroseconds).toList()
      ..sort();
    const budget = frameBudgetMicros;
    return {
      'frames': timings.length,
      'budget_micros': budget,
      'build_p50': _percentile(build, 0.50),
      'build_p90': _percentile(build, 0.90),
      'build_p99': _percentile(build, 0.99),
      'raster_p50': _percentile(raster, 0.50),
      'raster_p90': _percentile(raster, 0.90),
      'raster_p99': _percentile(raster, 0.99),
      'total_p99': _percentile(total, 0.99),
      'over_budget': timings
          .where(
            (e) =>
                e.buildDuration.inMicroseconds > budget ||
                e.rasterDuration.inMicroseconds > budget,
          )
          .length,
      'vsync_p50': _percentile(vsync, 0.50),
      'vsync_p99': _percentile(vsync, 0.99),
      'worst_vsync': vsync.isEmpty ? 0 : vsync.last,
      'late_frames': timings
          .where((e) => e.vsyncOverhead.inMicroseconds > budget)
          .length,
      'worst_build': build.isEmpty ? 0 : build.last,
      'worst_raster': raster.isEmpty ? 0 : raster.last,
    };
  }

  static int _percentile(List<int> sorted, double fraction) {
    if (sorted.isEmpty) return 0;
    final index = ((sorted.length - 1) * fraction).round();
    return sorted[index];
  }
}

Map<String, Object?> deviceFacts() => {
  'os': Platform.operatingSystem,
  'os_version': Platform.operatingSystemVersion,
  'host': perfHost,
  'dart': Platform.version.split(' ').first,
};
