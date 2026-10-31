import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';
import 'package:notified_preferences/notified_preferences.dart';

import '../../_support/harness.dart';

class FakeLocalAuth extends LocalAuthPlatform {
  FakeLocalAuth({required this.enrolled});

  final List<BiometricType> enrolled;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async => true;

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
  late Settings settings;

  setUpAll(initializeTestApp);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = await Settings.getInstance();
    LocalAuthPlatform.instance = FakeLocalAuth(
      enrolled: [BiometricType.fingerprint],
    );
  });

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: const MaterialApp(home: PrivacySettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('the title line says what opens the app', () {
    expect(lockWords(null), 'Anyone with your phone can open the app');
    expect(lockWords(UnlockMethod.pin), 'The app asks for your PIN');
    expect(lockWords(UnlockMethod.fingerprint), 'Opens with your fingerprint');
    expect(
      lockWords(UnlockMethod.both),
      'The app asks for your fingerprint or PIN',
    );
  });

  test('a PIN and a fingerprint together unlock with both', () {
    expect(unlockMethodOf(pin: true, biometric: true), UnlockMethod.both);
    expect(unlockMethodOf(pin: true, biometric: false), UnlockMethod.pin);
    expect(
      unlockMethodOf(pin: false, biometric: true),
      UnlockMethod.fingerprint,
    );
    expect(unlockMethodOf(pin: false, biometric: false), isNull);
  });

  testWidgets('picking fingerprint drops the PIN once the finger is taken', (
    tester,
  ) async {
    settings.appPin.value = '1234';
    await show(tester);

    await tester.tap(find.text('Fingerprint'));
    await tester.pumpAndSettle();

    expect(settings.appPin.value, isNull);
    expect(settings.biometricAuth.value, isTrue);
    expect(find.text('Opens with your fingerprint'), findsOneWidget);
  });

  testWidgets('Change PIN shows while a PIN unlocks the app', (tester) async {
    settings.appPin.value = '1234';
    await show(tester);
    expect(find.text('Change PIN'), findsOneWidget);

    settings.appPin.value = null;
    settings.biometricAuth.value = true;
    await tester.pump();

    expect(find.text('Change PIN'), findsNothing);
  });

  testWidgets('a phone without fingerprints offers no choice of unlock', (
    tester,
  ) async {
    LocalAuthPlatform.instance = FakeLocalAuth(enrolled: const []);
    settings.appPin.value = '1234';
    await show(tester);

    expect(find.text('Unlock with'), findsNothing);
    expect(find.text('Change PIN'), findsOneWidget);
  });

  testWidgets('turning the lock off forgets the PIN and the fingerprint', (
    tester,
  ) async {
    settings.appPin.value = '1234';
    settings.biometricAuth.value = true;
    await show(tester);

    await tester.tap(find.text('App lock'));
    await tester.pumpAndSettle();

    expect(settings.appPin.value, isNull);
    expect(settings.biometricAuth.value, isFalse);
    expect(find.text('Opens without a PIN'), findsOneWidget);
  });
}
