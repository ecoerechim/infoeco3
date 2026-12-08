import 'package:firebase_auth/firebase_auth.dart';
import 'package:infoeco_client/core/utils/firebase_helper.dart';
import 'package:infoeco_client/core/storage/session_storage.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';
import 'package:infoeco_client/core/network/authenticated_api_client.dart';

import 'package:infoeco_client/features/perfil/data/datasources/user_profile_datasource.dart';
import '../../domain/entities/cooperative_option.dart';

class MenuFirebaseDatasource {
  MenuFirebaseDatasource({
    FirebaseAuth? auth,
    UserProfileService? userProfileService,
  })  : _providedAuth = auth,
        _userProfileService = userProfileService ?? UserProfileService(),
        _sessionStorage = SessionStorage();

  final FirebaseAuth? _providedAuth;
  final UserProfileService _userProfileService;
  final SessionStorage _sessionStorage;
  final TokenStorage _tokenStorage = TokenStorage();

  FirebaseAuth? get _auth => _providedAuth ?? FirebaseHelper.auth;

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
    await _auth?.signOut();
    await _tokenStorage.clear();
    await _sessionStorage.clearSession();
  }
}
