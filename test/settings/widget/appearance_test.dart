import 'package:e1547/app/app.dart';
import 'package:e1547/post/post.dart';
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

  Future<void> show(WidgetTester tester, {double height = 844}) async {
    tester.view.physicalSize = Size(390, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: const MaterialApp(home: AppearanceSettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  double screenWidth(WidgetTester tester) =>
      tester.view.physicalSize.width / tester.view.devicePixelRatio;

  testWidgets('tiles to a row sizes tiles so this screen fits that many', (
    tester,
  ) async {
    await show(tester);
    final double width = screenWidth(tester);
    expect(tileColumns(width, settings.tileSize.value), 2);

    await tester.tap(find.byTooltip('Fewer'));
    await tester.pump();
    expect(settings.tileSize.value, 200);

    await tester.tap(find.byTooltip('More'));
    await tester.pump();

    expect(settings.tileSize.value, (width / 3).round());
    expect(tileColumns(width, settings.tileSize.value), 3);
    expect(find.text('3'), findsOneWidget);
  });

  test('the count says when tiles are as large or as small as they go', () {
    expect(tileColumnWords(2, most: 4), 'Two, as large as they go');
    expect(tileColumnWords(3, most: 4), 'Three');
    expect(tileColumnWords(4, most: 4), 'Four, as small as they go');
  });

  test('the title line names the theme, the count and the post info', () {
    expect(
      lookWords(theme: AppTheme.dark, columns: 2, info: TileInfo.favorites),
      'Dark · two to a row · favorites shown',
    );
    expect(
      lookWords(theme: AppTheme.blue, columns: 3, info: TileInfo.off),
      'Navy · three to a row',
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
    await show(tester);
    settings.tileSize.value = (screenWidth(tester) / 4).round();
    await tester.pump();
    final double width = screenWidth(tester);
    final Finder tiles = find.descendant(
      of: find.byType(AppearancePreview),
      matching: find.byType(ClipRRect),
    );

    expect(
      tester.getSize(tiles.first).width,
      closeTo((width - 8 - 3 * 4) / 4, 0.5),
    );
  });

  testWidgets('the hand is picked from its drawn card', (tester) async {
    await show(tester);

    await tester.tap(find.text('Left hand'));
    await tester.pump();

    expect(settings.handedness.value, Handedness.left);
  });

  testWidgets('post info set to favorites marks favorites in the preview', (
    tester,
  ) async {
    await show(tester);
    expect(find.byType(FavoritePlate), findsNothing);

    await tester.ensureVisible(find.text('Favorites'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorites'));
    await tester.pump();

    expect(settings.tileInfo.value, TileInfo.favorites);
    expect(find.byType(FavoritePlate), findsWidgets);
  });

  test('post info turned on before reads as all', () async {
    SharedPreferences.setMockInitialValues({'showPostInfo': true});
    final Settings legacy = await Settings.getInstance();

    expect(legacy.tileInfo.value, TileInfo.all);
  });

  testWidgets('scrolled, the preview stays as a band above the bar', (
    tester,
  ) async {
    await show(tester, height: 600);
    Size preview() => tester.getSize(
      find
          .ancestor(
            of: find.byType(AppearancePreview),
            matching: find.byType(ClipRect),
          )
          .first,
    );
    expect(preview().height, appearancePreviewHeight);

    await tester.drag(find.text('Theme'), const Offset(0, -1000));
    await tester.pumpAndSettle();

    expect(preview().height, appearanceBandHeight);
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('a screen that scrolls a little still shrinks the preview', (
    tester,
  ) async {
    await show(tester);

    await tester.drag(find.text('Theme'), const Offset(0, -1000));
    await tester.pumpAndSettle();

    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.byType(AppearancePreview),
                  matching: find.byType(ClipRect),
                )
                .first,
          )
          .height,
      appearanceBandHeight,
    );
  });
}
