class ColetaModel {
  ColetaModel({
    this.id,
    this.userUid,
    this.cooperadoUid,
    this.materialId,
    required this.materialNome,
    required this.quantidade,
    required this.preco,
    required this.valorTotal,
    this.unidadeMedida = 'kg',
    this.partilha = 'Individual',
    this.data,
    this.partilhaRealizada = false,
  });

  final String? id;
  final String? userUid;
  final String? cooperadoUid;
  final String? materialId;
  final String materialNome;
  final double quantidade;
  final double preco;
  final double valorTotal;
  final String unidadeMedida;
  final String partilha;
  final DateTime? data;
  final bool partilhaRealizada;

  factory ColetaModel.fromJson(Map<String, dynamic> json) {
    final matObj = json['material'] is Map
        ? Map<String, dynamic>.from(json['material'])
        : null;
    final nome = (matObj?['material_name'] ??
            matObj?['nome'] ??
            json['materialNome'] ??
            json['material'] ??
            '')
        .toString();
    final qtd = (matObj?['qtd'] ??
                matObj?['quantidade'] ??
                json['quantidade'] ??
                json['qtd'] as num?)
            ?.toDouble() ??
        0.0;
    final prc =
        (matObj?['preco'] ?? json['precoUnitario'] ?? json['preco'] as num?)
                ?.toDouble() ??
            0.0;
    final vlr =
        (matObj?['valor'] ?? json['valorTotal'] ?? json['valor'] as num?)
                ?.toDouble() ??
            (qtd * prc);

    DateTime? parsedDate;
    final rawDate = json['data'] ?? json['createdAt'] ?? json['timestamp'];
    if (rawDate != null) {
      if (rawDate is String) {
        parsedDate = DateTime.tryParse(rawDate);
      } else if (rawDate is int) {
        parsedDate = DateTime.fromMillisecondsSinceEpoch(rawDate);
      }
    }

    return ColetaModel(
      id: json['id']?.toString(),
      userUid: json['user_uid']?.toString() ?? json['userUid']?.toString(),
      cooperadoUid: json['cooperadoId']?.toString() ??
          json['cooperado_uid']?.toString() ??
          json['cooperadoUid']?.toString(),
      materialId:
          json['material_id']?.toString() ?? json['materialId']?.toString(),
      materialNome: nome,
      quantidade: qtd,
      preco: prc,
      valorTotal: vlr,
      unidadeMedida: (json['unidadeMedida'] ?? 'kg').toString(),
      partilha:
          (json['partilha'] ?? matObj?['partilha'] ?? 'Individual').toString(),
      data: parsedDate,
      partilhaRealizada: json['partilha_realizada'] as bool? ??
          json['partilhaRealizada'] as bool? ??
          false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (userUid != null) 'user_uid': userUid,
      if (cooperadoUid != null) 'cooperado_uid': cooperadoUid,
      if (materialId != null) 'material_id': materialId,
      'material': {
        'material_name': materialNome,
        'qtd': quantidade,
        'preco': preco,
        'valor': valorTotal,
        'partilha': partilha,
      },
      'quantidade': quantidade,
      'preco': preco,
      'valorTotal': valorTotal,
      'precoUnitario': preco,
      'partilha': partilha,
      if (data != null) 'data': data!.toIso8601String(),
      'partilha_realizada': partilhaRealizada,
    };
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'materialId': materialId,
      'quantidade': quantidade,
    };
  }
}
