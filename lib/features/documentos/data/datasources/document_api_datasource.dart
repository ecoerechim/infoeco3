import 'package:file_picker/file_picker.dart';

import '../../../../core/network/authenticated_api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../models/document_model.dart';

class DocumentApiDatasource {
  DocumentApiDatasource({AuthenticatedApiClient? apiClient})
      : _apiClient = apiClient ?? AuthenticatedApiClient(TokenStorage());

  final AuthenticatedApiClient _apiClient;

  Future<List<DocumentModel>> list() async {
    final response = await _apiClient.request(
      'GET',
      '/api/documentos',
      requireAuth: true,
    );
    final body = _apiClient.decodeBody(response);
    if (body is! List) {
      throw const FormatException('Lista de documentos inválida.');
    }
    return body.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Documento inválido na resposta da API.');
      }
      return DocumentModel.fromJson(item);
    }).toList();
  }

  Future<void> upload({
    required PlatformFile file,
    required String type,
    String? validUntil,
  }) async {
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      throw const FormatException(
          'Não foi possível ler o arquivo selecionado.');
    }
    final response = await _apiClient.requestMultipart(
      '/api/documentos',
      fields: {
        'tipo': type,
        if (validUntil != null) 'validade': validUntil,
      },
      fileBytes: bytes,
      fileName: file.name,
      fileField: 'arquivo',
    );
    _apiClient.decodeBody(response);
  }

  Future<List<int>> download(String id) async {
    final response = await _apiClient.request(
      'GET',
      '/api/documentos/${Uri.encodeComponent(id)}/arquivo',
      requireAuth: true,
    );
    return response.bodyBytes;
  }

  Future<void> review(
    String id, {
    required String status,
    String? note,
  }) async {
    await _apiClient.request(
      'PUT',
      '/api/documentos/${Uri.encodeComponent(id)}/revisao',
      requireAuth: true,
      body: {'status': status, if (note != null) 'observacao': note},
    );
  }

  Future<void> delete(String id) async {
    await _apiClient.request(
      'DELETE',
      '/api/documentos/${Uri.encodeComponent(id)}',
      requireAuth: true,
    );
  }
}
