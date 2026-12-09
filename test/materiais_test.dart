import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:infoeco_client/core/network/authenticated_api_client.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';
import 'package:infoeco_client/features/materiais/data/datasources/materiais_api_datasource.dart';
import 'package:infoeco_client/features/materiais/data/models/coleta_model.dart';
import 'package:infoeco_client/features/materiais/data/models/material_model.dart';
import 'package:infoeco_client/features/materiais/data/repositories/materiais_repository_impl.dart';
import 'package:infoeco_client/features/materiais/presentation/controllers/materiais_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String createValidJwt() {
    final header = base64Url
        .encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})));
    final exp = (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 3600;
    final payload = base64Url.encode(utf8.encode(jsonEncode({
      'sub': '123',
      'role': 'COOPERATIVA',
      'exp': exp,
    })));
    return '$header.$payload.sig';
  }

  group('MaterialModel tests', () {
    test('fromJson & toJson serialization', () {
      final json = {
        'id': '101',
        'nome': 'Plástico PET',
        'descricao': 'PET reciclável',
        'unidadeMedida': 'kg',
        'precoSugerido': 2.50,
        'partilha': 'INDIVIDUAL',
        'status': 'ATIVO',
      };

      final model = MaterialModel.fromJson(json);
      expect(model.id, '101');
      expect(model.nome, 'Plástico PET');
      expect(model.preco, 2.50);
      expect(model.partilha, 'INDIVIDUAL');
      expect(model.descricao, 'PET reciclável');
      expect(model.unidadeMedida, 'kg');
      expect(model.status, MaterialStatus.ativo);

      final serialized = model.toJson();
      expect(serialized['id'], '101');
      expect(serialized['nome'], 'Plástico PET');
      expect(serialized['precoSugerido'], 2.50);
      expect(serialized['partilha'], 'INDIVIDUAL');
      expect(serialized['status'], 'ATIVO');
    });

    test('fromJson supports precoSugerido field fallback', () {
      final json = {
        'id': '102',
        'nome': 'Papel',
        'precoSugerido': 1.15,
        'partilha': 'GERAL',
        'status': 'ATIVO',
      };

      final model = MaterialModel.fromJson(json);
      expect(model.id, '102');
      expect(model.nome, 'Papel');
      expect(model.preco, 1.15);
    });

    test('create and update payloads match the material API DTO', () {
      final modelActive = MaterialModel(
        id: '999',
        nome: 'Papelão',
        preco: 1.20,
        partilha: 'Geral',
        status: MaterialStatus.ativo,
      );

      final payloadActive = modelActive.toCreatePayload();
      expect(payloadActive.containsKey('id'), isFalse);
      expect(payloadActive['nome'], 'Papelão');
      expect(payloadActive['precoSugerido'], 1.20);
      expect(payloadActive['partilha'], 'Geral');
      expect(payloadActive.containsKey('status'), isFalse);

      final modelInactive = MaterialModel(
        id: '998',
        nome: 'Vidro',
        preco: 0.50,
        partilha: 'Individual',
        status: MaterialStatus.inativo,
      );

      final payloadInactive = modelInactive.toCreatePayload();
      expect(payloadInactive.containsKey('status'), isFalse);
      expect(modelInactive.toJson()['status'], 'INATIVO');
    });
  });

  group('ColetaModel tests', () {
    test('fromJson and toJson serialization', () {
      final json = {
        'id': 'col-1',
        'material_id': 'mat-1',
        'material': {
          'material_name': 'Alumínio',
          'qtd': 10.5,
          'preco': 4.0,
          'valor': 42.0,
          'partilha': 'Individual',
        },
        'data': '2026-03-01T12:00:00.000Z',
        'partilha_realizada': false,
      };

      final coleta = ColetaModel.fromJson(json);
      expect(coleta.id, 'col-1');
      expect(coleta.materialId, 'mat-1');
      expect(coleta.materialNome, 'Alumínio');
      expect(coleta.quantidade, 10.5);
      expect(coleta.preco, 4.0);
      expect(coleta.valorTotal, 42.0);
      expect(coleta.partilha, 'Individual');
      expect(coleta.partilhaRealizada, isFalse);

      final payload = coleta.toCreatePayload();
      expect(payload['materialId'], 'mat-1');
      expect(payload['quantidade'], 10.5);
      expect(payload.containsKey('preco'), isFalse);
      expect(payload.containsKey('cooperadoUid'), isFalse);
    });
  });

  group('MateriaisApiDatasource tests', () {
    late TokenStorage tokenStorage;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tokenStorage = TokenStorage();
      await tokenStorage.saveToken(createValidJwt());
    });

    test('getAll handles list and paginated wrapper responses', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/materiais');
        expect(request.headers['authorization'], isNotNull);
        return http.Response(
          jsonEncode({
            'content': [
              {
                'id': '1',
                'nome': 'Vidro',
                'precoSugerido': 0.80,
                'partilha': 'GERAL',
                'status': 'ATIVO'
              }
            ]
          }),
          200,
        );
      });

      final apiClient = AuthenticatedApiClient(
        tokenStorage,
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );
      final datasource = MateriaisApiDatasource(apiClient);

      final materials = await datasource.getAll();
      expect(materials.length, 1);
      expect(materials.first.nome, 'Vidro');
      expect(materials.first.preco, 0.80);
    });

    test('getAll sends the selected cooperative scope for read-only access',
        () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/api/materiais');
        expect(request.url.queryParameters['cooperativaId'], 'coop selected');
        return http.Response('[]', 200);
      });
      final datasource = MateriaisApiDatasource(
        AuthenticatedApiClient(
          tokenStorage,
          baseUrl: 'http://localhost:8086',
          httpClient: mockClient,
        ),
        cooperativaId: 'coop selected',
      );

      expect(await datasource.getAll(), isEmpty);
    });

    test('registrarColeta submits only material and quantity', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/coletas');
        final body = jsonDecode(request.body);
        expect(body['materialId'], 'material-1');
        expect(body['quantidade'], 20.0);
        expect(body.containsKey('preco'), isFalse);
        expect(body.containsKey('cooperadoUid'), isFalse);
        return http.Response(
          jsonEncode({
            'id': 'c-100',
            'cooperativaId': 'coop-1',
            'cooperadoId': 'member-1',
            'materialId': 'material-1',
            'materialNome': 'Papelão',
            'unidadeMedida': 'kg',
            'quantidade': 20.0,
            'precoUnitario': 1.5,
            'valorTotal': 30.0,
            'partilha': 'INDIVIDUAL',
            'data': '2026-03-01T12:00:00',
          }),
          201,
        );
      });

      final apiClient = AuthenticatedApiClient(
        tokenStorage,
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );
      final datasource = MateriaisApiDatasource(apiClient);

      final created = await datasource.registrarColeta({
        'materialId': 'material-1',
        'quantidade': 20.0,
      });

      expect(created.id, 'c-100');
      expect(created.materialNome, 'Papelão');
      expect(created.quantidade, 20.0);
    });

    test('getColetasDoCooperado fetches list from /api/coletas/me', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/coletas/me');
        return http.Response(
          jsonEncode([
            {
              'id': 'c-1',
              'materialId': 'mat-cobre',
              'materialNome': 'Cobre',
              'unidadeMedida': 'kg',
              'quantidade': 5.0,
              'precoUnitario': 20.0,
              'valorTotal': 100.0,
              'partilha': 'INDIVIDUAL',
              'data': '2026-03-01T12:00:00',
            }
          ]),
          200,
        );
      });

      final apiClient = AuthenticatedApiClient(
        tokenStorage,
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );
      final datasource = MateriaisApiDatasource(apiClient);

      final coletas = await datasource.getColetasDoCooperado();
      expect(coletas.length, 1);
      expect(coletas.first.materialNome, 'Cobre');
      expect(coletas.first.valorTotal, 100.0);
    });

    test('getColetasDaCooperativa fetches the scoped cooperative history',
        () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/coletas/cooperativa/coop-1');
        return http.Response('[]', 200);
      });
      final datasource = MateriaisApiDatasource(
        AuthenticatedApiClient(
          tokenStorage,
          baseUrl: 'http://localhost:8086',
          httpClient: mockClient,
        ),
      );

      expect(await datasource.getColetasDaCooperativa('coop-1'), isEmpty);
    });
  });

  group('MateriaisController tests', () {
    late TokenStorage tokenStorage;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tokenStorage = TokenStorage();
      await tokenStorage.saveToken(createValidJwt());
    });

    test('load populates materiais and updates state', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode([
            {
              'id': '10',
              'nome': 'Cobre',
              'precoSugerido': 25.00,
              'partilha': 'INDIVIDUAL',
              'status': 'ATIVO'
            }
          ]),
          200,
        );
      });

      final apiClient = AuthenticatedApiClient(
        tokenStorage,
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );
      final datasource = MateriaisApiDatasource(apiClient);
      final repository = MateriaisRepositoryImpl(datasource);
      final controller = MateriaisController(repository);

      await controller.load();

      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
      expect(controller.materiais.length, 1);
      expect(controller.materiais.first.nome, 'Cobre');
    });

    test('registrarColeta and carregarColetasDoCooperado state management',
        () async {
      final mockClient = MockClient((request) async {
        if (request.method == 'POST' && request.url.path == '/api/coletas') {
          return http.Response(
            jsonEncode({
              'id': 'coleta-50',
              'material': {
                'material_name': 'Lata',
                'qtd': 2.0,
                'preco': 5.0,
                'valor': 10.0,
                'partilha': 'Individual',
              }
            }),
            200,
          );
        }
        if (request.method == 'GET' && request.url.path == '/api/coletas/me') {
          return http.Response(
            jsonEncode([
              {
                'id': 'coleta-50',
                'material': {
                  'material_name': 'Lata',
                  'qtd': 2.0,
                  'preco': 5.0,
                  'valor': 10.0,
                  'partilha': 'Individual',
                }
              }
            ]),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = AuthenticatedApiClient(
        tokenStorage,
        baseUrl: 'http://localhost:8086',
        httpClient: mockClient,
      );
      final datasource = MateriaisApiDatasource(apiClient);
      final repository = MateriaisRepositoryImpl(datasource);
      final controller = MateriaisController(repository);

      final coleta = ColetaModel(
        materialNome: 'Lata',
        quantidade: 2.0,
        preco: 5.0,
        valorTotal: 10.0,
        partilha: 'Individual',
      );

      await controller.registrarColeta(coleta);
      expect(controller.errorMessage, isNull);

      await controller.carregarColetasDoCooperado();
      expect(controller.coletas.length, 1);
      expect(controller.coletasIndividuais.length, 1);
      expect(controller.valorTotalEstimadoColetas, 10.0);
    });
  });
}
