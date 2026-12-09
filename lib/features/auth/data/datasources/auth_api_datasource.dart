import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/login_response.dart';
import '../models/register_request.dart';

class AuthApiDatasource {
  AuthApiDatasource(this.baseUrl, {http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _httpClient;

  Future<LoginResponse> login({
    required String identifier,
    required String password,
  }) async {
    final body = jsonEncode({
      'email': identifier,
      'password': password,
    });

    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: body,
    );

    if (response.statusCode != 200) {
      throw Exception(
          'Erro no login (${response.statusCode}): ${response.body}');
    }

    return LoginResponse.fromJson(
      jsonDecode(response.body),
    );
  }

  Future<LoginResponse> getCurrentUser(String idToken) async {
    final response = await _httpClient.get(
      Uri.parse('$baseUrl/api/auth/me'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Não foi possível carregar o perfil (${response.statusCode}): ${response.body}',
      );
    }

    final body = jsonDecode(response.body);
    if (body is! Map<String, dynamic>) {
      throw const FormatException('Resposta de perfil inválida.');
    }
    return LoginResponse.fromJson(body, accessToken: idToken);
  }

  String _extractErrorMessage(String body) {
    if (body.trim().isEmpty) return '';
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return (decoded['message'] ?? decoded['error'] ?? '').toString();
      }
      return decoded is String ? decoded : body;
    } catch (_) {
      return body;
    }
  }

  Future<void> changePassword({
    required String accessToken,
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/auth/senha/trocar'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({
        'senhaAtual': currentPassword,
        'novaSenha': newPassword,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response.body).isEmpty
          ? 'Não foi possível alterar a senha.'
          : _extractErrorMessage(response.body));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/auth/senha/redefinir'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email.trim()}),
    );
    if (response.statusCode != 200 && response.statusCode != 202) {
      throw Exception(_extractErrorMessage(response.body).isEmpty
          ? 'Não foi possível solicitar a redefinição da senha.'
          : _extractErrorMessage(response.body));
    }
  }

  Future<void> register(RegisterRequest request) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/auth/registrar'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      final message = _extractErrorMessage(response.body);
      throw Exception(
          message.isEmpty ? 'Não foi possível cadastrar o usuário.' : message);
    }
  }
}
