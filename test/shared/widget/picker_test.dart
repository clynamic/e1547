import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpPicker(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: PickerScaffold(
        header: (picking, onToggle) => TextButton(
          onPressed: onToggle,
          child: Text(picking ? 'header open' : 'header closed'),
        ),
        picker: (picking, onPicked) => picking
            ? TextButton(onPressed: onPicked, child: const Text('pick'))
            : const SizedBox.shrink(),
        body: (top, picking) => CustomScrollView(
          slivers: [
            ...top(null),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 400,
                child: Text(picking ? 'body dimmed' : 'body'),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  testWidgets('the header opens the picker and a pick closes it', (
    tester,
  ) async {
    await pumpPicker(tester);

    await tester.tap(find.text('header closed'));
    await tester.pump();
    expect(find.text('header open'), findsOneWidget);
    expect(find.text('body dimmed'), findsOneWidget);

    await tester.tap(find.text('pick'));
    await tester.pump();
    expect(find.text('header closed'), findsOneWidget);
    expect(find.text('body'), findsOneWidget);
  });

  testWidgets('a tap on the body closes an open picker', (tester) async {
    await pumpPicker(tester);
    await tester.tap(find.text('header closed'));
    await tester.pump();

    await tester.tap(find.text('body dimmed'));
    await tester.pump();

    expect(find.text('header closed'), findsOneWidget);
    expect(find.text('pick'), findsNothing);
  });
}
