import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (context) => SizedBox(
                height: 400,
                child: SheetScroll(
                  child: ListView(
                    children: [
                      for (int i = 0; i < 40; i++)
                        SizedBox(height: 48, child: Text('line $i')),
                    ],
                  ),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a long drag down from the top of its list closes the sheet', (
    tester,
  ) async {
    await open(tester);

    await tester.timedDrag(
      find.text('line 2'),
      const Offset(0, 300),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(find.text('line 2'), findsNothing);
  });

  testWidgets('a short drag down from the top springs the sheet back', (
    tester,
  ) async {
    await open(tester);
    final double top = tester.getTopLeft(find.text('line 0')).dy;

    await tester.timedDrag(
      find.text('line 2'),
      const Offset(0, 60),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('line 0')).dy, top);
  });

  testWidgets('a scrolled list scrolls back before the sheet moves', (
    tester,
  ) async {
    await open(tester);
    await tester.drag(find.text('line 4'), const Offset(0, -200));
    await tester.pumpAndSettle();
    final double before = tester.getTopLeft(find.text('line 8')).dy;

    await tester.timedDrag(
      find.text('line 8'),
      const Offset(0, 120),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('line 8')).dy - before,
      greaterThan(100),
    );
  });

  testWidgets('a drag that starts below the top stops there, sheet open', (
    tester,
  ) async {
    await open(tester);
    final double top = tester.getTopLeft(find.text('line 0')).dy;
    await tester.drag(find.text('line 4'), const Offset(0, -200));
    await tester.pumpAndSettle();

    await tester.timedDrag(
      find.text('line 8'),
      const Offset(0, 500),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('line 0')).dy, top);
  });
}
