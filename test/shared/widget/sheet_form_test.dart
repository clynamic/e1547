import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('form chips are as wide as their words, side by side', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: FormSection(
              label: 'Order',
              child: FormChips<String>(
                values: const ['Name', 'Newest', 'Most posts'],
                label: (value) => value,
                selected: 'Name',
                onPick: (_) {},
              ),
            ),
          ),
        ),
      ),
    );

    final Rect name = tester.getRect(
      find
          .ancestor(of: find.text('Name'), matching: find.byType(Material))
          .first,
    );
    final Rect newest = tester.getRect(
      find
          .ancestor(of: find.text('Newest'), matching: find.byType(Material))
          .first,
    );
    expect(newest.top, name.top);
    expect(name.width, lessThan(200));
  });
}
