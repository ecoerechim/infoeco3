import 'package:flutter/material.dart';
import 'package:infoeco_client/core/storage/session_storage.dart';
import 'package:infoeco_client/features/presencas/data/datasources/presencas_api_datasource.dart';
import 'package:infoeco_client/features/presencas/data/models/presenca_model.dart';
import 'package:infoeco_client/features/menu/presentation/pages/menu_page.dart';
import 'package:infoeco_client/widgets/table_widgets.dart';
import 'package:infoeco_client/core/utils/xlsx_exporter.dart';

class PresencasPage extends StatefulWidget {
  const PresencasPage({super.key});

  @override
  State<PresencasPage> createState() => _PresencasPageState();
}

class _PresencasPageState extends State<PresencasPage> {
  final GlobalKey<_WidgetTableState> _widgetTableKey =
      GlobalKey<_WidgetTableState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tabela de Presença'),
        backgroundColor: Colors.green,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () {
              _widgetTableKey.currentState?.exportCsv();
            },
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          padding: const EdgeInsets.all(16.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: WidgetTable(key: _widgetTableKey),
          ),
        ),
      ),
    );
  }
}

class WidgetTable extends StatefulWidget {
  const WidgetTable({super.key});

  @override
  State<WidgetTable> createState() => _WidgetTableState();
}

class _WidgetTableState extends State<WidgetTable> {
  final SessionStorage _sessionStorage = SessionStorage();
  late final PresencasApiDatasource _presencasDatasource;

  List<PresencaModel> _docs = [];
  String? nomeCooperado;
  String? uid;
  String? cooperativaUid;
  String? prefeituraUid;
  bool isCooperado = false;
  bool loading = true;
  String? _identityError;
  String? _loadError;
  int _limiteHistorico = 7;

  final Set<String> _selectedTurnos = {};

  @override
  void initState() {
    super.initState();
    _presencasDatasource = PresencasApiDatasource();
    _carregarDadosUsuario();
  }

