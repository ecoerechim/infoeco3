import 'package:flutter_test/flutter_test.dart';
import 'package:infoeco_client/features/auth/data/datasources/auth_firebase_datasource.dart';

void main() {
  group('AuthFirebaseDatasource without initialized Firebase', () {
    late AuthFirebaseDatasource datasource;

    setUp(() {
      datasource = AuthFirebaseDatasource();
    });

    test('throws StateError when attempting phone verification without Firebase',
        () async {
      await expectLater(
        datasource.verifyPhoneNumber(
          phoneNumber: '+5554999999999',
          onCodeSent: (_) {},
          onVerificationFailed: (_) {},
        ),
        throwsA(isA<StateError>()),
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
