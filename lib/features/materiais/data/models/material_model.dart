enum MaterialStatus { ativo, inativo }

extension MaterialStatusExtension on MaterialStatus {
  String get label {
    switch (this) {
      case MaterialStatus.ativo:
        return 'Ativo';
      case MaterialStatus.inativo:
        return 'Inativo';
    }
  }

  static MaterialStatus fromValue(dynamic value) {
    switch ((value ?? '').toString().toLowerCase()) {
      case 'ativo':
      case 'active':
        return MaterialStatus.ativo;
      case 'inativo':
      case 'inactive':
        return MaterialStatus.inativo;
      default:
        throw FormatException('Status de material inválido: $value');
    }
  }
}

class MaterialModel {
  MaterialModel({
    this.id,
    required this.nome,
    required this.preco,
    required this.partilha,
    this.descricao = '',
    this.unidadeMedida = 'kg',
    this.status = MaterialStatus.ativo,
  });

  final String? id;
  final String nome;
  final double preco;
  final String partilha;
  final String descricao;
  final String unidadeMedida;
  final MaterialStatus status;

  factory MaterialModel.fromJson(Map<String, dynamic> json) {
    final rawPreco = json['preco'] ?? json['precoSugerido'];
    if (json['nome'] == null || rawPreco is! num) {
      throw const FormatException('Resposta da API contém material inválido.');
    }
    return MaterialModel(
      id: json['id']?.toString(),
      nome: json['nome'].toString(),
      preco: rawPreco.toDouble(),
      partilha: (json['partilha'] ?? 'INDIVIDUAL').toString(),
      descricao: (json['descricao'] ?? '').toString(),
      unidadeMedida: (json['unidadeMedida'] ?? 'kg').toString(),
      status: MaterialStatusExtension.fromValue(
        json['status'] ?? json['situacao'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'nome': nome,
      'descricao': descricao,
      'unidadeMedida': unidadeMedida,
      'precoSugerido': preco,
      'partilha': partilha,
      'status': status == MaterialStatus.ativo ? 'ATIVO' : 'INATIVO',
    };
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'nome': nome,
      'descricao': descricao,
      'unidadeMedida': unidadeMedida,
      'precoSugerido': preco,
      'partilha': partilha,
    };
  }
}
