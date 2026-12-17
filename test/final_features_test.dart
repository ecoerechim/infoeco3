import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:infoeco_client/core/network/authenticated_api_client.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';
import 'package:infoeco_client/features/calendario/data/models/event_model.dart';
import 'package:infoeco_client/features/documentos/data/datasources/document_api_datasource.dart';
import 'package:infoeco_client/features/documentos/data/models/document_model.dart';
import 'package:infoeco_client/features/perfil/data/datasources/user_profile_datasource.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('DocumentModel parses API metadata without exposing storage paths', () {
    final document = DocumentModel.fromJson({
      'id': 'doc-1',
      'nomeArquivo': 'identidade.pdf',
      'tipo': 'IDENTIDADE',
      'contentType': 'application/pdf',
      'proprietarioId': 'user-1',
      'cooperativaId': 'coop-1',
      'status': 'PENDENTE',
      'validade': '2027-01-30',
    });

    expect(document.id, 'doc-1');
    expect(document.fileName, 'identidade.pdf');
    expect(document.status, 'PENDENTE');
    expect(document.validUntil, '2027-01-30');
  });

  test('EventModel reads UTC dates as local display values', () {
    final event = EventModel.fromJson({
      'id': 'event-1',
      'titulo': 'Assembleia',
      'descricao': 'Reunião mensal',
      'inicio': '2026-10-15T13:00:00Z',
      'fim': '2026-10-15T14:00:00Z',
      'criadoPor': 'coop-user',
      'presencaConfirmada': true,
    });

    expect(event.id, 'event-1');
    expect(event.attendanceConfirmed, isTrue);
    expect(event.startAt.toUtc(), DateTime.utc(2026, 10, 15, 13));
  });

  test('profile datasource loads API-owned contact and role data', () async {
    const token = 'test-id-token';
    final tokenStorage = TokenStorage();
    await tokenStorage.saveToken(token);
    final apiClient = AuthenticatedApiClient(
      tokenStorage,
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/api/perfil');
        expect(request.headers['Authorization'], 'Bearer $token');
        return http.Response(
          jsonEncode({
            'id': 'user-1',
            'nome': 'Cooperado',
            'email': 'cooperado@example.test',
            'telefone': '54999999999',
            'documento': '12345678901',
            'endereco': 'Rua A',
            'role': 'COOPERADO',
            'cooperativaId': 'coop-1',
            'prefeituraId': null,
            'cooperativaNome': 'Cooperativa A',
            'temFoto': true,
          }),
          200,
        );
      }),
    );

    final profile =
        await UserProfileService(apiClient: apiClient).getUserProfileInfo();

    expect(profile.role, UserRole.cooperado);
    expect(profile.cooperativaUid, 'coop-1');
    expect(profile.cooperativaNome, 'Cooperativa A');
    expect(profile.temFoto, isTrue);
  });

  test('document upload uses multipart data and authenticated API route',
      () async {
    const token = 'test-id-token';
    final tokenStorage = TokenStorage();
    await tokenStorage.saveToken(token);
    var requestReceived = false;
    final apiClient = AuthenticatedApiClient(
      tokenStorage,
      baseUrl: 'https://api.example.test',
      httpClient: _MultipartCapturingClient((request) async {
        expect(request, isA<http.MultipartRequest>());
        final multipart = request as http.MultipartRequest;
        expect(multipart.url.path, '/api/documentos');
        expect(multipart.headers['Authorization'], 'Bearer $token');
        expect(multipart.fields['tipo'], 'IDENTIDADE');
        expect(multipart.fields['validade'], '2027-01-30');
        expect(multipart.files.single.field, 'arquivo');
        expect(multipart.files.single.filename, 'identidade.pdf');
        requestReceived = true;
        return http.StreamedResponse(
          Stream.value(
              utf8.encode(jsonEncode({'id': 'doc-1', 'status': 'PENDENTE'}))),
          201,
          request: request,
          headers: const {'content-type': 'application/json'},
        );
      }),
    );
    final datasource = DocumentApiDatasource(apiClient: apiClient);

    await datasource.upload(
      file: PlatformFile(
        name: 'identidade.pdf',
        size: 5,
        bytes: Uint8List.fromList(const [37, 80, 68, 70, 45]),
      ),
      type: 'IDENTIDADE',
      validUntil: '2027-01-30',
    );

    expect(requestReceived, isTrue);
  });
}

class _MultipartCapturingClient extends http.BaseClient {
  _MultipartCapturingClient(this._handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
      _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _handler(request);
}
