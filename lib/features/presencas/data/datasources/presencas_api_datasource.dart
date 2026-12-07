import 'package:http/http.dart' as http;
import '../../../../core/config/api_config.dart';
import '../../../../core/network/authenticated_api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../models/presenca_model.dart';

class PresencasApiDatasource {
  PresencasApiDatasource({
    String? baseUrl,
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    AuthenticatedApiClient? apiClient,
  }) : _apiClient = apiClient ??
            AuthenticatedApiClient(
              tokenStorage ?? TokenStorage(),
              baseUrl: baseUrl ?? ApiConfig.baseUrl,
              httpClient: httpClient ?? http.Client(),
            );

  final AuthenticatedApiClient _apiClient;

  Future<PresencaModel> confirmarPresenca({
    required String cooperadoId,
    required String cooperativaId,
    required String data,
    required String turno,
  }) async {
    final query = Uri(queryParameters: {
      'cooperadoId': cooperadoId,
      'cooperativaId': cooperativaId,
    }).query;

    final response = await _apiClient.request(
      'POST',
      '/api/presencas/confirmar?$query',
      body: {
        'cooperadoId': cooperadoId,
        'cooperativaId': cooperativaId,
        'data': data,
        'turno': turno,
      },
      requireAuth: true,
    );
    final decoded = _apiClient.decodeBody(response);
    if (decoded == null) {
      throw ApiException(204, 'Resposta vazia ao confirmar presença.');
    }
    return PresencaModel.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<List<PresencaModel>> getMinhasPresencas({
    required String cooperadoId,
    required String cooperativaId,
  }) async {
    final query = Uri(queryParameters: {
      'cooperadoId': cooperadoId,
      'cooperativaId': cooperativaId,
    }).query;

    final response = await _apiClient.request(
      'GET',
      '/api/presencas/me?$query',
      requireAuth: true,
    );
    final decoded = _apiClient.decodeBody(response);
    if (decoded == null) return [];

    final list = decoded is List ? decoded : [decoded];
    return list
        .whereType<Map>()
        .map((item) => PresencaModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<PresencaModel>> getPresencasCooperativa(String cooperativaId) async {
    final response = await _apiClient.request(
      'GET',
      '/api/presencas/cooperativas/$cooperativaId',
      requireAuth: true,
    );
    final decoded = _apiClient.decodeBody(response);
    if (decoded == null) return [];

    final list = decoded is List ? decoded : [decoded];
    return list
        .whereType<Map>()
        .map((item) => PresencaModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<PresencaModel>> filtrarPresencasCooperativa({
    required String cooperativaId,
    String? cooperadoId,
    String? data,
    String? status,
  }) async {
    final queryParameters = <String, String>{
      if (cooperadoId != null && cooperadoId.isNotEmpty)
        'cooperadoId': cooperadoId,
      if (data != null && data.isNotEmpty) 'data': data,
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final url = Uri(
      path: '/api/presencas/cooperativas/$cooperativaId/filtrar',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final response = await _apiClient.request(
      'GET',
      url.toString(),
      requireAuth: true,
    );
    final decoded = _apiClient.decodeBody(response);
    if (decoded == null) return [];
    final list = decoded is List ? decoded : [decoded];
    return list
        .whereType<Map>()
        .map((item) => PresencaModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<PresencaModel> avaliarPresenca({
    required String presencaId,
    required String cooperativaId,
    required String status,
    String? observacao,
  }) async {
    final query = Uri(queryParameters: {'cooperativaId': cooperativaId}).query;
    final isRejeitado = status.toUpperCase() == 'REJEITADO';
    final endpoint = isRejeitado ? 'rejeitar' : 'confirmar';
    final response = await _apiClient.request(
      'PUT',
      '/api/presencas/$presencaId/$endpoint?$query',
      body: {
        'status': status.toUpperCase(),
        if (observacao != null) 'observacaoCooperativa': observacao,
      },
      requireAuth: true,
    );
    final decoded = _apiClient.decodeBody(response);
    if (decoded == null) {
      throw ApiException(204, 'Resposta vazia ao avaliar presença.');
    }
    return PresencaModel.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<List<PresencaModel>> avaliarPresencasEmLote({
    required String cooperativaId,
    required List<String> presencaIds,
    required String status,
  }) async {
    if (presencaIds.isEmpty) return [];
    final response = await _apiClient.request(
      'POST',
      '/api/presencas/cooperativas/$cooperativaId/avaliar-lote',
      body: {
        'presencaIds': presencaIds,
        'status': status.toUpperCase(),
      },
      requireAuth: true,
    );
    final decoded = _apiClient.decodeBody(response);
    if (decoded == null) return [];
    final list = decoded is List ? decoded : [decoded];
    return list
        .whereType<Map>()
        .map((item) => PresencaModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }
}
