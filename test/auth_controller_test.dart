import 'package:flutter_test/flutter_test.dart';
import 'package:infoeco_client/core/storage/session_storage.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';
import 'package:infoeco_client/features/auth/data/models/login_response.dart';
import 'package:infoeco_client/features/auth/data/models/register_request.dart';
import 'package:infoeco_client/features/auth/domain/repositories/auth_repository.dart';
import 'package:infoeco_client/features/auth/domain/usecases/register_use_case.dart';
import 'package:infoeco_client/features/auth/domain/usecases/sign_in_use_case.dart';
import 'package:infoeco_client/features/auth/presentation/controllers/auth_controller.dart';
import 'package:infoeco_client/features/auth/presentation/states/auth_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.loginResponse);

  final LoginResponse loginResponse;
  String? identifier;
  String? password;

  @override
  Future<LoginResponse> login({
    required String identifier,
    required String password,
  }) async {
    this.identifier = identifier;
    this.password = password;
    return loginResponse;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> register(RegisterRequest request) async {}

  @override
  Future<void> verifyPhone({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String errorMessage) onVerificationFailed,
  }) async {}

  @override
  Future<void> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('stores Firebase token and server profile after login', () async {
    final repository = _FakeAuthRepository(LoginResponse(
      accessToken: 'firebase-id-token',
      refreshToken: '',
      nome: 'Cooperado',
      role: 'cooperado',
      id: 'user-1',
      cooperativaId: 'coop-1',
    ));
    final controller = AuthController(
      SignInUseCase(repository),
      RegisterUseCase(repository),
      TokenStorage(),
    );

    await controller.login('123.456.789-00', 'secret');

    expect(controller.state.status, AuthStatus.authenticated);
    expect(repository.identifier, '123.456.789-00');
    expect(repository.password, 'secret');
    expect(await TokenStorage().getToken(), 'firebase-id-token');
    expect(await SessionStorage().getUserId(), 'user-1');
    expect(await SessionStorage().getUserRole(), 'cooperado');
    expect(await SessionStorage().getCooperativaId(), 'coop-1');
    expect(await SessionStorage().getCooperadoId(), 'user-1');
  });

  test('does not create a session when login response has no ID token',
      () async {
    final repository = _FakeAuthRepository(LoginResponse(
      accessToken: '',
      refreshToken: '',
      nome: 'Pessoa',
      role: 'cooperado',
      id: 'user-1',
    ));
    final controller = AuthController(
      SignInUseCase(repository),
      RegisterUseCase(repository),
      TokenStorage(),
    );

    await controller.login('cpf', 'secret');

    expect(controller.state.status, AuthStatus.error);
    expect(controller.state.errorMessage, contains('sessão'));
    expect(await TokenStorage().getToken(), isNull);
    expect(await SessionStorage().getUserId(), isNull);
  });
}
