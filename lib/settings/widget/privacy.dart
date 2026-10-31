import 'dart:io';

import 'package:e1547/app/app.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sub/flutter_sub.dart';
import 'package:local_auth/local_auth.dart';

enum UnlockMethod { pin, fingerprint, both }

UnlockMethod? unlockMethodOf({required bool pin, required bool biometric}) =>
    switch ((pin, biometric)) {
      (true, true) => UnlockMethod.both,
      (true, false) => UnlockMethod.pin,
      (false, true) => UnlockMethod.fingerprint,
      (false, false) => null,
    };

String lockWords(UnlockMethod? method) => switch (method) {
  null => 'Anyone with your phone can open the app',
  UnlockMethod.pin => 'The app asks for your PIN',
  UnlockMethod.fingerprint => 'Opens with your fingerprint',
  UnlockMethod.both => 'The app asks for your fingerprint or PIN',
};

class PrivacySettingsPage extends StatelessWidget {
  const PrivacySettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final Settings settings = context.watch<Settings>();
    Future<bool> pin() async {
      if (settings.appPin.value != null) return true;
      final String? chosen = await choosePin(context);
      if (chosen == null) return false;
      settings.appPin.value = chosen;
      return true;
    }

    Future<void> pick(UnlockMethod method) async {
      switch (method) {
        case UnlockMethod.pin:
          if (await pin()) settings.biometricAuth.value = false;
        case UnlockMethod.both:
          if (await pin()) settings.biometricAuth.value = true;
        case UnlockMethod.fingerprint:
          final ScaffoldMessengerState messenger = ScaffoldMessenger.of(
            context,
          );
          final FingerprintOutcome outcome = await askFingerprint();
          if (outcome == FingerprintOutcome.unlocked) {
            settings.appPin.value = null;
            settings.biometricAuth.value = true;
          } else if (outcome.words case final String words) {
            messenger.showSnackBar(SnackBar(content: Text(words)));
          }
      }
    }

    return Scaffold(
      body: SubFuture<bool>(
        create: () => LocalAuthentication().getAvailableBiometrics().then(
          (value) => value.isNotEmpty,
        ),
        builder: (context, biometrics) => ListenableBuilder(
          listenable: Listenable.merge([
            settings.secureDisplay,
            settings.incognitoKeyboard,
            settings.appPin,
            settings.biometricAuth,
          ]),
          builder: (context, child) {
            final UnlockMethod? method = unlockMethodOf(
              pin: settings.appPin.value != null,
              biometric: settings.biometricAuth.value,
            );
            return LargeTitleScrollView(
              title: 'Privacy and security',
              subtitle: Text(lockWords(method)),
              slivers: [
                SliverBottomInsetPadding(
                  sliver: SliverList.list(
                    children: [
                      if (PlatformCapabilities.hasSecureDisplay)
                        SwitchRow(
                          title: 'Hide from recent apps',
                          subtitle: settings.secureDisplay.value
                              ? 'The app stays out of the app switcher '
                                    'and screenshots'
                              : 'The app shows in the app switcher '
                                    'and in screenshots',
                          value: settings.secureDisplay.value,
                          onChanged: (value) =>
                              settings.secureDisplay.value = value,
                        ),
                      if (Platform.isAndroid)
                        SwitchRow(
                          title: 'Private keyboard',
                          subtitle: settings.incognitoKeyboard.value
                              ? 'The keyboard does not learn what you type'
                              : 'The keyboard may learn what you type',
                          value: settings.incognitoKeyboard.value,
                          onChanged: (value) =>
                              settings.incognitoKeyboard.value = value,
                        ),
                      SwitchRow(
                        title: 'App lock',
                        subtitle: method == null
                            ? 'Opens without a PIN'
                            : 'Asks each time the app opens',
                        value: method != null,
                        onChanged: (value) async {
                          if (value) {
                            if (await pin()) {
                              settings.biometricAuth.value = false;
                            }
                          } else {
                            settings.appPin.value = null;
                            settings.biometricAuth.value = false;
                          }
                        },
                      ),
                      if (method != null && (biometrics.data ?? false))
                        ChoiceRow<UnlockMethod>(
                          title: 'Unlock with',
                          values: UnlockMethod.values,
                          label: (value) => switch (value) {
                            UnlockMethod.pin => 'PIN',
                            UnlockMethod.fingerprint => 'Fingerprint',
                            UnlockMethod.both => 'Both',
                          },
                          selected: method,
                          onPick: pick,
                        ),
                      if (settings.appPin.value != null)
                        LinkRow(
                          title: const Text('Change PIN'),
                          chevron: true,
                          onTap: () async {
                            final String? chosen = await choosePin(context);
                            if (chosen != null) settings.appPin.value = chosen;
                          },
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
