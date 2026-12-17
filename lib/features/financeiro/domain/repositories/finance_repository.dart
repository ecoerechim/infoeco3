import '../../data/models/finance_model.dart';

abstract class FinanceRepository {
  Future<List<EstoqueModel>> getEstoque();
  Future<VendaModel> registrarVenda({
    required String materialId,
    required double quantidade,
    required double precoUnitario,
    required String idempotencyKey,
  });
  Future<List<VendaModel>> getVendas();
  Future<List<VendaModel>> getPartilhas({
    required bool cooperado,
    bool prefeitura = false,
  });
}
