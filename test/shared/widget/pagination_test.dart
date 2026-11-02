import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> show(WidgetTester tester, PagingState<int, int> state) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(padding: const EdgeInsets.only(bottom: 120)),
                child: CustomScrollView(
                  slivers: [
                    PagedSliverList<int, int>(
                      state: state,
                      fetchNextPage: () {},
                      builderDelegate: defaultPagedChildBuilderDelegate(
                        itemBuilder: (context, item, index) => Text('$item'),
                        onEmpty: const Text('No sets'),
                        onError: const Text('Failed to load sets'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  testWidgets('an empty list centres its words above the bars over the '
      'bottom of the page', (tester) async {
    await show(
      tester,
      PagingState<int, int>(
        pages: const [[]],
        keys: const [1],
        hasNextPage: false,
      ),
    );

    expect(
      tester.getCenter(find.text('No sets')).dy,
      (tester.getSize(find.byType(Scaffold)).height - 120) / 2,
    );
  });

  testWidgets('a failed list centres its message above the bars over the '
      'bottom of the page', (tester) async {
    await show(tester, PagingState<int, int>(error: Exception()));

    final Rect message = tester.getRect(find.byType(IconMessage));
    expect(
      message.center.dy,
      (tester.getSize(find.byType(Scaffold)).height - 120) / 2,
    );
  });
}
