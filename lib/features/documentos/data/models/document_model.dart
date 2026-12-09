class DocumentModel {
  const DocumentModel({
    required this.id,
    required this.fileName,
    required this.type,
    required this.contentType,
    required this.ownerId,
    required this.status,
    this.cooperativeId,
    this.cityId,
    this.sentAt,
    this.validUntil,
    this.reviewNote,
  });

  final String id;
  final String fileName;
  final String type;
  final String contentType;
  final String ownerId;
  final String status;
  final String? cooperativeId;
  final String? cityId;
  final String? sentAt;
  final String? validUntil;
  final String? reviewNote;

  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    if (id == null || id.isEmpty) {
      throw const FormatException('Documento sem identificador.');
    }
    return DocumentModel(
      id: id,
      fileName: (json['nomeArquivo'] ?? 'documento').toString(),
      type: (json['tipo'] ?? 'Documento').toString(),
      contentType: (json['contentType'] ?? '').toString(),
      ownerId: (json['proprietarioId'] ?? '').toString(),
      status: (json['status'] ?? 'PENDENTE').toString(),
      cooperativeId: json['cooperativaId']?.toString(),
      cityId: json['prefeituraId']?.toString(),
      sentAt: json['enviadoEm']?.toString(),
      validUntil: json['validade']?.toString(),
      reviewNote: json['observacao']?.toString(),
    );
  }
}
