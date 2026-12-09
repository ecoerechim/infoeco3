import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:infoeco_client/core/network/authenticated_api_client.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';
import 'package:infoeco_client/features/cooperados/data/datasources/cooperados_api_datasource.dart';
import 'package:infoeco_client/features/cooperativas/data/datasources/cooperativas_api_datasource.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String createValidToken() {
    final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256'})));
    final exp = (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 3600;
    final payload = base64Url.encode(utf8.encode(jsonEncode({'exp': exp})));
    return '$header.$payload.signature';
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TokenStorage().saveToken(createValidToken());
  });

  AuthenticatedApiClient clientFor(
    Future<http.Response> Function(http.Request) handler,
  ) {
    return AuthenticatedApiClient(
      TokenStorage(),
      baseUrl: 'http://localhost:8086',
      httpClient: MockClient(handler),
    );
  }

  group('CooperativasApiDatasource', () {
    test('sends prefeituraId in the list query with an auth token',
        () async {
      http.Request? captured;
      final datasource = CooperativasApiDatasource(
        clientFor((request) async {
          captured = request;
          return http.Response('[]', 200);
        }),
        prefeituraId: 'pref id',
      );

      await datasource.getAll();

      expect(captured!.url.path, '/api/cooperativas');
      expect(captured!.url.queryParameters['prefeituraId'], 'pref id');
      expect(captured!.headers['authorization'], isNotNull);
    });

    test('sends prefeituraId in the creation body without sending status',
        () async {
      http.Request? captured;
      final datasource = CooperativasApiDatasource(
        clientFor((request) async {
          captured = request;
          return http.Response(
            jsonEncode({'id': 'coop-1', 'nome': 'Cooperativa Teste'}),
            201,
          );
        }),
        prefeituraId: 'pref-1',
      );

      await datasource.create({
        'nome': 'Cooperativa Teste',
        'cnpj': '12345678000199',
        'email': 'coop@example.com',
        'telefone': '54999999999',
        'endereco': 'Rua Exemplo, 1',
      });

      final body = jsonDecode(captured!.body) as Map<String, dynamic>;
      expect(body['prefeituraId'], 'pref-1');
      expect(body.containsKey('status'), isFalse);
    });

    test('sends prefeituraId in update and delete queries', () async {
      final requests = <http.Request>[];
      final datasource = CooperativasApiDatasource(
        clientFor((request) async {
          requests.add(request);
          if (request.method == 'DELETE') {
            return http.Response('', 204);
          }
          return http.Response(
            jsonEncode({'id': 'coop-1', 'nome': 'Cooperativa Teste'}),
            200,
          );
        }),
        prefeituraId: 'pref-1',
      );

      await datasource.update('coop-1', {
        'nome': 'Cooperativa Teste',
        'cnpj': '12345678000199',
        'email': 'coop@example.com',
        'telefone': '54999999999',
        'endereco': 'Rua Exemplo, 1',
        'status': 'ATIVA',
      });
      await datasource.delete('coop-1');

      expect(requests[0].url.queryParameters['prefeituraId'], 'pref-1');
      expect(requests[1].method, 'DELETE');
      expect(requests[1].url.queryParameters['prefeituraId'], 'pref-1');
    });
  });

  group('CooperadosApiDatasource', () {
    test('sends cooperativaId in the list query with an auth token',
        () async {
      http.Request? captured;
      final datasource = CooperadosApiDatasource(
        clientFor((request) async {
          captured = request;
          return http.Response('[]', 200);
        }),
        cooperativaId: 'coop id',
      );

      await datasource.getAll();

      expect(captured!.url.path, '/api/cooperados');
      expect(captured!.url.queryParameters['cooperativaId'], 'coop id');
      expect(captured!.headers['authorization'], isNotNull);
    });

    test('sends cooperativaId in creation and omits backend-generated status',
        () async {
      http.Request? captured;
      final datasource = CooperadosApiDatasource(
        clientFor((request) async {
          captured = request;
          return http.Response(
            jsonEncode({'id': 'person-1', 'nome': 'Cooperado Teste'}),
            201,
          );
        }),
        cooperativaId: 'coop-1',
      );

      await datasource.create({
        'nome': 'Cooperado Teste',
        'cpf': '12345678901',
        'telefone': '54999999999',
        'email': 'pessoa@example.com',
      });

      expect(captured!.url.queryParameters['cooperativaId'], 'coop-1');
      expect(
        (jsonDecode(captured!.body) as Map<String, dynamic>)
            .containsKey('status'),
        isFalse,
      );
    });

    test('sends cooperativaId in update and delete queries', () async {
      final requests = <http.Request>[];
      final datasource = CooperadosApiDatasource(
        clientFor((request) async {
          requests.add(request);
          if (request.method == 'DELETE') {
            return http.Response('', 204);
          }
          return http.Response(
            jsonEncode({'id': 'person-1', 'nome': 'Cooperado Teste'}),
            200,
          );
        }),
        cooperativaId: 'coop-1',
      );

      await datasource.update('person-1', {
        'nome': 'Cooperado Teste',
        'cpf': '12345678901',
        'telefone': '54999999999',
        'email': 'pessoa@example.com',
        'status': 'ATIVO',
      });
      await datasource.delete('person-1');

      expect(requests[0].url.queryParameters['cooperativaId'], 'coop-1');
      expect(requests[1].method, 'DELETE');
      expect(requests[1].url.queryParameters['cooperativaId'], 'coop-1');
    });
  });
}
