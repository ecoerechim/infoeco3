import 'package:flutter_test/flutter_test.dart';
import 'package:infoeco_client/core/utils/firebase_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FirebaseHelper safe access tests', () {
    test('isInitialized returns false when Firebase is not initialized', () {
      expect(FirebaseHelper.isInitialized, isFalse);
    });

    test(
        'initializeFirebaseSafely returns false safely when Firebase is not initialized',
        () async {
      final initialized = await FirebaseHelper.initializeFirebaseSafely();
      expect(initialized, isFalse);
    });

    test(
        'getIdTokenSafely returns null safely when Firebase is not initialized without throwing core/no-app',
        () async {
      final token = await FirebaseHelper.getIdTokenSafely();
      expect(token, isNull);
    });
  });
}
