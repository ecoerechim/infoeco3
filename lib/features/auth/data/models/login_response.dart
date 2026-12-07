class LoginResponse {
  final String accessToken;
  final String refreshToken;
  final String firebaseCustomToken;
  final String nome;
  final String role;
  final String? id;
  final String? cooperativaId;
  final String? prefeituraId;

  LoginResponse({
    required this.accessToken,
    required this.refreshToken,
    this.firebaseCustomToken = '',
    required this.nome,
    required this.role,
    this.id,
    this.cooperativaId,
    this.prefeituraId,
  });

  factory LoginResponse.fromJson(
    Map<String, dynamic> json, {
    String? accessToken,
  }) {
    final token =
        accessToken ?? (json['accessToken'] ?? json['token'] ?? '').toString();
    final refreshToken =
        (json['refreshToken'] ?? json['refresh_token'] ?? '').toString();
    final role = (json['role'] ?? '').toString().toLowerCase();

    return LoginResponse(
      accessToken: token,
      refreshToken: refreshToken,
      firebaseCustomToken: (json['firebaseCustomToken'] ?? '').toString(),
      nome: (json['nome'] ?? json['name'] ?? '').toString(),
      role: role,
      id: json['id']?.toString(),
      cooperativaId: json['cooperativaId']?.toString(),
      prefeituraId: json['prefeituraId']?.toString(),
    );
  }
}
