import 'package:flutter_test/flutter_test.dart';
import 'package:infoeco_client/features/auth/data/datasources/auth_firebase_datasource.dart';

void main() {
  group('AuthFirebaseDatasource without initialized Firebase', () {
    late AuthFirebaseDatasource datasource;

    setUp(() {
      datasource = AuthFirebaseDatasource();
    });

    test('allows the documented debug SMS flow and accepts only its test code',
        () async {
      String? verificationId;
      String? verificationError;

      await datasource.verifyPhoneNumber(
        phoneNumber: '+5554999999999',
        onCodeSent: (value) => verificationId = value,
        onVerificationFailed: (value) => verificationError = value,
      );

      expect(verificationError, isNull);
      expect(verificationId, 'verificationId_debug_123456');
      await datasource.verifyOtp(
        verificationId: verificationId!,
        smsCode: '123456',
      );
      await expectLater(
        datasource.verifyOtp(
          verificationId: verificationId!,
          smsCode: '000000',
        ),
        throwsA(isA<Exception>()),
      );
    });

    test('does not simulate custom-token login when Firebase is unavailable',
        () async {
      await expectLater(
        datasource.signInWithCustomToken('custom-token'),
        throwsA(isA<StateError>()),
      );
    });

    test('does not simulate password reset when Firebase is unavailable',
        () async {
      await expectLater(
        datasource.sendPasswordResetEmail('person@example.com'),
        throwsA(isA<StateError>()),
      );
    });

    test('does not require a phone account to create email credentials',
        () async {
      await expectLater(
        datasource.linkEmailAndPassword(
          email: 'person@example.com',
          password: 'secret',
        ),
        throwsA(isA<StateError>()),
      );
    });
  });
}
