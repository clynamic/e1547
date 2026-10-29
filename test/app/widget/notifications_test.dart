import 'dart:convert';

import 'package:e1547/app/app.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/identity/identity.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';

void main() {
  setUpAll(initializeTestApp);

  late TestEnvironment env;
  late IdentityClient identities;
  late Identity other;
  late ValueNotifier<Client> client;

  setUp(() async {
    env = await TestEnvironment.start();
    identities = IdentityClient(database: env.sqlite);
    other = await identities.add(
      IdentityRequest(host: env.fake.url, username: 'tester'),
    );
    await identities.activate(other.id);
    client = ValueNotifier(env.client);
  });

  tearDown(() async {
    client.dispose();
    identities.dispose();
    await env.dispose();
  });

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      ShellProvider(
        child: ChangeNotifierProvider<IdentityClient>.value(
          value: identities,
          child: ValueListenableBuilder<Client>(
            valueListenable: client,
            builder: (context, value, _) => MultiProvider(
              providers: [
                Provider<Client>.value(value: value),
                Provider<Settings>.value(value: env.settings),
              ],
              child: MaterialApp(
                home: Builder(
                  builder: (context) => Navigator(
                    key: context.read<ShellController>().navigatorOf(
                      ShellTab.library,
                    ),
                    onGenerateRoute: (settings) => MaterialPageRoute(
                      builder: (context) => const Text('home'),
                    ),
                  ),
                ),
                builder: (context, child) => NotificationHandler(
                  child: NotificationOpener(child: child!),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, int identity) async {
    await tester.runAsync(
      () => tester
          .state<NotificationHandlerState>(find.byType(NotificationHandler))
          .handle(
            NotificationResponse(
              notificationResponseType:
                  NotificationResponseType.selectedNotification,
              payload: json.encode(
                NotificationPayload(identity: identity, type: 'follow'),
              ),
            ),
          ),
    );
    await env.settle(tester, animating: true);
  }

  displayTest('opens the subscriptions of the account a notification is for', (
    tester,
  ) async {
    await show(tester);

    await tap(tester, env.client.identity.id);

    expect(identities.identity.id, env.client.identity.id);
    expect(find.byType(FollowsSubscriptionsPage), findsOneWidget);
  });

  displayTest(
    'keeps the active account for a notification of a removed account',
    (tester) async {
      await show(tester);

      await tap(tester, other.id + 1);

      expect(identities.identity.id, other.id);
      expect(find.text('home'), findsOneWidget);
    },
  );

  displayTest('schedules no frames while a notification account loads', (
    tester,
  ) async {
    client.value = Client(
      identity: other,
      traits: env.traits,
      storage: env.client.storage,
    );
    await show(tester);

    await tap(tester, env.client.identity.id);

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.text('home'), findsOneWidget);

    client.value = env.client;
    await env.settle(tester, animating: true);

    expect(find.byType(FollowsSubscriptionsPage), findsOneWidget);
  });
}
