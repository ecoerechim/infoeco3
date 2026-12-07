import 'package:flutter/foundation.dart';
import '../../data/models/presenca_model.dart';
import '../../domain/repositories/presencas_repository.dart';

class PresencasController extends ChangeNotifier {
  PresencasController(this._repository);

  final PresencasRepository _repository;

  List<PresencaModel> presencas = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> loadMinhasPresencas({
    required String cooperadoId,
    required String cooperativaId,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      presencas = await _repository.getMinhasPresencas(
        cooperadoId: cooperadoId,
        cooperativaId: cooperativaId,
      );
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadPresencasCooperativa(String cooperativaId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      presencas = await _repository.getPresencasCooperativa(cooperativaId);
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<PresencaModel?> confirmarPresenca({
    required String cooperadoId,
    required String cooperativaId,
    required String data,
    required String turno,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.confirmarPresenca(
        cooperadoId: cooperadoId,
        cooperativaId: cooperativaId,
        data: data,
        turno: turno,
      );
      await loadMinhasPresencas(
        cooperadoId: cooperadoId,
        cooperativaId: cooperativaId,
      );
      return result;
    } catch (e) {
      errorMessage = e.toString();
      notifyListeners();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> avaliarPresenca({
    required String presencaId,
    required String cooperativaId,
    required String status,
    String? observacao,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.avaliarPresenca(
        presencaId: presencaId,
        cooperativaId: cooperativaId,
        status: status,
        observacao: observacao,
      );
      await loadPresencasCooperativa(cooperativaId);
    } catch (e) {
      errorMessage = e.toString();
      notifyListeners();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
