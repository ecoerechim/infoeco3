import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/authenticated_api_client.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/storage/token_storage.dart';
import '../../data/datasources/materiais_api_datasource.dart';
import '../../data/models/coleta_model.dart';
import '../../data/models/material_model.dart';
import '../../data/repositories/materiais_repository_impl.dart';
import '../controllers/materiais_controller.dart';
import 'materiais_coletados_page.dart';

class RegistrarColetaPage extends StatefulWidget {
  const RegistrarColetaPage({
    super.key,
    this.viewOnly = false,
  });

  final bool viewOnly;

  @override
  State<RegistrarColetaPage> createState() => _RegistrarColetaPageState();
}

class _RegistrarColetaPageState extends State<RegistrarColetaPage> {
  final SessionStorage _sessionStorage = SessionStorage();
  String? _cooperativaId;

  @override
  void initState() {
    super.initState();
    _loadCooperativaId();
  }

  Future<void> _loadCooperativaId() async {
    final id = await _sessionStorage.getCooperativaId();
    if (mounted) {
      setState(() {
        _cooperativaId = id;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cooperativaId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return ChangeNotifierProvider(
      create: (_) => MateriaisController(
        MateriaisRepositoryImpl(
          MateriaisApiDatasource(
            AuthenticatedApiClient(context.read<TokenStorage>()),
            cooperativaId: _cooperativaId,
          ),
        ),
      )..load(status: MaterialStatus.ativo),
      child: _RegistrarColetaPageView(viewOnly: widget.viewOnly),
    );
  }
}

class _RegistrarColetaPageView extends StatefulWidget {
  const _RegistrarColetaPageView({required this.viewOnly});

  final bool viewOnly;

  @override
  State<_RegistrarColetaPageView> createState() =>
      _RegistrarColetaPageViewState();
}

class _RegistrarColetaPageViewState extends State<_RegistrarColetaPageView> {
  final Map<String, double> _quantidades = {};
  String? _selectedMaterialId;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<MateriaisController>();
    final materiaisAtivos = controller.materiais
        .where((m) => m.status == MaterialStatus.ativo)
        .toList();

    if (_selectedMaterialId == null && materiaisAtivos.isNotEmpty) {
      _selectedMaterialId =
          materiaisAtivos.first.id ?? materiaisAtivos.first.nome;
    }

    final selectedMaterial = materiaisAtivos.firstWhere(
      (m) => (m.id ?? m.nome) == _selectedMaterialId,
      orElse: () => materiaisAtivos.isNotEmpty
          ? materiaisAtivos.first
          : MaterialModel(nome: '', preco: 0.0, partilha: 'INDIVIDUAL'),
    );

    final quantidadeAtual = _quantidades[selectedMaterial.nome] ?? 0.0;
    final valorTotalEstimado = _calcularValorTotalEstimado(materiaisAtivos);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Materiais Coletados'),
        backgroundColor: Colors.green,
      ),
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : materiaisAtivos.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'Nenhum material ativo cadastrado.\n'
                      'A cooperativa precisa cadastrar tipos de materiais antes de registrar pesagens.',
                      textAlign: TextAlign.center,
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
                          if (controller.errorMessage != null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(12),
                              color: Colors.red.shade50,
                              child: Text(
                                controller.errorMessage!,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                          Card(
                            elevation: 3,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Selecione o Material',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedMaterialId,
                                    isExpanded: true,
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(),
                                    ),
                                    items: materiaisAtivos.map((m) {
                                      final idKey = m.id ?? m.nome;
                                      return DropdownMenuItem<String>(
                                        value: idKey,
                                        child: Text(
                                            '${m.nome} — R\$ ${m.preco.toStringAsFixed(2)}/${m.unidadeMedida} (${m.partilha})'),
                                      );
                                    }).toList(),
                                    onChanged: widget.viewOnly
                                        ? null
                                        : (value) {
                                            if (value != null) {
                                              setState(() {
                                                _selectedMaterialId = value;
                                              });
                                            }
                                          },
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    initialValue: quantidadeAtual == 0
                                        ? ''
                                        : quantidadeAtual.toString(),
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    decoration: InputDecoration(
                                      labelText:
                                          'Quantidade (${selectedMaterial.unidadeMedida})',
                                      border: OutlineInputBorder(),
                                    ),
                                    enabled: !widget.viewOnly,
                                    onChanged: (value) {
                                      final parsed = double.tryParse(
                                              value.replaceAll(',', '.')) ??
                                          0.0;
                                      setState(() {
                                        _quantidades[selectedMaterial.nome] =
                                            parsed;
                                      });
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Valor Deste Registro:',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'R\$ ${(quantidadeAtual * selectedMaterial.preco).toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.green,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton.icon(
                                    onPressed: widget.viewOnly ||
                                            selectedMaterial.id == null ||
                                            !quantidadeAtual.isFinite ||
                                            quantidadeAtual <= 0
                                        ? null
                                        : () => _confirmarEnvio(
                                              selectedMaterial,
                                              quantidadeAtual,
                                            ),
                                    icon: const Icon(Icons.send),
                                    label: const Text('Enviar Coleta'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                      minimumSize:
                                          const Size(double.infinity, 48),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const MateriaisColetadosPage(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.search),
                            label: const Text('Conferir Materiais Coletados'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 48),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Card(
                            color: Colors.green.shade50,
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Valor Estimado da Partilha:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'R\$ ${valorTotalEstimado.toStringAsFixed(2)}',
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

  double _calcularValorTotalEstimado(List<MaterialModel> materiais) {
    double total = 0.0;
    for (final m in materiais) {
      final qtd = _quantidades[m.nome] ?? 0.0;
      total += qtd * m.preco;
    }
    return total;
  }

  Future<void> _confirmarEnvio(
      MaterialModel material, double quantidade) async {
    final valor = quantidade * material.preco;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Envio de Coleta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Material: ${material.nome}'),
            Text(
                'Quantidade: ${quantidade.toStringAsFixed(2)} ${material.unidadeMedida}'),
            Text('Partilha: ${material.partilha}'),
            Text('Valor Estimado: R\$ ${valor.toStringAsFixed(2)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final controller = context.read<MateriaisController>();

    final coleta = ColetaModel(
      materialId: material.id,
      materialNome: material.nome,
      quantidade: quantidade,
      preco: material.preco,
      valorTotal: valor,
      partilha: material.partilha,
    );

    try {
      await controller.registrarColeta(coleta);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Registro de coleta realizado com sucesso!')),
        );
        setState(() {
          _quantidades[material.nome] = 0.0;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao registrar coleta: $e')),
        );
      }
    }
  }
}
