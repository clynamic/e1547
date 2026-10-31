import 'package:drift/drift.dart' hide isNull;
import 'package:e1547/app/app.dart';
import 'package:e1547/files/files.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';

void main() {
  setUpAll(initializeTestApp);

  late TestEnvironment env;

  setUp(() async => env = await TestEnvironment.start());

  tearDown(() => env.dispose());

  Future<void> cache(String cache, int length) =>
      FileCacheRepository(database: env.sqlite).add(
        FileCacheTableDataCompanion.insert(
          cache: cache,
          key: '$cache-$length',
          url: 'http://example.invalid/$length',
          relativePath: '$length.jpg',
          validTill: DateTime(2030),
          length: Value(length),
          touched: DateTime(2026),
        ),
      );

  Future<void> show(WidgetTester tester) async {
    await tester.runAsync(
      () => tester.pumpWidget(
        env.app(
          const AdvancedSettingsPage(),
          providers: [Provider<AppStorage>.value(value: env.client.storage)],
        ),
      ),
    );
    await env.settle(tester);
  }

  test('the cache size adds up the files of that cache alone', () async {
    await cache(fileCacheKey, 1500);
    await cache(fileCacheKey, 500);
    await cache('other', 9000);

    expect(
      await FileCacheRepository(
        database: env.sqlite,
      ).totalLength(fileCacheKey).first,
      2000,
    );
  });

  test('errors today read as a count', () {
    expect(errorsTodayWords(0), 'No errors today');
    expect(errorsTodayWords(2), '2 errors today');
  });

  displayTest('the image cache shows what it holds on this device', (
    tester,
  ) async {
    await tester.runAsync(() => cache(fileCacheKey, 3 * 1024 * 1024));
    await show(tester);

    expect(find.text('3 MB on this device'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Clear'), findsOneWidget);
  });

  displayTest('the developer section shows in developer mode', (tester) async {
    await show(tester);
    await tester.drag(find.byType(Scrollable), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Image cache'), findsOneWidget);
    expect(find.text('Verbose logs'), findsNothing);

    env.settings.showDev.value = true;
    await tester.pump();

    await tester.scrollUntilVisible(find.text('Verbose logs'), 200);

    expect(find.text('Developer mode'), findsOneWidget);
    expect(find.text('Beta features'), findsOneWidget);
    expect(find.text('Verbose logs'), findsOneWidget);
  });
}
