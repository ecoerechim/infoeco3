class RegisterRequest {
  final String nome;
  final String email;
  final String password;
  final String role;
  final String documento; // CPF ou CNPJ
  final String telefone;
  final String? prefeituraNome;
  final String? prefeituraId;
  final String? cooperativaId;
  final String? cooperativaNome;
  final String? endereco;
  final String? idToken;

  RegisterRequest({
    required this.nome,
    required this.email,
    required this.password,
    required this.role,
    required this.documento,
    required this.telefone,
    this.prefeituraNome,
    this.prefeituraId,
    this.cooperativaId,
    this.cooperativaNome,
    this.endereco,
    this.idToken,
  });

  RegisterRequest copyWith({String? idToken}) {
    return RegisterRequest(
      nome: nome,
      email: email,
      password: password,
      role: role,
      documento: documento,
      telefone: telefone,
      prefeituraNome: prefeituraNome,
      prefeituraId: prefeituraId,
      cooperativaId: cooperativaId,
      cooperativaNome: cooperativaNome,
      endereco: endereco,
      idToken: idToken ?? this.idToken,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'nome': nome,
      'email': email,
      'password': password,
      'role': role.toUpperCase(),
      'documento': documento,
      'telefone': telefone,
    };

    if (idToken != null && idToken!.trim().isNotEmpty) {
      map['idToken'] = idToken!.trim();
    }

    if (prefeituraNome != null && prefeituraNome!.trim().isNotEmpty) {
      map['prefeituraNome'] = prefeituraNome!.trim();
      map['nomePrefeitura'] = prefeituraNome!.trim();
    }
    if (prefeituraId != null && prefeituraId!.trim().isNotEmpty) {
      map['prefeituraId'] = prefeituraId!.trim();
    }
    if (cooperativaId != null && cooperativaId!.trim().isNotEmpty) {
      map['cooperativaId'] = cooperativaId!.trim();
    }
    if (cooperativaNome != null && cooperativaNome!.trim().isNotEmpty) {
      map['cooperativaNome'] = cooperativaNome!.trim();
    }
    if (endereco != null && endereco!.trim().isNotEmpty) {
      map['endereco'] = endereco!.trim();
    }

    return map;
  }
}
