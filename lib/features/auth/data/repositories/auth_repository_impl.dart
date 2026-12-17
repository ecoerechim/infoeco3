import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_api_datasource.dart';
import '../datasources/auth_firebase_datasource.dart';
import '../models/login_response.dart';
import '../models/register_request.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthApiDatasource datasource;
  final AuthFirebaseDatasource? firebaseDatasource;

  AuthRepositoryImpl(this.datasource, [this.firebaseDatasource]);

  @override
  Future<LoginResponse> login({
    required String identifier,
    required String password,
  }) async {
    final loginResponse = await datasource.login(
      identifier: identifier,
      password: password,
    );
    final accessToken = loginResponse.accessToken;
    if (accessToken.isEmpty) {
      throw const FormatException(
        'A API não retornou um token de sessão válido.',
      );
    }
    final profile = await datasource.getCurrentUser(accessToken);
    return LoginResponse(
      accessToken: accessToken,
      refreshToken: loginResponse.refreshToken,
      firebaseCustomToken: '',
      nome: profile.nome.isEmpty ? loginResponse.nome : profile.nome,
      role: profile.role.isEmpty ? loginResponse.role : profile.role,
      id: profile.id ?? loginResponse.id,
      cooperativaId: profile.cooperativaId ?? loginResponse.cooperativaId,
      prefeituraId: profile.prefeituraId ?? loginResponse.prefeituraId,
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) {
    return datasource.sendPasswordResetEmail(email);
  }

  @override
  Future<void> register(RegisterRequest request) async {
    await datasource.register(request);
  }

  @override
  Future<void> verifyPhone({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String errorMessage) onVerificationFailed,
  }) async {
    throw StateError(
        'A verificação de telefone não é mais usada pelo cadastro.');
  }

  @override
  Future<void> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    throw StateError('A verificação de SMS não é mais usada pelo cadastro.');
  }
}
