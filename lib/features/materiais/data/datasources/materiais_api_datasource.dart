import '../../../../core/network/authenticated_api_client.dart';
import '../models/coleta_model.dart';
import '../models/material_model.dart';

class MateriaisApiDatasource {
  MateriaisApiDatasource(this._client, {this.cooperativaId});

  final AuthenticatedApiClient _client;
  final String? cooperativaId;

  String _scopedPath(String path) {
    final id = cooperativaId;
    if (id == null || id.isEmpty) return path;
    return '$path?cooperativaId=${Uri.encodeQueryComponent(id)}';
  }

  List<dynamic> _extractList(dynamic decoded) {
    if (decoded == null) return [];
    if (decoded is List) return decoded;
    if (decoded is Map) {
      if (decoded['content'] is List) return decoded['content'] as List;
      if (decoded['data'] is List) return decoded['data'] as List;
      return [decoded];
    }
    return [];
  }

  Future<List<MaterialModel>> getAll() async {
    final response = await _client.request(
      'GET',
      _scopedPath('/api/materiais'),
      requireAuth: true,
    );
    final decoded = _client.decodeBody(response);
    final payload = _extractList(decoded);

    return payload
        .whereType<Map>()
        .map((item) => MaterialModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<MaterialModel>> getByStatus(String status) async {
    final response = await _client.request(
      'GET',
      _scopedPath('/api/materiais/status/$status'),
      requireAuth: true,
    );
    final decoded = _client.decodeBody(response);
    final payload = _extractList(decoded);

    return payload
        .whereType<Map>()
        .map((item) => MaterialModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<MaterialModel> getById(String id) async {
    final response = await _client.request(
      'GET',
      _scopedPath('/api/materiais/$id'),
      requireAuth: true,
    );
    final decoded = _client.decodeBody(response);
    if (decoded == null) {
      throw ApiException(204, 'Resposta vazia ao buscar material.');
    }
    return MaterialModel.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<MaterialModel> create(Map<String, dynamic> payload) async {
    final response = await _client.request(
      'POST',
      '/api/materiais',
      body: payload,
      requireAuth: true,
    );
    final decoded = _client.decodeBody(response);
    if (decoded == null) {
      throw ApiException(204, 'Resposta vazia ao criar material.');
    }
    return MaterialModel.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<MaterialModel> update(String id, Map<String, dynamic> payload) async {
    final response = await _client.request(
      'PUT',
      '/api/materiais/$id',
      body: payload,
      requireAuth: true,
    );
    final decoded = _client.decodeBody(response);
    if (decoded == null) {
      throw ApiException(204, 'Resposta vazia ao atualizar material.');
    }
    return MaterialModel.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> delete(String id) async {
    await _client.request(
      'DELETE',
      '/api/materiais/$id',
      requireAuth: true,
    );
  }

  Future<ColetaModel> registrarColeta(Map<String, dynamic> payload) async {
    final response = await _client.request(
      'POST',
      '/api/coletas',
      body: payload,
      requireAuth: true,
    );
    final decoded = _client.decodeBody(response);
    if (decoded == null) {
      throw ApiException(
          response.statusCode, 'Resposta vazia ao registrar coleta.');
    }
    return ColetaModel.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<List<ColetaModel>> getColetasDoCooperado() async {
    final response = await _client.request(
      'GET',
      '/api/coletas/me',
      requireAuth: true,
    );
    final decoded = _client.decodeBody(response);
    final payload = _extractList(decoded);

    return payload
        .whereType<Map>()
        .map((item) => ColetaModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<ColetaModel>> getColetasDaCooperativa(
      [String? cooperativaId]) async {
    final id = cooperativaId ?? this.cooperativaId;
    if (id == null || id.isEmpty) {
      throw ArgumentError(
          'ID da cooperativa é obrigatório para consultar coletas.');
    }
    final response = await _client.request(
      'GET',
      '/api/coletas/cooperativa/$id',
      requireAuth: true,
    );
    final decoded = _client.decodeBody(response);
    final payload = _extractList(decoded);

    return payload
        .whereType<Map>()
        .map((item) => ColetaModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }
}
