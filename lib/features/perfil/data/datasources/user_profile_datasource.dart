import 'dart:typed_data';

import 'package:infoeco_client/core/network/authenticated_api_client.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';

enum UserRole { cooperado, cooperativa, prefeitura, admin, unknown }

class UserProfileInfo {
  final String? id;
  final String? nome;
  final String? email;
  final String? telefone;
  final String? documento;
  final String? endereco;
  final String? cooperativaNome;
  final bool temFoto;
  final String? cooperativaUid;
  final String? cooperadoUid;
  final String? prefeituraUid;
  final bool isAprovado;
  final UserRole role;

  UserProfileInfo({
    this.id,
    this.nome,
    this.email,
    this.telefone,
    this.documento,
    this.endereco,
    this.cooperativaNome,
    this.temFoto = false,
    this.cooperativaUid,
    this.cooperadoUid,
    this.prefeituraUid,
    this.isAprovado = true,
    required this.role,
  });
}

class UserProfileService {
  UserProfileService({AuthenticatedApiClient? apiClient})
      : _apiClient = apiClient ?? AuthenticatedApiClient(TokenStorage());

  final AuthenticatedApiClient _apiClient;

  Future<UserProfileInfo> getUserProfileInfo() async {
    final response = await _apiClient.request(
      'GET',
      '/api/perfil',
      requireAuth: true,
    );
    return _parseProfile(_apiClient.decodeBody(response));
  }

  Future<UserProfileInfo> updateProfile({
    String? nome,
    String? endereco,
  }) async {
    final response = await _apiClient.request(
      'PUT',
      '/api/perfil',
      requireAuth: true,
      body: {
        if (nome != null) 'nome': nome,
        if (endereco != null) 'endereco': endereco,
      },
    );
    return _parseProfile(_apiClient.decodeBody(response));
  }

  Future<void> uploadAvatar({
    required List<int> bytes,
    required String fileName,
  }) async {
    await _apiClient.requestMultipart(
      '/api/perfil/foto',
      fields: const {},
      fileBytes: bytes,
      fileName: fileName,
      fileField: 'foto',
    );
  }

  Future<Uint8List> getAvatar() async {
    final response = await _apiClient.request(
      'GET',
      '/api/perfil/foto',
      requireAuth: true,
    );
    return response.bodyBytes;
  }

  UserProfileInfo _parseProfile(dynamic body) {
    if (body is! Map<String, dynamic>) {
      throw const FormatException('Resposta de perfil inválida.');
    }

    final roleName = (body['role'] ?? '').toString().toLowerCase();
    final role = UserRole.values.firstWhere(
      (value) => value.name == roleName,
      orElse: () => UserRole.unknown,
    );
    final userId = body['id']?.toString();

    return UserProfileInfo(
      role: role,
      cooperativaUid: body['cooperativaId']?.toString(),
      cooperadoUid: role == UserRole.cooperado ? userId : null,
      prefeituraUid: body['prefeituraId']?.toString(),
      id: userId,
      nome: body['nome']?.toString(),
      email: body['email']?.toString(),
      telefone: body['telefone']?.toString(),
      documento: body['documento']?.toString(),
      endereco: body['endereco']?.toString(),
      cooperativaNome: body['cooperativaNome']?.toString(),
      temFoto: body['temFoto'] == true,
    );
  }
}
