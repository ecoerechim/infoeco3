import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/authenticated_api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../../data/datasources/finance_api_datasource.dart';
import '../../data/models/finance_model.dart';
import '../../data/repositories/finance_repository_impl.dart';
import '../controllers/finance_controller.dart';

class FinancePage extends StatelessWidget {
  const FinancePage({
    super.key,
    this.cooperativaId,
    this.cooperado = false,
    this.prefeitura = false,
  });

  final String? cooperativaId;
  final bool cooperado;
  final bool prefeitura;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => FinanceController(
        FinanceRepositoryImpl(
          FinanceApiDatasource(
            AuthenticatedApiClient(context.read<TokenStorage>()),
            cooperativaId: cooperativaId,
          ),
        ),
        cooperado: cooperado,
        prefeitura: prefeitura,
      )..load(),
      child: _FinancePageView(cooperado: cooperado, prefeitura: prefeitura),
    );
  }
}

class _FinancePageView extends StatelessWidget {
  const _FinancePageView({required this.cooperado, required this.prefeitura});

  final bool cooperado;
  final bool prefeitura;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(cooperado
            ? 'Minhas partilhas'
            : prefeitura
                ? 'Histórico financeiro'
                : 'Vendas e estoque'),
      ),
      floatingActionButton: cooperado || prefeitura
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openSaleDialog(context),
              icon: const Icon(Icons.point_of_sale),
              label: const Text('Registrar venda'),
            ),
      body: Consumer<FinanceController>(
        builder: (context, controller, _) {
          if (controller.isLoading &&
              controller.estoque.isEmpty &&
              controller.vendas.isEmpty &&
              controller.partilhas.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.errorMessage != null &&
              controller.estoque.isEmpty &&
              controller.vendas.isEmpty &&
              controller.partilhas.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(controller.errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: controller.load,
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: controller.load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                if (controller.errorMessage != null)
                  _ErrorBanner(message: controller.errorMessage!),
                if (!cooperado && !prefeitura) ...[
                  _SectionTitle(title: 'Estoque disponível'),
                  if (controller.estoque.isEmpty)
                    const _EmptyMessage(message: 'Nenhum material cadastrado.'),
                  ...controller.estoque.map(_stockCard),
                  _SectionTitle(title: 'Vendas recentes'),
                  if (controller.vendas.isEmpty)
                    const _EmptyMessage(message: 'Nenhuma venda registrada.'),
                  ...controller.vendas.map(_saleCard),
                  _SectionTitle(title: 'Partilhas pagas'),
                  if (controller.partilhas.isEmpty)
                    const _EmptyMessage(message: 'Nenhuma partilha registrada.'),
                  ...controller.partilhas.map(
                    (item) => _financialCard(item, personal: false),
                  ),
                ] else ...[
                  if (controller.partilhas.isEmpty)
                    const _EmptyMessage(message: 'Nenhuma partilha registrada.'),
                  ...controller.partilhas.map(
                    (item) => _financialCard(item, personal: cooperado),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _stockCard(EstoqueModel item) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.inventory_2_outlined),
        title: Text(item.materialNome),
        subtitle: Text('${item.status} • ${item.unidadeMedida}'),
        trailing: Text(
          '${_quantity(item.quantidadeDisponivel)} ${item.unidadeMedida}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _saleCard(VendaModel item) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.sell_outlined),
        title: Text(item.materialNome),
        subtitle: Text(
          '${_date(item.data)} • ${_quantity(item.quantidade)} ${item.unidadeMedida} '
          '× R\$ ${item.precoUnitario.toStringAsFixed(2)}',
        ),
        trailing: Text(
          'R\$ ${item.valorBruto.toStringAsFixed(2)}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _financialCard(VendaModel item, {required bool personal}) {
    final distributions = item.distribuicoes;
    final value = distributions.fold<double>(0, (sum, item) => sum + item.valor);
    final title = personal
        ? 'Recebido: R\$ ${value.toStringAsFixed(2)}'
        : 'Distribuído: R\$ ${value.toStringAsFixed(2)}';
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.account_balance_wallet_outlined),
        title: Text(item.materialNome),
        subtitle: Text('${_date(item.data)} • ${item.statusPagamento}'),
        trailing: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        children: [
          for (final distribution in distributions)
            ListTile(
              dense: true,
              title: Text(personal ? 'Valor da minha partilha' : distribution.cooperadoId),
              trailing: Text('R\$ ${distribution.valor.toStringAsFixed(2)}'),
              subtitle: Text(distribution.status),
            ),
        ],
      ),
    );
  }

  Future<void> _openSaleDialog(BuildContext context) async {
    final controller = context.read<FinanceController>();
    final materials = controller.estoque
        .where((item) =>
            item.status.toUpperCase() == 'ATIVO' &&
            item.quantidadeDisponivel > 0)
        .toList();
    if (materials.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não há materiais ativos com estoque disponível.')),
      );
      return;
    }

    final quantityController = TextEditingController();
    final priceController = TextEditingController();
    String selectedMaterial = materials.first.materialId;
    String? formError;
    bool saving = false;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Registrar venda'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedMaterial,
                  decoration: const InputDecoration(labelText: 'Material'),
                  items: materials
                      .map((item) => DropdownMenuItem(
                            value: item.materialId,
                            child: Text(
                              '${item.materialNome} (${_quantity(item.quantidadeDisponivel)} ${item.unidadeMedida})',
                            ),
                          ))
                      .toList(),
                  onChanged: saving
                      ? null
                      : (value) => setDialogState(() {
                            if (value != null) selectedMaterial = value;
                          }),
                ),
                TextField(
                  controller: quantityController,
                  enabled: !saving,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Quantidade vendida'),
                ),
                TextField(
                  controller: priceController,
                  enabled: !saving,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Preço de venda por unidade (R\$)',
                  ),
                ),
                if (formError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      formError!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final quantity = _parseNumber(quantityController.text);
                      final price = _parseNumber(priceController.text);
                      final material = materials.firstWhere(
                        (item) => item.materialId == selectedMaterial,
                      );
                      if (quantity == null ||
                          price == null ||
                          quantity < 0.000001 ||
                          quantity > 1000000 ||
                          price < 0.000001 ||
                          price > 1000000000 ||
                          quantity * price < 0.01 ||
                          quantity > material.quantidadeDisponivel) {
                        setDialogState(() {
                          formError =
                              'Informe quantidade/preço válidos, valor mínimo de R\$ 0,01 e quantidade dentro do estoque.';
                        });
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        formError = null;
                      });
                      try {
                        await controller.registrarVenda(
                          materialId: selectedMaterial,
                          quantidade: quantity,
                          precoUnitario: price,
                        );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, true);
                        }
                      } catch (error) {
                        if (dialogContext.mounted) {
                          setDialogState(() {
                            saving = false;
                            formError = error.toString();
                          });
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Confirmar'),
            ),
          ],
        ),
      ),
    );
    quantityController.dispose();
    priceController.dispose();
    if (submitted == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Venda e partilha registradas como pagas.')),
      );
    }
  }

  double? _parseNumber(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  String _quantity(double value) =>
      value.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');

  String _date(DateTime value) {
    final local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      );
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(message, textAlign: TextAlign.center),
      );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        color: Theme.of(context).colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(message),
        ),
      );
}
