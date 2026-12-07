import 'package:infoeco_client/core/network/authenticated_api_client.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';

enum UserRole { cooperado, cooperativa, prefeitura, admin, unknown }

class UserProfileInfo {
  final String? cooperativaUid;
  final String? cooperadoUid;
  final String? prefeituraUid;
  final bool isAprovado;
  final UserRole role;

  UserProfileInfo({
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
      '/api/auth/me',
      requireAuth: true,
    );
    final body = _apiClient.decodeBody(response);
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
    );
  }
}
