import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/authenticated_api_client.dart';
import '../../../../core/storage/token_storage.dart';
import 'package:infoeco_client/core/utils/xlsx_exporter.dart';
import '../../data/datasources/materiais_api_datasource.dart';
import '../../data/models/coleta_model.dart';
import '../../data/repositories/materiais_repository_impl.dart';
import '../controllers/materiais_controller.dart';

class MateriaisColetadosPage extends StatelessWidget {
  const MateriaisColetadosPage({
    super.key,
    this.cooperativaId,
  });

  final String? cooperativaId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MateriaisController(
        MateriaisRepositoryImpl(
          MateriaisApiDatasource(
            AuthenticatedApiClient(context.read<TokenStorage>()),
          ),
        ),
      )..carregarColetas(cooperativaId),
      child:
          _MateriaisColetadosPageView(cooperativaView: cooperativaId != null),
    );
  }
}

class _MateriaisColetadosPageView extends StatelessWidget {
  const _MateriaisColetadosPageView({required this.cooperativaView});

  final bool cooperativaView;

  Future<void> _exportXlsx(
      BuildContext context, List<ColetaModel> coletas) async {
    final headers = [
      'Tipo',
      'Material',
      if (cooperativaView) 'Cooperado',
      'Data',
      'Quantidade',
      'Preço unitário (R\$)',
      'Valor Total (R\$)'
    ];
    final rows = coletas.map((c) {
      return [
        c.partilha,
        c.materialNome,
        if (cooperativaView) c.cooperadoUid ?? '',
        c.data == null
            ? ''
            : DateFormat('dd/MM/yyyy HH:mm').format(c.data!.toLocal()),
        '${c.quantidade.toStringAsFixed(2)} ${c.unidadeMedida}',
        c.preco.toStringAsFixed(2),
        c.valorTotal.toStringAsFixed(2),
      ];
    }).toList();

    await XlsxExporter.exportData(
      context,
      headers: headers,
      rows: rows,
      fileName: cooperativaView
          ? 'coletas_da_cooperativa'
          : 'meus_materiais_coletados',
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<MateriaisController>();
    final coletas = controller.coletas;
    final temColetas = coletas.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green,
        title: Text(cooperativaView
            ? 'Coletas da Cooperativa'
            : 'Materiais Coletados em Meu Nome'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Exportar Relatório',
            onPressed: !temColetas ? null : () => _exportXlsx(context, coletas),
          ),
        ],
      ),
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : controller.errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      controller.errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                )
              : !temColetas
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          cooperativaView
                              ? 'Nenhuma coleta registrada para esta cooperativa.'
                              : 'Nenhum material registrado em seu nome ainda.\n'
                                  'Utilize a opção "REGISTRAR PESAGEM" no menu para lançar coletas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 800),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Materiais Individuais Coletados',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildColetasTable(
                                controller.coletasIndividuais,
                                showOwner: cooperativaView,
                              ),
                              const SizedBox(height: 24),
                              const Text(
                                'Materiais Gerais da Cooperativa',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildColetasTable(
                                controller.coletasGerais,
                                showOwner: cooperativaView,
                              ),
                              const SizedBox(height: 24),
                              Card(
                                color: Colors.green.shade50,
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Valor estimado das coletas individuais:',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.green,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        'R\$ ${controller.valorTotalEstimadoColetas.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.green,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
    );
  }

  Widget _buildColetasTable(
    List<ColetaModel> items, {
    required bool showOwner,
  }) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8.0),
        child: Text('Nenhum registro nesta categoria.',
            style: TextStyle(color: Colors.grey)),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: [
          const DataColumn(
              label: Text('Material',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          if (showOwner)
            const DataColumn(
                label: Text('Cooperado',
                    style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(
              label:
                  Text('Data', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(
              label: Text('Quantidade',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(
              label: Text('Preço/unidade (R\$)',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(
              label: Text('Valor Total (R\$)',
                  style: TextStyle(fontWeight: FontWeight.bold))),
        ],
        rows: items.map((coleta) {
          return DataRow(cells: [
            DataCell(Text(coleta.materialNome)),
            if (showOwner) DataCell(Text(coleta.cooperadoUid ?? '—')),
            DataCell(Text(coleta.data == null
                ? '—'
                : DateFormat('dd/MM/yyyy HH:mm')
                    .format(coleta.data!.toLocal()))),
            DataCell(Text(
                '${coleta.quantidade.toStringAsFixed(2)} ${coleta.unidadeMedida}')),
            DataCell(Text('R\$ ${coleta.preco.toStringAsFixed(2)}')),
            DataCell(Text('R\$ ${coleta.valorTotal.toStringAsFixed(2)}')),
          ]);
        }).toList(),
      ),
    );
  }
}
