import 'package:infoeco_client/core/storage/session_storage.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';
import 'package:infoeco_client/core/network/authenticated_api_client.dart';

import 'package:infoeco_client/features/perfil/data/datasources/user_profile_datasource.dart';
import '../../domain/entities/cooperative_option.dart';

class MenuFirebaseDatasource {
  MenuFirebaseDatasource({
    UserProfileService? userProfileService,
  })  : _userProfileService = userProfileService ?? UserProfileService(),
        _sessionStorage = SessionStorage();

  final UserProfileService _userProfileService;
  final SessionStorage _sessionStorage;
  final TokenStorage _tokenStorage = TokenStorage();

  Future<UserProfileInfo> loadUserProfile() {
    return _userProfileService.getUserProfileInfo();
  }

  Future<List<CooperativeOption>> loadCooperatives(String prefeituraUid) async {
    final apiClient = AuthenticatedApiClient(_tokenStorage);
    final response = await apiClient.request(
      'GET',
      '/api/cooperativas?prefeituraId=${Uri.encodeQueryComponent(prefeituraUid)}',
      requireAuth: true,
    );
    final body = apiClient.decodeBody(response);
    if (body is! List) {
      throw const FormatException('Resposta de cooperativas inválida.');
    }

    return body.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Cooperativa inválida na resposta da API.');
      }
      final id = item['id']?.toString();
      if (id == null || id.isEmpty) {
        throw const FormatException('Cooperativa sem identificador na API.');
      }
      return CooperativeOption(
        id: id,
        name: (item['nome'] ?? id).toString(),
      );
    }).toList();
  }

  Future<void> signOut() async {
    await _tokenStorage.clear();
    await _sessionStorage.clearSession();
  }
}
