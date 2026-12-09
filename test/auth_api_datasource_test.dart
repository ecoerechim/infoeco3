import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:infoeco_client/features/auth/data/datasources/auth_api_datasource.dart';
import 'package:infoeco_client/features/auth/data/models/register_request.dart';

void main() {
  group('AuthApiDatasource', () {
    test('sends identifier unchanged in the legacy email field', () async {
      late http.Request captured;
      final datasource = AuthApiDatasource(
        'https://api.test',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'firebaseCustomToken': 'firebase-custom',
              'id': 'user-1',
              'role': 'COOPERADO',
              'nome': 'Pessoa',
            }),
            200,
          );
        }),
      );

      final response = await datasource.login(
        identifier: '+55 (49) 99999-9999',
        password: 'secret',
      );

      expect(captured.url.path, '/api/auth/login');
      expect(jsonDecode(captured.body), {
        'email': '+55 (49) 99999-9999',
        'password': 'secret',
      });
      expect(response.firebaseCustomToken, 'firebase-custom');
    });

    test('uses the Firebase ID token to fetch the current profile', () async {
      late http.Request captured;
      final datasource = AuthApiDatasource(
        'https://api.test',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'id': 'user-1',
              'role': 'PREFEITURA',
              'nome': 'Prefeitura',
              'prefeituraId': 'pref-1',
            }),
            200,
          );
        }),
      );

      final profile = await datasource.getCurrentUser('id-token-123');

      expect(captured.url.path, '/api/auth/me');
      expect(captured.headers['authorization'], 'Bearer id-token-123');
      expect(profile.accessToken, 'id-token-123');
      expect(profile.prefeituraId, 'pref-1');
    });

    test('registers with Firebase ID token and keeps role/vínculo fields',
        () async {
      late http.Request captured;
      final datasource = AuthApiDatasource(
        'https://api.test',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response('', 201);
        }),
      );

      await datasource.register(RegisterRequest(
        nome: 'Pessoa',
        email: 'pessoa@example.com',
        password: 'secret',
        role: 'cooperado',
        documento: '12345678900',
        telefone: '54999999999',
        cooperativaId: 'coop-1',
        idToken: 'firebase-id-token',
      ));

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(captured.url.path, '/api/auth/registrar');
      expect(body['idToken'], 'firebase-id-token');
      expect(body['role'], 'COOPERADO');
      expect(body['cooperativaId'], 'coop-1');
    });

    test('registers a cooperative without a pre-existing parent link',
        () async {
      late http.Request captured;
      final datasource = AuthApiDatasource(
        'https://api.test',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response('', 201);
        }),
      );

      await datasource.register(RegisterRequest(
        nome: 'Responsável',
        email: 'coop@example.com',
        password: 'secret',
        role: 'cooperativa',
        documento: '12345678000199',
        telefone: '54999999999',
        cooperativaNome: 'Cooperativa Independente',
        endereco: 'Rua Central, 10',
        idToken: 'firebase-id-token',
      ));

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['cooperativaNome'], 'Cooperativa Independente');
      expect(body['endereco'], 'Rua Central, 10');
      expect(body.containsKey('cooperativaId'), isFalse);
    });

    test('surfaces API errors instead of returning a successful login',
        () async {
      final datasource = AuthApiDatasource(
        'https://api.test',
        httpClient: MockClient(
          (_) async => http.Response('Credenciais inválidas', 401),
        ),
      );

      await expectLater(
        datasource.login(identifier: 'cpf', password: 'wrong'),
        throwsA(isA<Exception>()),
      );
    });
  });
}
