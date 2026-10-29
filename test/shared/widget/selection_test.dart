import 'package:e1547/shared/shared.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Item = ({int id, int version});

void main() {
  late SelectionLayoutData<int> data;
  late SelectionLayoutData<Item> selection;

  Future<void> pumpGrid(WidgetTester tester, {List<int>? items}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SelectionLayout<int>(
              items: items ?? List.generate(6, (i) => i),
              keyOf: (item) => item,
              child: Builder(
                builder: (context) {
                  data = SelectionLayout.of<int>(context);
                  return GridView.count(
                    crossAxisCount: 3,
                    children: [
                      for (final int item in data.items)
                        TileSelectionOverlay<int>(
                          item: item,
                          marker: const Icon(Icons.favorite),
                          child: Center(child: Text('tile $item')),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );

  Finder badge(int item) => find.descendant(
    of: find.widgetWithText(TileSelectionOverlay<int>, 'tile $item'),
    matching: find.byIcon(Icons.check),
  );

  double shown(WidgetTester tester, int item) => tester
      .widget<AnimatedOpacity>(
        find.descendant(
          of: find.widgetWithText(TileSelectionOverlay<int>, 'tile $item'),
          matching: find.byType(AnimatedOpacity),
        ),
      )
      .opacity;

  Widget layout(List<Item> items) => MaterialApp(
    home: SelectionLayout<Item>(
      items: items,
      keyOf: (item) => item.id,
      child: Builder(
        builder: (context) {
          selection = SelectionLayout.of<Item>(context);
          return const SizedBox();
        },
      ),
    ),
  );

  testWidgets('a hold selects a tile and marks it', (tester) async {
    await pumpGrid(tester);

    await tester.longPress(find.text('tile 1'));
    await tester.pumpAndSettle();

    expect(data.selections, {1});
    expect(badge(1), findsOneWidget);
    expect(shown(tester, 1), 1);
    expect(shown(tester, 0), 0);
  });

  testWidgets('while selecting, a tap toggles a tile', (tester) async {
    await pumpGrid(tester);
    await tester.longPress(find.text('tile 1'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('tile 2'));
    await tester.pump();
    await tester.tap(find.text('tile 1'));
    await tester.pump();

    expect(data.selections, {2});
  });

  testWidgets('a hold dragged across tiles selects each tile it passes', (
    tester,
  ) async {
    await pumpGrid(tester);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('tile 0')),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await gesture.moveTo(tester.getCenter(find.text('tile 1')));
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.text('tile 4')));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(data.selections, {0, 1, 4});
  });

  testWidgets('a hold dragged from a selected tile deselects what it passes', (
    tester,
  ) async {
    await pumpGrid(tester);
    data.onChanged({0, 1, 2});
    await tester.pump();

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('tile 0')),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await gesture.moveTo(tester.getCenter(find.text('tile 1')));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(data.selections, {2});
  });

  testWidgets('keeps an item selected when its updated version replaces it', (
    tester,
  ) async {
    await tester.pumpWidget(layout([(id: 1, version: 1), (id: 2, version: 1)]));
    selection.select((id: 1, version: 1));
    await tester.pump();

    await tester.pumpWidget(layout([(id: 1, version: 2), (id: 2, version: 1)]));

    expect(selection.selections, {(id: 1, version: 2)});
  });

  testWidgets('keeps one selection for an item listed twice', (tester) async {
    await tester.pumpWidget(layout([(id: 1, version: 1)]));
    selection.select((id: 1, version: 1));
    await tester.pump();

    await tester.pumpWidget(
      layout([(id: 1, version: 2), (id: 2, version: 1), (id: 1, version: 3)]),
    );

    expect(selection.selections, {(id: 1, version: 2)});
  });
}
