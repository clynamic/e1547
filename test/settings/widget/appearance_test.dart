import 'package:e1547/app/app.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notified_preferences/notified_preferences.dart';

void main() {
  late Settings settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = await Settings.getInstance();
  });

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: const MaterialApp(home: AppearanceSettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('picking a grid size stores its tile size', (tester) async {
    await show(tester);

    await tester.tap(find.text('Small'));
    await tester.pump();
    expect(settings.tileSize.value, GridSize.small.tileSize);

    await tester.tap(find.text('Large'));
    await tester.pump();
    expect(settings.tileSize.value, GridSize.large.tileSize);
  });

  testWidgets('a tile size between the sizes shows the nearest', (
    tester,
  ) async {
    settings.tileSize.value = 180;
    await show(tester);

    expect(
      tester
          .widget<Segments<GridSize>>(find.byType(Segments<GridSize>))
          .selected,
      GridSize.large,
    );
  });

  testWidgets('themes read Dark, Navy, AMOLED and Light', (tester) async {
    await show(tester);

    expect(
      tester
          .widget<Segments<AppTheme>>(find.byType(Segments<AppTheme>))
          .values
          .map(appThemeName),
      ['Dark', 'Navy', 'AMOLED', 'Light'],
    );

    await tester.tap(find.text('Navy'));
    await tester.pump();

    expect(settings.theme.value, AppTheme.blue);
  });

  testWidgets('the preview has as many columns as the grid', (tester) async {
    settings.tileSize.value = GridSize.small.tileSize;
    await show(tester);
    final double width =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final Finder tiles = find.descendant(
      of: find.byType(AppearancePreview),
      matching: find.byType(Container),
    );

    expect(
      tester.getSize(tiles.first).width,
      closeTo((width - 8 - 3 * 4) / 4, 0.5),
    );
  });
}
