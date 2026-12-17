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

  /* O que apareceu no terminal
  2026-12-09T22:38:11.908-03:00 DEBUG 9516 --- [EcoInfo] [nio-8086-exec-9] o.s.security.web.FilterChainProxy        :
  Securing POST /api/cooperados?cooperativaId=user-aacde5f7-400c-3693-8c81-942264e4e9b1
2026-12-09T22:38:11.997-03:00 DEBUG 9516 --- [EcoInfo] [nio-8086-exec-9] o.s.security.web.FilterChainProxy        :
Secured POST /api/cooperados?cooperativaId=user-aacde5f7-400c-3693-8c81-942264e4e9b1
2026-12-09T22:38:12.000-03:00  WARN 9516 --- [EcoInfo] [nio-8086-exec-9] .w.s.m.s.DefaultHandlerExceptionResolver :
Resolved [org.springframework.web.bind.MethodArgumentNotValidException:
Validation failed for argument [0] in public org.springframework.http.ResponseEntity<br.org.infoecoapi.cooperados.dto.CooperadoResponse>
br.org.infoecoapi.cooperados.controllers.CooperadoController.criar(br.org.infoecoapi.cooperados.dto.CreateCooperadoRequest,
java.lang.String,br.org.infoecoapi.shared.security.UserContext)
throws java.util.concurrent.ExecutionException,java.lang.InterruptedException: [Field error in object 'createCooperadoRequest' on field 'cooperativaId':
rejected value [null]; codes
[NotBlank.createCooperadoRequest.cooperativaId,NotBlank.cooperativaId,NotBlank.java.lang.String,NotBlank];
rguments [org.springframework.context.support.DefaultMessageSourceResolvable:
codes [createCooperadoRequest.cooperativaId,cooperativaId]; arguments []; default message [cooperativaId]]; default message [Cooperativa é obrigatória]] ]
2026-12-09T22:38:12.000-03:00 DEBUG 9516 --- [EcoInfo] [nio-8086-exec-9] o.s.security.web.FilterChainProxy        :
Securing GET /error?cooperativaId=user-aacde5f7-400c-3693-8c81-942264e4e9b1
2026-12-09T22:38:12.001-03:00 DEBUG 9516 --- [EcoInfo] [nio-8086-exec-9] o.s.s.w.a.AnonymousAuthenticationFilter  :
Set SecurityContextHolder to anonymous SecurityContext
2026-12-09T22:38:12.001-03:00 DEBUG 9516 --- [EcoInfo] [nio-8086-exec-9] o.s.s.w.a.Http403ForbiddenEntryPoint     : Pre-authenticated entry point called. Rejecting access
  * */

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
