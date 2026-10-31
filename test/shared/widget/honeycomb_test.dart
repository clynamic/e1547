import 'dart:ui' as ui;

import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the honeycomb is drawn once and reused until its size changes', (
    tester,
  ) async {
    final ValueNotifier<double> height = ValueNotifier(200);
    final ValueNotifier<int> rebuilds = ValueNotifier(0);
    addTearDown(height.dispose);
    addTearDown(rebuilds.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ListenableBuilder(
          listenable: Listenable.merge([height, rebuilds]),
          builder: (context, child) => Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              height: height.value,
              child: Honeycomb(
                key: const Key('comb'),
                patches: const [
                  (center: Alignment.center, radius: 60, strength: 1),
                ],
                child: Text('${rebuilds.value}'),
              ),
            ),
          ),
        ),
      ),
    );
    ui.Image? image() => tester.widget<RawImage>(find.byType(RawImage)).image;
    final ui.Image? first = image();
    expect(first, isNotNull);

    rebuilds.value++;
    await tester.pump();

    expect(find.text('1'), findsOneWidget);
    expect(image(), same(first));

    height.value = 250;
    await tester.pump();

    expect(image(), isNot(same(first)));
  });
}
