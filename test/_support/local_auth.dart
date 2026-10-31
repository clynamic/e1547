import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';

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
