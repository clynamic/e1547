import 'package:e1547/post/post.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';
import '../../_support/pools.dart';

void main() {
  setUpAll(initializeTestApp);

  late TestEnvironment env;

  setUp(() async {
    env = await TestEnvironment.start();
    env.fake.state.tags.addAll([
      for (final (int index, String name) in ['riolu', 'rioichi'].indexed)
        {
          'id': index + 1,
          'name': name,
          'post_count': 100 - index,
          'category': 4,
        },
    ]);
  });

  tearDown(() => env.dispose());

  displayTest('tag suggestions stay while the next ones load', (tester) async {
    final ValueNotifier<String> typed = ValueNotifier('rio');
    addTearDown(typed.dispose);
    await tester.runAsync(
      () => tester.pumpWidget(
        env.app(
          Scaffold(
            body: ValueListenableBuilder<String>(
              valueListenable: typed,
              builder: (context, value, child) =>
                  PostSearchSuggestions(typed: value, onPick: (_) {}),
            ),
          ),
        ),
      ),
    );
    await env.settle(tester);
    expect(find.text('riolu', findRichText: true), findsOneWidget);

    typed.value = 'riol';
    await tester.pump();

    expect(find.text('riolu', findRichText: true), findsOneWidget);

    await env.settle(tester);

    expect(find.text('riolu', findRichText: true), findsOneWidget);
    expect(find.text('rioichi', findRichText: true), findsNothing);
  });

  displayTest('pool suggestions stay while the next ones load', (tester) async {
    env.fake.state.pools.addAll([
      poolJson(40, 'river_story'),
      poolJson(41, 'river_sketches'),
    ]);
    final ValueNotifier<String> typed = ValueNotifier('pool:river');
    addTearDown(typed.dispose);
    await tester.runAsync(
      () => tester.pumpWidget(
        env.app(
          Scaffold(
            body: ValueListenableBuilder<String>(
              valueListenable: typed,
              builder: (context, value, child) =>
                  PostSearchSuggestions(typed: value, onPick: (_) {}),
            ),
          ),
        ),
      ),
    );
    await env.settle(tester);
    expect(
      find.text('pool:river sketches', findRichText: true),
      findsOneWidget,
    );

    typed.value = 'pool:river_st';
    await tester.pump();

    expect(
      find.text('pool:river sketches', findRichText: true),
      findsOneWidget,
    );

    await env.settle(tester);

    expect(find.text('pool:river story', findRichText: true), findsOneWidget);
    expect(find.text('pool:river sketches', findRichText: true), findsNothing);
  });
}
