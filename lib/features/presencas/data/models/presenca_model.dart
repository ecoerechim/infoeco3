enum StatusPresenca { pendente, confirmado, rejeitado, ausente }

extension StatusPresencaExtension on StatusPresenca {
  String get value {
    switch (this) {
      case StatusPresenca.confirmado:
        return 'CONFIRMADO';
      case StatusPresenca.rejeitado:
        return 'REJEITADO';
      case StatusPresenca.ausente:
        return 'AUSENTE';
      case StatusPresenca.pendente:
      default:
        return 'PENDENTE';
    }
  }

  String get label {
    switch (this) {
      case StatusPresenca.confirmado:
        return 'Confirmado';
      case StatusPresenca.rejeitado:
        return 'Rejeitado';
      case StatusPresenca.ausente:
        return 'Ausente';
      case StatusPresenca.pendente:
      default:
        return 'Pendente';
    }
  }

  static StatusPresenca fromValue(dynamic value) {
    if (value == null) return StatusPresenca.pendente;
    final str = value.toString().toUpperCase();
    if (str.contains('CONFIRMAD')) return StatusPresenca.confirmado;
    if (str.contains('REJEITAD')) return StatusPresenca.rejeitado;
    if (str.contains('AUSENTE')) return StatusPresenca.ausente;
    return StatusPresenca.pendente;
  }
}

class PresencaModel {
  PresencaModel({
    this.id,
    required this.cooperativaId,
    required this.cooperadoId,
    required this.data,
    required this.turno,
    this.confirmadoPeloCooperado = true,
    this.confirmadoPelaCooperativa = false,
    this.status = StatusPresenca.pendente,
    this.observacaoCooperativa,
    this.nomeCooperado,
  });

  final String? id;
  final String cooperativaId;
  final String cooperadoId;
  final String data;
  final String turno;
  final bool confirmadoPeloCooperado;
  final bool confirmadoPelaCooperativa;
  final StatusPresenca status;
  final String? observacaoCooperativa;
  final String? nomeCooperado;

  factory PresencaModel.fromJson(Map<String, dynamic> json) {
    return PresencaModel(
      id: json['id']?.toString(),
      cooperativaId: (json['cooperativaId'] ?? json['cooperativa_id'] ?? '').toString(),
      cooperadoId: (json['cooperadoId'] ?? json['cooperado_id'] ?? '').toString(),
      data: (json['data'] ?? '').toString(),
      turno: (json['turno'] ?? '').toString(),
      confirmadoPeloCooperado: json['confirmadoPeloCooperado'] as bool? ?? true,
      confirmadoPelaCooperativa: json['confirmadoPelaCooperativa'] as bool? ?? false,
      status: StatusPresencaExtension.fromValue(json['status']),
      observacaoCooperativa: json['observacaoCooperativa']?.toString(),
      nomeCooperado: json['nome']?.toString() ?? json['nomeCooperado']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'cooperativaId': cooperativaId,
      'cooperadoId': cooperadoId,
      'data': data,
      'turno': turno,
      'confirmadoPeloCooperado': confirmadoPeloCooperado,
      'confirmadoPelaCooperativa': confirmadoPelaCooperativa,
      'status': status.value,
      if (observacaoCooperativa != null) 'observacaoCooperativa': observacaoCooperativa,
    };
  }
}
