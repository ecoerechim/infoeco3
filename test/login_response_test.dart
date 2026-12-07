import 'package:flutter_test/flutter_test.dart';
import 'package:infoeco_client/features/auth/data/models/login_response.dart';

void main() {
  group('LoginResponse', () {
    test('accepts accessToken from the API response', () {
      final response = LoginResponse.fromJson({
        'accessToken': 'signed-token',
        'role': 'PREFEITURA',
      });

      expect(response.accessToken, 'signed-token');
      expect(response.role, 'prefeitura');
    });

    test('accepts token as an alias for accessToken', () {
      final response = LoginResponse.fromJson({'token': 'signed-token'});

      expect(response.accessToken, 'signed-token');
    });

    test('accepts the current backend response without a token', () {
      final response = LoginResponse.fromJson({
        'nome': 'Prefeitura Teste',
        'role': 'PREFEITURA',
      });

      expect(response.accessToken, isEmpty);
      expect(response.nome, 'Prefeitura Teste');
      expect(response.role, 'prefeitura');
    });

    test('reads the Firebase custom token returned by API login', () {
      final response = LoginResponse.fromJson({
        'firebaseCustomToken': 'firebase-custom-token',
        'role': 'COOPERADO',
      });

      expect(response.firebaseCustomToken, 'firebase-custom-token');
      expect(response.accessToken, isEmpty);
    });
  });
}
