import '../../domain/repositories/finance_repository.dart';
import '../datasources/finance_api_datasource.dart';
import '../models/finance_model.dart';

class FinanceRepositoryImpl implements FinanceRepository {
  FinanceRepositoryImpl(this._datasource);

  final FinanceApiDatasource _datasource;

  @override
  Future<List<EstoqueModel>> getEstoque() => _datasource.getEstoque();

  @override
  Future<VendaModel> registrarVenda({
    required String materialId,
    required double quantidade,
    required double precoUnitario,
    required String idempotencyKey,
  }) =>
      _datasource.registrarVenda(
        materialId: materialId,
        quantidade: quantidade,
        precoUnitario: precoUnitario,
        idempotencyKey: idempotencyKey,
      );

  @override
  Future<List<VendaModel>> getVendas() => _datasource.getVendas();

  @override
  Future<List<VendaModel>> getPartilhas({
    required bool cooperado,
    bool prefeitura = false,
  }) =>
      _datasource.getPartilhas(cooperado: cooperado, prefeitura: prefeitura);
}
