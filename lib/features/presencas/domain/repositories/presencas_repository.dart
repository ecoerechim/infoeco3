import '../../data/models/presenca_model.dart';

abstract class PresencasRepository {
  Future<PresencaModel> confirmarPresenca({
    required String cooperadoId,
    required String cooperativaId,
    required String data,
    required String turno,
  });

  Future<List<PresencaModel>> getMinhasPresencas({
    required String cooperadoId,
    required String cooperativaId,
  });

  Future<List<PresencaModel>> getMinhasPresencasPorData({
    required String cooperadoId,
    required String cooperativaId,
    required String data,
  });

  Future<List<PresencaModel>> getPresencasCooperativa(String cooperativaId);

  Future<PresencaModel> avaliarPresenca({
    required String presencaId,
    required String cooperativaId,
    required String status,
    String? observacao,
  });
}
