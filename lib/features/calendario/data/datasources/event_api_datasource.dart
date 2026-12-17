import '../../../../core/network/authenticated_api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../models/event_model.dart';

class EventApiDatasource {
  EventApiDatasource({AuthenticatedApiClient? apiClient})
      : _apiClient = apiClient ?? AuthenticatedApiClient(TokenStorage());

  final AuthenticatedApiClient _apiClient;

  Future<List<EventModel>> list() async {
    final response = await _apiClient.request(
      'GET',
      '/api/eventos',
      requireAuth: true,
    );
    final body = _apiClient.decodeBody(response);
    if (body is! List) {
      throw const FormatException('Lista de eventos inválida.');
    }
    return body.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Evento inválido na resposta da API.');
      }
      return EventModel.fromJson(item);
    }).toList();
  }

  Future<void> create({
    required String title,
    required String description,
    required DateTime startAt,
    required DateTime endAt,
  }) async {
    await _apiClient.request(
      'POST',
      '/api/eventos',
      requireAuth: true,
      body: {
        'titulo': title,
        'descricao': description,
        'inicio': startAt.toUtc().toIso8601String(),
        'fim': endAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> confirmAttendance(String id) async {
    await _apiClient.request(
      'PUT',
      '/api/eventos/${Uri.encodeComponent(id)}/presenca',
      requireAuth: true,
    );
  }

  Future<void> delete(String id) async {
    await _apiClient.request(
      'DELETE',
      '/api/eventos/${Uri.encodeComponent(id)}',
      requireAuth: true,
    );
  }
}
