import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:infoeco_client/core/network/authenticated_api_client.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sessionToken = 'session_token_prefeitura_123';

  group('AuthenticatedApiClient tests', () {
    late TokenStorage tokenStorage;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      tokenStorage = TokenStorage();
    });

    test('Throws 401 ApiException if token is missing and requireAuth is true', () async {
      final mockClient = MockClient((request) async {
        return http.Response('[]', 200);
      });

      final apiClient = AuthenticatedApiClient(
        tokenStorage,
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      await expectLater(
        apiClient.request('GET', '/api/cooperativas', requireAuth: true),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
    });

    test('Includes Authorization: Bearer <token> in headers when valid token exists', () async {
      await tokenStorage.saveToken(sessionToken);

      Map<String, String>? capturedHeaders;

      final mockClient = MockClient((request) async {
        capturedHeaders = request.headers;
        return http.Response('[{"id":"1","nome":"Coop Teste"}]', 200);
      });

      final apiClient = AuthenticatedApiClient(
        tokenStorage,
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      final response = await apiClient.request(
        'GET',
        '/api/cooperativas',
        requireAuth: true,
      );

      expect(response.statusCode, 200);
      expect(capturedHeaders, isNotNull);
      expect(capturedHeaders!['Authorization'], 'Bearer $sessionToken');
    });

    test('Omits Authorization by default for public backend endpoints',
        () async {
      Map<String, String>? capturedHeaders;
      final mockClient = MockClient((request) async {
        capturedHeaders = request.headers;
        return http.Response('[]', 200);
      });
      final apiClient = AuthenticatedApiClient(
        tokenStorage,
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      await apiClient.request('GET', '/api/public');

      expect(capturedHeaders, isNotNull);
      expect(capturedHeaders!.containsKey('Authorization'), isFalse);
    });

    test('Clears token and throws 401 ApiException when server returns 401', () async {
      await tokenStorage.saveToken(sessionToken);

      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode({'message': 'Unauthorized'}), 401);
      });

      final apiClient = AuthenticatedApiClient(
        tokenStorage,
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      await expectLater(
        apiClient.request('POST', '/api/cooperativas', body: {'nome': 'Coop'}),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );

      // Verify token was cleared from storage
      expect(await tokenStorage.getToken(), isNull);
    });
  });
}
