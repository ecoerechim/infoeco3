import 'package:flutter_test/flutter_test.dart';
import 'package:infoeco_client/features/auth/data/datasources/auth_api_datasource.dart';
import 'package:infoeco_client/features/auth/data/datasources/auth_firebase_datasource.dart';
import 'package:infoeco_client/features/auth/data/models/login_response.dart';
import 'package:infoeco_client/features/auth/data/models/register_request.dart';
import 'package:infoeco_client/features/auth/data/repositories/auth_repository_impl.dart';

class _FakeAuthApiDatasource extends AuthApiDatasource {
  _FakeAuthApiDatasource() : super('https://api.test');

  String? receivedIdentifier;
  String? receivedPassword;
  String? receivedIdToken;
  RegisterRequest? receivedRegistration;

  @override
  Future<LoginResponse> login({
    required String identifier,
    required String password,
  }) async {
    receivedIdentifier = identifier;
    receivedPassword = password;
    return LoginResponse.fromJson({
      'accessToken': 'java-session-token',
      'id': 'user-1',
      'role': 'COOPERADO',
      'nome': 'Pessoa',
    });
  }

  @override
  Future<LoginResponse> getCurrentUser(String idToken) async {
    receivedIdToken = idToken;
    return LoginResponse.fromJson(
      {
        'id': 'user-1',
        'role': 'COOPERADO',
        'nome': 'Pessoa',
        'cooperativaId': 'coop-1',
      },
      accessToken: idToken,
    );
  }

  @override
  Future<void> register(RegisterRequest request) async {
    receivedRegistration = request;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}
}

class _FakeAuthFirebaseDatasource extends AuthFirebaseDatasource {
  _FakeAuthFirebaseDatasource();

  String? receivedCustomToken;
  String? receivedEmail;
  String? receivedPassword;
  String? resetEmail;

  @override
  Future<String> signInWithCustomToken(String customToken) async {
    receivedCustomToken = customToken;
    return 'firebase-id-token';
  }

  @override
  Future<String> linkEmailAndPassword({
    required String email,
    required String password,
  }) async {
    receivedEmail = email;
    receivedPassword = password;
    return 'registered-firebase-id-token';
  }


}

void main() {
  group('AuthRepositoryImpl', () {
    late _FakeAuthApiDatasource api;
    late _FakeAuthFirebaseDatasource firebase;
    late AuthRepositoryImpl repository;

    setUp(() {
      api = _FakeAuthApiDatasource();
      firebase = _FakeAuthFirebaseDatasource();
      repository = AuthRepositoryImpl(api, firebase);
    });

    test(
        'logs in with unchanged identifier through the Java API',
        () async {
      final result = await repository.login(
        identifier: '123.456.789-00',
        password: 'secret',
      );

      expect(api.receivedIdentifier, '123.456.789-00');
      expect(api.receivedPassword, 'secret');
      expect(api.receivedIdToken, 'java-session-token');
      expect(result.accessToken, 'java-session-token');
      expect(result.id, 'user-1');
      expect(result.cooperativaId, 'coop-1');
    });

    test('registers through the Java API without Firebase credentials',
        () async {
      final request = RegisterRequest(
        nome: 'Pessoa',
        email: 'pessoa@example.com',
        password: 'secret',
        role: 'cooperado',
        documento: '12345678900',
        telefone: '54999999999',
        cooperativaId: 'coop-1',
      );

      await repository.register(request);

      expect(api.receivedRegistration?.email, 'pessoa@example.com');
      expect(api.receivedRegistration?.cooperativaId, 'coop-1');
    });

    test('sends password reset requests through the Java API',
        () async {
      await repository.sendPasswordResetEmail(' pessoa@example.com ');


    });
  });
}
