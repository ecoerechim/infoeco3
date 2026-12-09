import '../../domain/repositories/presencas_repository.dart';
import '../datasources/presencas_api_datasource.dart';
import '../models/presenca_model.dart';

class PresencasRepositoryImpl implements PresencasRepository {
  PresencasRepositoryImpl(this._datasource);

  final PresencasApiDatasource _datasource;

  @override
  Future<PresencaModel> confirmarPresenca({
    required String cooperadoId,
    required String cooperativaId,
    required String data,
    required String turno,
  }) {
    return _datasource.confirmarPresenca(
      cooperadoId: cooperadoId,
      cooperativaId: cooperativaId,
      data: data,
      turno: turno,
    );
  }

  @override
  Future<List<PresencaModel>> getMinhasPresencas({
    required String cooperadoId,
    required String cooperativaId,
  }) {
    return _datasource.getMinhasPresencas(
      cooperadoId: cooperadoId,
      cooperativaId: cooperativaId,
    );
  }

  @override
  Future<List<PresencaModel>> getMinhasPresencasPorData({
    required String cooperadoId,
    required String cooperativaId,
    required String data,
  }) {
    return _datasource.getMinhasPresencasPorData(
      cooperadoId: cooperadoId,
      cooperativaId: cooperativaId,
      data: data,
    );
  }

  @override
  Future<List<PresencaModel>> getPresencasCooperativa(String cooperativaId) {
    return _datasource.getPresencasCooperativa(cooperativaId);
  }

  @override
  Future<PresencaModel> avaliarPresenca({
    required String presencaId,
    required String cooperativaId,
    required String status,
    String? observacao,
  }) {
    return _datasource.avaliarPresenca(
      presencaId: presencaId,
      cooperativaId: cooperativaId,
      status: status,
      observacao: observacao,
    );
  }
}
