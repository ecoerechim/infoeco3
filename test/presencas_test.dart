import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:infoeco_client/features/auth/data/models/register_request.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';
import 'package:infoeco_client/features/presencas/data/datasources/presencas_api_datasource.dart';
import 'package:infoeco_client/features/presencas/data/models/presenca_model.dart';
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

  group('PresencaModel tests', () {
    test('serializes and deserializes correctly', () {
      final json = {
        'id': 'presenca-123',
        'cooperativaId': 'coop-1',
        'cooperadoId': 'coop-user-1',
        'data': '15/10/2026',
        'turno': 'MANHA',
        'confirmadoPeloCooperado': true,
        'confirmadoPelaCooperativa': false,
        'status': 'PENDENTE',
        'nome': 'João Silva',
      };

      final model = PresencaModel.fromJson(json);

      expect(model.id, 'presenca-123');
      expect(model.cooperativaId, 'coop-1');
      expect(model.cooperadoId, 'coop-user-1');
      expect(model.data, '15/10/2026');
      expect(model.turno, 'MANHA');
      expect(model.status, StatusPresenca.pendente);
      expect(model.nomeCooperado, 'João Silva');

      final serialized = model.toJson();
      expect(serialized['cooperativaId'], 'coop-1');
      expect(serialized['cooperadoId'], 'coop-user-1');
      expect(serialized['status'], 'PENDENTE');
    });
  });

  group('PresencasApiDatasource tests', () {
    test(
        'confirmarPresenca sends cooperadoId and cooperativaId in body and query',
        () async {
      late Uri capturedUri;
      late http.Request capturedRequest;
      late String capturedBody;

      final mockClient = MockClient((request) async {
        capturedRequest = request;
        capturedUri = request.url;
        capturedBody = request.body;
        return http.Response(
          jsonEncode({
            'id': 'p1',
            'cooperativaId': 'coop-1',
            'cooperadoId': 'user-1',
            'data': '15/10/2026',
            'turno': 'MANHA',
            'status': 'PENDENTE',
          }),
          200,
        );
      });

      final datasource = PresencasApiDatasource(
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      final result = await datasource.confirmarPresenca(
        cooperadoId: 'user-1',
        cooperativaId: 'coop-1',
        data: '15/10/2026',
        turno: 'MANHA',
      );

      expect(capturedUri.queryParameters['cooperadoId'], 'user-1');
      expect(capturedUri.queryParameters['cooperativaId'], 'coop-1');
      expect(capturedRequest.headers['authorization'], isNotNull);

      final bodyMap = jsonDecode(capturedBody) as Map<String, dynamic>;
      expect(bodyMap['cooperadoId'], 'user-1');
      expect(bodyMap['cooperativaId'], 'coop-1');
      expect(bodyMap['data'], '15/10/2026');
      expect(bodyMap['turno'], 'MANHA');

      expect(result.id, 'p1');
      expect(result.status, StatusPresenca.pendente);
    });

    test('getMinhasPresencas passes query parameters correctly', () async {
      late Uri capturedUri;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode([
            {
              'id': 'p1',
              'cooperativaId': 'coop-1',
              'cooperadoId': 'user-1',
              'data': '15/10/2026',
              'turno': 'MANHA',
              'status': 'PENDENTE',
            }
          ]),
          200,
        );
      });

      final datasource = PresencasApiDatasource(
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      final list = await datasource.getMinhasPresencas(
        cooperadoId: 'user-1',
        cooperativaId: 'coop-1',
      );

      expect(capturedUri.queryParameters['cooperadoId'], 'user-1');
      expect(capturedUri.queryParameters['cooperativaId'], 'coop-1');
      expect(list.length, 1);
      expect(list.first.id, 'p1');
    });

    test('date history parses all shifts returned by the API', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode([
            {
              'id': 'morning',
              'cooperativaId': 'coop-1',
              'cooperadoId': 'user-1',
              'data': '2026-10-15',
              'turno': 'MANHA',
              'status': 'PENDENTE',
            },
            {
              'id': 'night',
              'cooperativaId': 'coop-1',
              'cooperadoId': 'user-1',
              'data': '2026-10-15',
              'turno': 'NOITE',
              'status': 'CONFIRMADO',
            },
          ]),
          200,
        );
      });
      final datasource = PresencasApiDatasource(
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      final list = await datasource.getMinhasPresencasPorData(
        cooperadoId: 'user-1',
        cooperativaId: 'coop-1',
        data: '15/10/2026',
      );

      expect(capturedUri.path, '/api/presencas/me/2026-10-15');
      expect(capturedUri.queryParameters['cooperadoId'], 'user-1');
      expect(list.map((item) => item.turno), ['MANHA', 'NOITE']);
    });

    test('filtrarPresencasCooperativa sends all selected filters to the API',
        () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response('[]', 200);
      });
      final datasource = PresencasApiDatasource(
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      await datasource.filtrarPresencasCooperativa(
        cooperativaId: 'coop-1',
        cooperadoId: 'person-1',
        data: '15/10/2026',
        status: 'PENDENTE',
      );

      expect(capturedUri.path, '/api/presencas/cooperativas/coop-1/filtrar');
      expect(capturedUri.queryParameters, {
        'cooperadoId': 'person-1',
        'data': '15/10/2026',
        'status': 'PENDENTE',
      });
    });

    test('avaliarPresencasEmLote posts selected IDs and status to the API',
        () async {
      late Uri capturedUri;
      late String capturedBody;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = request.body;
        return http.Response(
          jsonEncode([
            {
              'id': 'p1',
              'cooperativaId': 'coop-1',
              'cooperadoId': 'person-1',
              'data': '2026-10-15',
              'turno': 'MANHA',
              'status': 'CONFIRMADO',
              'confirmadoPelaCooperativa': true,
            },
          ]),
          200,
        );
      });
      final datasource = PresencasApiDatasource(
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      final result = await datasource.avaliarPresencasEmLote(
        cooperativaId: 'coop-1',
        presencaIds: ['p1'],
        status: 'confirmado',
      );

      expect(
        capturedUri.path,
        '/api/presencas/cooperativas/coop-1/avaliar-lote',
      );
      expect(jsonDecode(capturedBody), {
        'presencaIds': ['p1'],
        'status': 'CONFIRMADO',
      });
      expect(result.single.status, StatusPresenca.confirmado);
    });

    test('individual evaluation uses the rejection route and includes note',
        () async {
      late Uri capturedUri;
      late String capturedBody;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = request.body;
        return http.Response(
          jsonEncode({
            'id': 'p1',
            'cooperativaId': 'coop-1',
            'cooperadoId': 'person-1',
            'data': '2026-10-15',
            'turno': 'TARDE',
            'status': 'REJEITADO',
            'observacaoCooperativa': 'Dados divergentes',
          }),
          200,
        );
      });
      final datasource = PresencasApiDatasource(
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      final result = await datasource.avaliarPresenca(
        presencaId: 'p1',
        cooperativaId: 'coop-1',
        status: 'REJEITADO',
        observacao: 'Dados divergentes',
      );

      expect(capturedUri.path, '/api/presencas/p1/rejeitar');
      expect(jsonDecode(capturedBody), {
        'status': 'REJEITADO',
        'observacaoCooperativa': 'Dados divergentes',
      });
      expect(result.status, StatusPresenca.rejeitado);
    });

    test('bulk evaluation rejects unsupported statuses before the request',
        () async {
      final mockClient = MockClient((_) async {
        fail('An invalid bulk status must not be sent to the API');
      });
      final datasource = PresencasApiDatasource(
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );

      await expectLater(
        datasource.avaliarPresencasEmLote(
          cooperativaId: 'coop-1',
          presencaIds: ['p1'],
          status: 'REJEITADO',
        ),
        throwsArgumentError,
      );
    });
  });

  group('RegisterRequest tests', () {
    test('toJson includes cooperativaId when present', () {
      final req = RegisterRequest(
        nome: 'João',
        email: 'joao@example.com',
        password: 'pass',
        role: 'cooperado',
        documento: '12345678901',
        telefone: '54999999999',
        cooperativaId: 'coop-123',
      );

      final json = req.toJson();
      expect(json['role'], 'COOPERADO');
      expect(json['cooperativaId'], 'coop-123');
    });
  });
}
