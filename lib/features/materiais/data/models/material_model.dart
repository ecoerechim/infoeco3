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
        return MaterialStatus.ativo;
    }
  }
}

class MaterialModel {
  MaterialModel({
    this.id,
    required this.nome,
    required this.preco,
    required this.partilha,
    this.status = MaterialStatus.ativo,
  });

  final String? id;
  final String nome;
  final double preco;
  final String partilha;
  final MaterialStatus status;

  factory MaterialModel.fromJson(Map<String, dynamic> json) {
    return MaterialModel(
      id: json['id']?.toString(),
      nome: (json['nome'] ?? '').toString(),
      preco: (json['preco'] as num?)?.toDouble() ?? 0.0,
      partilha: (json['partilha'] ?? 'Individual').toString(),
      status: MaterialStatusExtension.fromValue(
        json['status'] ?? json['situacao'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'nome': nome,
      'preco': preco,
      'partilha': partilha,
      'status': status == MaterialStatus.ativo ? 'ATIVO' : 'INATIVO',
    };
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'nome': nome,
      'preco': preco,
      'partilha': partilha,
      'status': 'ATIVO',
    };
  }
}
