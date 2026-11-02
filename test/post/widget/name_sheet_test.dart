import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('suggestions keep the last results while the next ones load', (
    tester,
  ) async {
    Widget shown(List<String>? value) => Directionality(
      textDirection: TextDirection.ltr,
      child: LastValue<List<String>>(
        value: value,
        builder: (context, value) => Text((value ?? const []).join(',')),
      ),
    );

    await tester.pumpWidget(shown(const ['river']));
    await tester.pumpWidget(shown(null));
    expect(find.text('river'), findsOneWidget);

    await tester.pumpWidget(shown(const ['rivers', 'riverside']));
    expect(find.text('rivers,riverside'), findsOneWidget);
  });

  testWidgets('many suggestions scroll above the field, which stays in view', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSheet<void>(
              context,
              floating: true,
              builder: (context) => NameSearchSheet<int>(
                params: 0,
                name: null,
                hint: (_) => 'Pool name',
                suggestions: (params, typed) => Column(
                  children: [
                    for (int i = 0; i < 30; i++)
                      SizedBox(height: 52, child: Text('suggestion $i')),
                  ],
                ),
                onSubmit: (params, name) {},
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'river');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    final double screen =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(tester.getBottomLeft(find.byType(TextField)).dy, lessThan(screen));
    expect(find.text('suggestion 29').hitTestable(), findsOneWidget);

    for (int i = 0; i < 4; i++) {
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
    }
    await tester.pumpAndSettle();
    expect(find.text('suggestion 0').hitTestable(), findsOneWidget);
    expect(tester.getBottomLeft(find.byType(TextField)).dy, lessThan(screen));
  });
}
