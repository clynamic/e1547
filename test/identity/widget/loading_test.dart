import 'package:drift/native.dart';
import 'package:e1547/app/app.dart';
import 'package:e1547/identity/identity.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the login status wraps on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final AppDatabase sqlite = AppDatabase(NativeDatabase.memory());
    addTearDown(sqlite.close);
    final IdentityClient identities = IdentityClient(database: sqlite);
    addTearDown(identities.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<IdentityClient>.value(
        value: identities,
        child: const MaterialApp(
          home: LoginLoadingDialog(
            identity: null,
            host: 'https://e621.net',
            username: 'tester_with_a_long_name',
            apikey: null,
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
