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

  Future<void> register(RegisterRequest request) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/auth/registrar'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Erro ao registrar usuário: ${response.body}');
    }
  }
}
