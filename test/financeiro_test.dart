import 'package:flutter_test/flutter_test.dart';
import 'package:infoeco_client/features/financeiro/data/models/finance_model.dart';
import 'package:infoeco_client/features/financeiro/domain/repositories/finance_repository.dart';
import 'package:infoeco_client/features/financeiro/presentation/controllers/finance_controller.dart';

void main() {
  group('Finance models', () {
    test('parses stock and paid sale distributions', () {
      final stock = EstoqueModel.fromJson({
        'materialId': 'material-1',
        'materialNome': 'Papelão',
        'unidadeMedida': 'kg',
        'quantidadeDisponivel': 12.5,
        'status': 'ATIVO',
      });
      final sale = VendaModel.fromJson({
        'id': 'sale-1',
        'materialId': 'material-1',
        'materialNome': 'Papelão',
        'unidadeMedida': 'kg',
        'quantidade': 2,
        'precoUnitario': 4.5,
        'valorBruto': 9,
        'partilha': 'INDIVIDUAL',
        'statusPagamento': 'PAGO',
        'data': '2026-07-26T12:00:00',
        'distribuicoes': [
          {'cooperadoId': 'member-1', 'valor': 9, 'status': 'PAGO'},
        ],
      });

      expect(stock.quantidadeDisponivel, 12.5);
      expect(sale.valorBruto, 9);
      expect(sale.distribuicoes.single.status, 'PAGO');
    });

    test('rejects malformed stock response', () {
      expect(
        () => EstoqueModel.fromJson({'materialId': 'm1'}),
        throwsFormatException,
      );
    });
  });

  test('reuses an idempotency key after a retryable sale failure', () async {
    final repository = _FakeFinanceRepository()..failNextSale = true;
    final controller = FinanceController(
      repository,
      cooperado: false,
      prefeitura: false,
    );

    await expectLater(
      controller.registrarVenda(
        materialId: 'material-1',
        quantidade: 1,
        precoUnitario: 3,
      ),
      throwsA(isA<StateError>()),
    );
    await controller.registrarVenda(
      materialId: 'material-1',
      quantidade: 1,
      precoUnitario: 3,
    );

    expect(repository.idempotencyKeys, hasLength(2));
    expect(repository.idempotencyKeys.first, repository.idempotencyKeys.last);
    controller.dispose();
  });
}

class _FakeFinanceRepository implements FinanceRepository {
  bool failNextSale = false;
  final List<String> idempotencyKeys = [];

  @override
  Future<List<EstoqueModel>> getEstoque() async => [];

  @override
  Future<List<VendaModel>> getVendas() async => [];

  @override
  Future<List<VendaModel>> getPartilhas({
    required bool cooperado,
    bool prefeitura = false,
  }) async =>
      [];

  @override
  Future<VendaModel> registrarVenda({
    required String materialId,
    required double quantidade,
    required double precoUnitario,
    required String idempotencyKey,
  }) async {
    idempotencyKeys.add(idempotencyKey);
    if (failNextSale) {
      failNextSale = false;
      throw StateError('Temporary request failure');
    }
    return VendaModel(
      id: 'sale-1',
      autorId: 'uid-1',
      materialId: materialId,
      materialNome: 'Papelão',
      unidadeMedida: 'kg',
      quantidade: quantidade,
      precoUnitario: precoUnitario,
      valorBruto: quantidade * precoUnitario,
      partilha: 'INDIVIDUAL',
      statusPagamento: 'PAGO',
      data: DateTime(2026, 7, 26),
      distribuicoes: const [],
    );
  }
}
