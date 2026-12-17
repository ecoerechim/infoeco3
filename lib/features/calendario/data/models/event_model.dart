class EventModel {
  const EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.startAt,
    required this.endAt,
    required this.createdBy,
    required this.attendanceConfirmed,
    this.cooperativeId,
    this.cityId,
  });

  final String id;
  final String title;
  final String description;
  final DateTime startAt;
  final DateTime endAt;
  final String createdBy;
  final bool attendanceConfirmed;
  final String? cooperativeId;
  final String? cityId;

  factory EventModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    if (id == null || id.isEmpty) {
      throw const FormatException('Evento sem identificador.');
    }
    return EventModel(
      id: id,
      title: (json['titulo'] ?? '').toString(),
      description: (json['descricao'] ?? '').toString(),
      startAt: DateTime.parse(json['inicio'].toString()).toLocal(),
      endAt: DateTime.parse(json['fim'].toString()).toLocal(),
      createdBy: (json['criadoPor'] ?? '').toString(),
      attendanceConfirmed: json['presencaConfirmada'] == true,
      cooperativeId: json['cooperativaId']?.toString(),
      cityId: json['prefeituraId']?.toString(),
    );
  }
}
