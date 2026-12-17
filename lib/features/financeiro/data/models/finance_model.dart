class EstoqueModel {
  const EstoqueModel({
    required this.materialId,
    required this.materialNome,
    required this.unidadeMedida,
    required this.quantidadeDisponivel,
    required this.status,
  });

  final String materialId;
  final String materialNome;
  final String unidadeMedida;
  final double quantidadeDisponivel;
  final String status;

  factory EstoqueModel.fromJson(Map<String, dynamic> json) {
    final quantity = json['quantidadeDisponivel'];
    if (json['materialId'] == null ||
        json['materialNome'] == null ||
        json['status'] == null ||
        quantity is! num) {
      throw const FormatException('Resposta da API contém estoque inválido.');
    }
    return EstoqueModel(
      materialId: json['materialId'].toString(),
      materialNome: json['materialNome'].toString(),
      unidadeMedida: (json['unidadeMedida'] ?? '').toString(),
      quantidadeDisponivel: quantity.toDouble(),
      status: (json['status'] ?? '').toString(),
    );
  }
}

class DistribuicaoModel {
  const DistribuicaoModel({
    required this.cooperadoId,
    required this.valor,
    required this.status,
  });

  final String cooperadoId;
  final double valor;
  final String status;

  factory DistribuicaoModel.fromJson(Map<String, dynamic> json) {
    final value = json['valor'];
    if (json['cooperadoId'] == null || value is! num) {
      throw const FormatException('Resposta da API contém distribuição inválida.');
    }
    return DistribuicaoModel(
      cooperadoId: json['cooperadoId'].toString(),
      valor: value.toDouble(),
      status: (json['status'] ?? '').toString(),
    );
  }
}

class VendaModel {
  const VendaModel({
    required this.id,
    required this.autorId,
    required this.materialId,
    required this.materialNome,
    required this.unidadeMedida,
    required this.quantidade,
    required this.precoUnitario,
    required this.valorBruto,
    required this.partilha,
    required this.statusPagamento,
    required this.data,
    required this.distribuicoes,
  });

  final String id;
  final String? autorId;
  final String materialId;
  final String materialNome;
  final String unidadeMedida;
  final double quantidade;
  final double precoUnitario;
  final double valorBruto;
  final String partilha;
  final String statusPagamento;
  final DateTime data;
  final List<DistribuicaoModel> distribuicoes;

  factory VendaModel.fromJson(Map<String, dynamic> json) {
    final quantity = json['quantidade'];
    final unitPrice = json['precoUnitario'];
    final gross = json['valorBruto'];
    final rawDate = json['data'];
    final rawShares = json['distribuicoes'];
    if (json['id'] == null ||
        json['materialId'] == null ||
        json['materialNome'] == null ||
        quantity is! num ||
        unitPrice is! num ||
        gross is! num ||
        rawDate is! String ||
        rawShares is! List) {
      throw const FormatException('Resposta da API contém histórico financeiro inválido.');
    }
    final parsedDate = DateTime.tryParse(rawDate);
    if (parsedDate == null) {
      throw const FormatException('Data financeira inválida na resposta da API.');
    }
    return VendaModel(
      id: json['id'].toString(),
      autorId: json['autorId']?.toString(),
      materialId: json['materialId'].toString(),
      materialNome: json['materialNome'].toString(),
      unidadeMedida: (json['unidadeMedida'] ?? '').toString(),
      quantidade: quantity.toDouble(),
      precoUnitario: unitPrice.toDouble(),
      valorBruto: gross.toDouble(),
      partilha: (json['partilha'] ?? '').toString(),
      statusPagamento: (json['statusPagamento'] ?? '').toString(),
      data: parsedDate,
      distribuicoes: rawShares
          .whereType<Map>()
          .map((item) => DistribuicaoModel.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .toList(growable: false),
    );
  }
}
