import '../../../../core/network/authenticated_api_client.dart';

import '../models/cooperado_model.dart';

class CooperadosApiDatasource {
  CooperadosApiDatasource(
    this._client, {
    required String cooperativaId,
  }) : _cooperativaId = cooperativaId.trim() {
    if (_cooperativaId.isEmpty) {
      throw ArgumentError.value(cooperativaId, 'cooperativaId');
    }
  }

  final AuthenticatedApiClient _client;
  final String _cooperativaId;

  String _withCooperativaId(String path) {
    final query = Uri(queryParameters: {'cooperativaId': _cooperativaId}).query;
    return '$path?$query';
  }

  Future<List<CooperadoModel>> getAll() async {
    final response = await _client.request(
      'GET',
      _withCooperativaId('/api/cooperados'),
      requireAuth: true,
    );
    final decoded = _client.decodeBody(response);
    if (decoded == null) {
      return [];
    }
    final payload = decoded is List ? decoded : [decoded];
    return payload
        .whereType<Map>()
        .map((item) => CooperadoModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<CooperadoModel> create(Map<String, dynamic> payload) async {
    final response =
        await _client.request(
          'POST',
          _withCooperativaId('/api/cooperados'),
          body: payload,
          requireAuth: true,
        );
    final decoded = _client.decodeBody(response);
    if (decoded == null) {
      throw ApiException(204, 'Resposta vazia ao criar cooperado.');
    }
    return CooperadoModel.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<CooperadoModel> update(String id, Map<String, dynamic> payload) async {
    final response =
        await _client.request(
          'PUT',
          _withCooperativaId('/api/cooperados/$id'),
          body: payload,
          requireAuth: true,
        );
    final decoded = _client.decodeBody(response);
    if (decoded == null) {
      throw ApiException(204, 'Resposta vazia ao atualizar cooperado.');
    }
    return CooperadoModel.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> delete(String id) async {
    await _client.request(
      'DELETE',
      _withCooperativaId('/api/cooperados/$id'),
      requireAuth: true,
    );
  }
}
