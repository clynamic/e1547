import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';

void main() {
  setUpAll(initializeTestApp);

  late TestEnvironment env;

  setUp(() async {
    env = await TestEnvironment.start();
    env.fake.state.users.addAll([
      {'id': 990102, 'name': 'testreader', 'avatar_id': null},
      {'id': 990103, 'name': 'archivist', 'avatar_id': null},
    ]);
  });

  tearDown(() => env.dispose());

  displayTest('a user field suggests people from the third letter and takes '
      'the one picked', (tester) async {
    final List<String?> picked = [];
    String? value;
    await tester.pumpWidget(
      env.app(
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => UserNameField(
              value: value,
              hint: 'Anyone',
              onChanged: (next) => setState(() {
                value = next;
                picked.add(next);
              }),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'te');
    await env.settle(tester);
    expect(find.text('testreader', findRichText: true), findsNothing);

    await tester.enterText(find.byType(TextField), 'tes');
    await env.settle(tester);
    await tester.tap(find.text('testreader', findRichText: true));
    await env.settle(tester);

    expect(picked.last, 'testreader');
    expect(find.text('archivist', findRichText: true), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'testreader',
    );
  });

  displayTest('a picked person shows as their avatar and name, and a tap '
      'edits the name', (tester) async {
    String? value;
    await tester.pumpWidget(
      env.app(
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => UserNameField(
              value: value,
              hint: 'Anyone',
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'tes');
    await env.settle(tester);
    await tester.tap(find.text('testreader', findRichText: true));
    await env.settle(tester);

    final Finder chip = find.byType(UserNameChip);
    expect(
      tester
          .widget<UserAvatar>(
            find.descendant(of: chip, matching: find.byType(UserAvatar)),
          )
          .userId,
      990102,
    );
    expect(
      env.fake.requests.where((e) => e.path == '/users/testreader.json'),
      isEmpty,
    );

    await tester.tap(chip);
    await env.settle(tester);

    expect(chip, findsNothing);
    final TextEditingController text = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    expect(text.selection.textInside(text.text), 'testreader');
  });

  displayTest('a field that opens with a name looks the person up for their '
      'avatar', (tester) async {
    await tester.pumpWidget(
      env.app(
        Scaffold(
          body: UserNameField(
            value: 'user_34',
            hint: 'Anyone',
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await env.settle(tester);

    expect(
      tester
          .widget<UserAvatar>(
            find.descendant(
              of: find.byType(UserNameChip),
              matching: find.byType(UserAvatar),
            ),
          )
          .userId,
      3044,
    );
  });
}
