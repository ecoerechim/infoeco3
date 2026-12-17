import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TokenStorage tests', () {
    late TokenStorage tokenStorage;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      tokenStorage = TokenStorage();
    });

    test('saveToken and getToken work properly', () async {
      await tokenStorage.saveToken('session_token_123');
      final token = await tokenStorage.getToken();
      expect(token, 'session_token_123');
    });

    test('clear removes access token', () async {
      await tokenStorage.saveToken('session_token_123');
      await tokenStorage.clear();
      final token = await tokenStorage.getToken();
      expect(token, isNull);
    });

    test('isTokenValid identifies present session token', () async {
      expect(await tokenStorage.isTokenValid(), isFalse);
      await tokenStorage.saveToken('session_token_123');
      expect(await tokenStorage.isTokenValid(), isTrue);
    });

    test('getValidToken returns stored session token', () async {
      await tokenStorage.saveToken('session_token_123');
      final retrievedToken = await tokenStorage.getValidToken();

      expect(retrievedToken, 'session_token_123');
    });
  });
}
