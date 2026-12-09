import 'package:flutter_test/flutter_test.dart';
import 'package:infoeco_client/core/utils/firebase_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FirebaseHelper safe access tests', () {
    test('isInitialized returns false when Firebase is not initialized', () {
      expect(FirebaseHelper.isInitialized, isFalse);
    });

    test('auth returns null safely when Firebase is not initialized', () {
      expect(FirebaseHelper.auth, isNull);
    });

    test('currentUser returns null safely when Firebase is not initialized',
        () {
      expect(FirebaseHelper.currentUser, isNull);
    });

    test(
        'getIdTokenSafely returns null safely when Firebase is not initialized without throwing core/no-app',
        () async {
      final token = await FirebaseHelper.getIdTokenSafely();
      expect(token, isNull);
    });
  });
}
