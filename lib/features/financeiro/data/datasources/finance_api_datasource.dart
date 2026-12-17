import '../../../../core/network/authenticated_api_client.dart';
import '../models/finance_model.dart';

class FinanceApiDatasource {
  FinanceApiDatasource(this._client, {this.cooperativaId});

  final AuthenticatedApiClient _client;
  final String? cooperativaId;

  String get _requiredCooperativaId {
    final id = cooperativaId?.trim();
    if (id == null || id.isEmpty) {
      throw ArgumentError('ID da cooperativa é obrigatório para esta operação.');
    }
    return Uri.encodeComponent(id);
  }

  List<dynamic> _decodeList(dynamic decoded, String resource) {
    if (decoded is! List) {
      throw FormatException('Resposta inválida ao consultar $resource.');
    }
    return decoded;
  }

  Future<List<EstoqueModel>> getEstoque() async {
    final response = await _client.request(
      'GET',
      '/api/estoque/cooperativa/$_requiredCooperativaId',
      requireAuth: true,
    );
    final items = _decodeList(_client.decodeBody(response), 'estoque');
    return items
        .whereType<Map>()
        .map((item) => EstoqueModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<VendaModel> registrarVenda({
    required String materialId,
    required double quantidade,
    required double precoUnitario,
    required String idempotencyKey,
  }) async {
    final response = await _client.request(
      'POST',
      '/api/vendas',
      body: {
        'idempotencyKey': idempotencyKey,
        'materialId': materialId,
        'quantidade': quantidade,
        'precoUnitario': precoUnitario,
      },
      requireAuth: true,
    );
    final decoded = _client.decodeBody(response);
    if (decoded is! Map) {
      throw const FormatException('Resposta inválida ao registrar venda.');
    }
    return VendaModel.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<List<VendaModel>> getVendas() async {
    final response = await _client.request(
      'GET',
      '/api/vendas/cooperativa/$_requiredCooperativaId',
      requireAuth: true,
    );
    final items = _decodeList(_client.decodeBody(response), 'vendas');
    return items
        .whereType<Map>()
        .map((item) => VendaModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<List<VendaModel>> getPartilhas({
    required bool cooperado,
    bool prefeitura = false,
  }) async {
    final path = cooperado
        ? '/api/partilhas/me'
        : prefeitura
            ? '/api/partilhas/prefeitura'
            : '/api/partilhas/cooperativa/$_requiredCooperativaId';
    final response = await _client.request(
      'GET',
      path,
      requireAuth: true,
    );
    final items = _decodeList(_client.decodeBody(response), 'partilhas');
    return items
        .whereType<Map>()
        .map((item) => VendaModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }
}
