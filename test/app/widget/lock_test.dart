import 'package:e1547/app/app.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';
import 'package:notified_preferences/notified_preferences.dart';

import '../../_support/harness.dart';

class FakeLocalAuth extends LocalAuthPlatform {
  FakeLocalAuth({required this.enrolled, this.failure});

  final List<BiometricType> enrolled;
  LocalAuthExceptionCode? failure;
  final List<({bool biometricOnly, String? cancel})> asked = [];

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    asked.add((
      biometricOnly: options.biometricOnly,
      cancel: authMessages
          .whereType<AndroidAuthMessages>()
          .firstOrNull
          ?.cancelButton,
    ));
    if (failure case final code?) throw LocalAuthException(code: code);
    return true;
  }

  @override
  Future<bool> deviceSupportsBiometrics() async => enrolled.isNotEmpty;

  @override
  Future<List<BiometricType>> getEnrolledBiometrics() async => enrolled;

  @override
  Future<bool> isDeviceSupported() async => true;

  @override
  Future<bool> stopAuthentication() async => true;
}

void main() {
  setUpAll(initializeTestApp);

  late Settings settings;
  late FakeLocalAuth auth;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = await Settings.getInstance();
    auth = FakeLocalAuth(enrolled: [BiometricType.fingerprint]);
    LocalAuthPlatform.instance = auth;
  });

  Future<void> show(
    WidgetTester tester, {
    Duration relockAfter = const Duration(hours: 1),
  }) async {
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: MaterialApp(
          home: LockScreen(
            relockAfter: relockAfter,
            child: const Text('inside'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String pin) async {
    for (final String digit in pin.split('')) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Finder inside() => find.text('inside').hitTestable();

  testWidgets('a wrong PIN shows a warning and the right one opens the app', (
    tester,
  ) async {
    settings.appPin.value = '1234';
    await show(tester);

    await type(tester, '1111');

    expect(find.text('Wrong PIN. Try again.'), findsOneWidget);
    expect(inside(), findsNothing);

    await type(tester, '1234');

    expect(inside(), findsOneWidget);
  });

  testWidgets(
    'a PIN typed on a keyboard opens the app, with Backspace removing a digit',
    (tester) async {
      settings.appPin.value = '1234';
      await show(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit9);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad3);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad4);
      await tester.pumpAndSettle();

      expect(inside(), findsOneWidget);
    },
  );

  testWidgets('a wide window has the title beside the keys, which keep their '
      'width', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    settings.appPin.value = '1234';
    await show(tester);

    final Rect title = tester.getRect(find.text('Enter your PIN'));
    final Rect one = tester.getRect(find.text('1'));
    final Rect three = tester.getRect(find.text('3'));
    expect(title.right, lessThan(one.left));
    expect(three.right - one.left, lessThan(400));
  });

  testWidgets('a tall window has the title above the keys', (tester) async {
    tester.view.physicalSize = const Size(500, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    settings.appPin.value = '1234';
    await show(tester);

    final Rect title = tester.getRect(find.text('Enter your PIN'));
    final Rect one = tester.getRect(find.text('1'));
    expect(title.bottom, lessThan(one.top));
    expect(title.center.dx, closeTo(250, 1));
  });

  testWidgets(
    'a short wide screen has the title beside the keys and every key on it',
    (tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      settings.appPin.value = '1234';
      await show(tester);

      final Rect title = tester.getRect(find.text('Enter your PIN'));
      final Rect one = tester.getRect(find.text('1'));
      final Rect zero = tester.getRect(find.text('0'));
      expect(title.right, lessThan(one.left));
      expect(one.top, greaterThanOrEqualTo(0));
      expect(zero.bottom, lessThanOrEqualTo(360));

      await type(tester, '1234');

      expect(inside(), findsOneWidget);
    },
  );

  testWidgets('the pad shrinks to fit a screen too small for either layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 380);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    settings.appPin.value = '1234';
    await show(tester);

    final Rect title = tester.getRect(find.text('Enter your PIN'));
    final Rect zero = tester.getRect(find.text('0'));
    expect(title.top, greaterThanOrEqualTo(0));
    expect(title.bottom, lessThan(tester.getRect(find.text('1')).top));
    expect(zero.bottom, lessThanOrEqualTo(380));

    await type(tester, '1234');

    expect(inside(), findsOneWidget);
  });

  testWidgets('Escape closes the PIN chooser with nothing chosen', (
    tester,
  ) async {
    String? chosen = 'unset';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => chosen = await choosePin(context),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Create a PIN'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(chosen, isNull);
    expect(find.text('go').hitTestable(), findsOneWidget);
  });

  testWidgets(
    'a canceled fingerprint falls back to the PIN pad, whose fingerprint key prompts again',
    (tester) async {
      settings.appPin.value = '1234';
      settings.biometricAuth.value = true;
      auth.failure = LocalAuthExceptionCode.userCanceled;
      await show(tester);

      expect(auth.asked, [(biometricOnly: true, cancel: 'Use PIN')]);
      expect(find.text('Enter your PIN'), findsOneWidget);

      auth.failure = null;
      await tester.tap(find.bySemanticsLabel('Fingerprint'));
      await tester.pumpAndSettle();

      expect(auth.asked, hasLength(2));
      expect(inside(), findsOneWidget);
    },
  );

  testWidgets('a canceled fingerprint lock shows Unlock', (tester) async {
    settings.biometricAuth.value = true;
    auth.failure = LocalAuthExceptionCode.userCanceled;
    await show(tester);

    expect(auth.asked.single.cancel, 'Cancel');
    expect(find.text('Unlock'), findsOneWidget);
    expect(inside(), findsNothing);

    auth.failure = null;
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();

    expect(inside(), findsOneWidget);
  });

  testWidgets('offers the phone screen lock after too many tries', (
    tester,
  ) async {
    settings.biometricAuth.value = true;
    auth.failure = LocalAuthExceptionCode.temporaryLockout;
    await show(tester);

    expect(
      find.text('Too many attempts. Try again in 30 seconds.'),
      findsOneWidget,
    );

    auth.failure = null;
    await tester.tap(find.text('Use screen lock'));
    await tester.pumpAndSettle();

    expect(auth.asked.last.biometricOnly, isFalse);
    expect(inside(), findsOneWidget);
  });

  Future<void> away(
    WidgetTester tester,
    Duration gone, {
    bool detached = false,
  }) async {
    for (final AppLifecycleState state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      if (detached) AppLifecycleState.detached,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(gone);
    for (final AppLifecycleState state in [
      if (!detached) ...[AppLifecycleState.hidden, AppLifecycleState.inactive],
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('the app locks again after being away for the relock time', (
    tester,
  ) async {
    settings.appPin.value = '1234';
    await show(tester, relockAfter: const Duration(minutes: 1));
    await type(tester, '1234');
    expect(inside(), findsOneWidget);

    await away(tester, const Duration(minutes: 1));

    expect(inside(), findsNothing);
    expect(find.text('Enter your PIN'), findsOneWidget);

    await type(tester, '1234');
    await away(tester, const Duration(minutes: 1), detached: true);

    expect(inside(), findsNothing);
    expect(find.text('Enter your PIN'), findsOneWidget);
  });

  testWidgets('the app stays open after less than the relock time away', (
    tester,
  ) async {
    settings.appPin.value = '1234';
    await show(tester, relockAfter: const Duration(minutes: 1));
    await type(tester, '1234');

    await away(tester, const Duration(seconds: 59));

    expect(inside(), findsOneWidget);

    await away(tester, const Duration(seconds: 59), detached: true);

    expect(inside(), findsOneWidget);
  });

  testWidgets(
    'choosing a PIN takes two entries and starts over on a mismatch',
    (tester) async {
      String? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => chosen = await choosePin(context),
              child: const Text('go'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(find.text('Create a PIN'), findsOneWidget);
      await type(tester, '1234');
      expect(find.text('Confirm your PIN'), findsOneWidget);
      await type(tester, '5678');

      expect(find.text('The two did not match'), findsOneWidget);
      expect(find.text('Create a PIN'), findsOneWidget);

      await type(tester, '2468');
      await type(tester, '2468');

      expect(chosen, '2468');
    },
  );

  testWidgets('offers the screen lock for an unreadable fingerprint', (
    tester,
  ) async {
    settings.biometricAuth.value = true;
    auth.failure = LocalAuthExceptionCode.noBiometricsEnrolled;
    await show(tester);

    expect(
      find.text(
        'Your fingerprint is not available. Use your screen lock instead.',
      ),
      findsOneWidget,
    );
    expect(find.text('Use screen lock'), findsOneWidget);
  });

  testWidgets('offers the screen lock after a long fingerprint lockout', (
    tester,
  ) async {
    settings.biometricAuth.value = true;
    auth.failure = LocalAuthExceptionCode.biometricLockout;
    await show(tester);

    expect(
      find.text('Too many attempts. Use your screen lock instead.'),
      findsOneWidget,
    );
    expect(find.text('Use screen lock'), findsOneWidget);
  });
}
