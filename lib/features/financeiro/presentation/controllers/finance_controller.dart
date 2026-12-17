import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../../core/network/authenticated_api_client.dart';
import '../../data/models/finance_model.dart';
import '../../domain/repositories/finance_repository.dart';

class FinanceController extends ChangeNotifier {
  FinanceController(
    this._repository, {
    required this.cooperado,
    required this.prefeitura,
  });

  final FinanceRepository _repository;
  final bool cooperado;
  final bool prefeitura;
  final Random _random = Random.secure();

  bool isLoading = false;
  String? errorMessage;
  List<EstoqueModel> estoque = [];
  List<VendaModel> vendas = [];
  List<VendaModel> partilhas = [];
  String? _pendingIdempotencyKey;

  String _newIdempotencyKey() => List<int>.generate(16, (_) => _random.nextInt(256))
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();

  String get _idempotencyKey =>
      _pendingIdempotencyKey ??= _newIdempotencyKey();

  String _formatError(Object error) {
    if (error is ApiException) return error.message;
    return error.toString();
  }

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      if (cooperado || prefeitura) {
        partilhas = await _repository.getPartilhas(
          cooperado: cooperado,
          prefeitura: prefeitura,
        );
      } else {
        estoque = await _repository.getEstoque();
        vendas = await _repository.getVendas();
        partilhas = await _repository.getPartilhas(cooperado: false);
      }
    } catch (error) {
      errorMessage = _formatError(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<VendaModel> registrarVenda({
    required String materialId,
    required double quantidade,
    required double precoUnitario,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.registrarVenda(
        materialId: materialId,
        quantidade: quantidade,
        precoUnitario: precoUnitario,
        idempotencyKey: _idempotencyKey,
      );
      _pendingIdempotencyKey = null;
      await load();
      return result;
    } catch (error) {
      errorMessage = _formatError(error);
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