  Future<void> _carregarDadosUsuario() async {
    debugPrint('PresencasPage: Carregando dados do usuário...');
    final savedCooperadoId = await _sessionStorage.getCooperadoId();
    final savedCooperativaId = await _sessionStorage.getCooperativaId();
    final savedPrefeituraId = await _sessionStorage.getPrefeituraId();
    final savedName = await _sessionStorage.getUserName();
    final savedRole = await _sessionStorage.getUserRole();

    debugPrint(
        'PresencasPage: SessionStorage - cooperadoId: $savedCooperadoId, cooperativaId: $savedCooperativaId, prefeituraId: $savedPrefeituraId, name: $savedName');

    if (savedRole?.toLowerCase() == 'cooperado' &&
        savedCooperadoId != null &&
        savedCooperadoId.isNotEmpty &&
        savedCooperativaId != null &&
        savedCooperativaId.isNotEmpty) {
      uid = savedCooperadoId;
      cooperativaUid = savedCooperativaId;
      prefeituraUid = savedPrefeituraId;
      nomeCooperado = savedName ?? savedCooperadoId;
      isCooperado = true;
      debugPrint('PresencasPage: Usando dados do SessionStorage');
    } else {
      _identityError =
          'A sessão não contém os dados do cooperado. Saia e entre novamente.';
    }

    debugPrint(
        'PresencasPage: Final - uid: $uid, cooperativaUid: $cooperativaUid');

    if (uid != null && cooperativaUid != null) {
      await _carregarPresencasApi();
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> _carregarPresencasApi() async {
    if (uid == null || cooperativaUid == null) return;
    try {
      final list = await _presencasDatasource.getMinhasPresencas(
        cooperadoId: uid!,
        cooperativaId: cooperativaUid!,
      );
      if (mounted) {
        setState(() {
          _docs = list;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadError = 'Erro ao carregar presenças: $e');
      }
    }
  }

  void exportCsv() {
    final headers = ['NOME', 'DATA', 'TURNO', 'APROVADO'];
    final rows = _docs.map((item) {
      final nome = item.nomeCooperado ?? nomeCooperado ?? '';
      final data = _formatarDataPresenca(item.data);
      final turno = item.turno;
      final aprovado = item.confirmadoPelaCooperativa ? 'Sim' : 'Não';
      return [nome, data, turno, aprovado];
    }).toList();

    XlsxExporter.exportData(
      context,
      headers: headers,
      rows: rows,
      fileName: 'presencas',
    );
  }

  Future<void> _registrarPresencaTurno() async {
    if (_selectedTurnos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Selecione ao menos um turno de trabalho.')),
      );
      return;
    }

    if (uid == null || cooperativaUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Erro: Usuário precisa estar vinculado a um cooperado e uma cooperativa.'),
        ),
      );
      return;
    }

    final selected = List<String>.from(_selectedTurnos);
    final failures = <String>[];
    var succeeded = 0;
    for (final turno in selected) {
      try {
        await _presencasDatasource.confirmarPresenca(
          cooperadoId: uid!,
          cooperativaId: cooperativaUid!,
          data: _formatarData(DateTime.now()),
          turno: turno,
        );
        succeeded++;
        _selectedTurnos.remove(turno);
      } catch (error) {
        failures.add('$turno: $error');
      }
    }

    await _carregarPresencasApi();

    if (mounted) {
      final message = failures.isEmpty
          ? 'Presença${succeeded == 1 ? '' : 's'} registrada${succeeded == 1 ? '' : 's'}: ${selected.join(', ')}.'
          : 'Registradas $succeeded de ${selected.length}. Falhas: ${failures.join('; ')}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 6),
        ),
      );
      setState(() {});
    }
  }

  String _formatarDataPresenca(String value) {
    final parts = value.contains('/')
        ? value.split('/')
        : value.split('-').reversed.toList();
    return parts.length == 3 ? '${parts[0]}/${parts[1]}/${parts[2]}' : value;
  }

  String _formatarData(DateTime data) {
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  Widget _tabelaHistoricoPresencas({bool semTitulo = false}) {
    final limitedDocs =
        _limiteHistorico == -1 ? _docs : _docs.take(_limiteHistorico).toList();
    if (limitedDocs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16.0),
        child: Text('Nenhum registro de presença encontrado.'),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(
              label:
                  Text('NOME', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('DATA', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('TURNO', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('APROVADO',
                  style: TextStyle(fontWeight: FontWeight.bold))),
        ],
        rows: [
          for (final doc in limitedDocs)
            DataRow(cells: [
              DataCell(Text(doc.nomeCooperado ?? nomeCooperado ?? 'Cooperado')),
              DataCell(Text(_formatarDataPresenca(doc.data))),
              DataCell(Text(doc.turno)),
              DataCell(
                  Text(doc.confirmadoPelaCooperativa ? 'Sim' : 'Pendente')),
            ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (_identityError != null || _loadError != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              _identityError ?? _loadError!,
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ),
        Card(
          elevation: 3,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cooperado: ${nomeCooperado ?? 'Cooperado'}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text('Data: ${_formatarData(DateTime.now())}'),
                const Divider(height: 20),
                const Text(
                  'Selecione o(s) turno(s) de trabalho:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: const {
                    'MANHA': 'Manhã',
                    'TARDE': 'Tarde',
                    'NOITE': 'Noite',
                    'INTEGRAL': 'Integral',
                  }.entries.map((turno) {
                    return FilterChip(
                      label: Text(turno.value),
                      selected: _selectedTurnos.contains(turno.key),
                      selectedColor: Colors.green.shade200,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedTurnos.add(turno.key);
                          } else {
                            _selectedTurnos.remove(turno.key);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _registrarPresencaTurno,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Registrar Presença'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Padding(
                    padding:
                        EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                    child: Text('Presenças Registradas',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                  const SizedBox(width: 16),
                  DropdownButton<int>(
                    value: _limiteHistorico,
                    items: const [
                      DropdownMenuItem(value: 7, child: Text('7')),
                      DropdownMenuItem(value: 30, child: Text('30')),
                      DropdownMenuItem(value: 60, child: Text('60')),
                      DropdownMenuItem(value: -1, child: Text('Todas')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _limiteHistorico = value);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.center,
                child: tableContainer(
                  child: _tabelaHistoricoPresencas(semTitulo: true),
                ),
              ),
            ],
          ),
        ),
        const Padding(padding: EdgeInsets.all(10)),
        ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const MenuPage(),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(150, 48),
            backgroundColor: Colors.orange,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.0),
            ),
          ),
          child: const Text('Voltar', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
