import 'package:flutter/material.dart';
import 'package:infoeco_client/core/storage/session_storage.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';
import 'package:infoeco_client/core/network/authenticated_api_client.dart';
import 'package:infoeco_client/core/utils/xlsx_exporter.dart';
import 'package:infoeco_client/features/cooperados/data/datasources/cooperados_api_datasource.dart';
import 'package:infoeco_client/features/cooperados/data/models/cooperado_model.dart';
import 'package:infoeco_client/features/menu/presentation/pages/menu_page.dart';
import 'package:infoeco_client/features/presencas/data/datasources/presencas_api_datasource.dart';
import 'package:infoeco_client/features/presencas/data/models/presenca_model.dart';

class PresencasCooperativaPage extends StatefulWidget {
  final String? cooperativaUid;
  final String? prefeituraUid;
  final bool viewOnly;

  const PresencasCooperativaPage({
    super.key,
    this.cooperativaUid,
    this.prefeituraUid,
    this.viewOnly = false,
  });

  @override
  State<PresencasCooperativaPage> createState() =>
      _PresencasCooperativaPageState();
}

class _PresencasCooperativaPageState extends State<PresencasCooperativaPage> {
  static const int _maxAvaliacaoLote = 100;

  final SessionStorage _sessionStorage = SessionStorage();
  final TextEditingController _dateController = TextEditingController();
  late final PresencasApiDatasource _presencasDatasource;
  late final CooperadosApiDatasource _cooperadosDatasource;

  String? cooperativaUid;
  List<PresencaModel> _presencas = [];
  List<CooperadoModel> _cooperados = [];
  final Set<String> _selectedPresencas = {};
  String? _selectedCooperadoId;
  String _selectedStatus = '';
  String? _errorMessage;
  String? _cooperadosError;
  bool loading = true;
  bool _isUpdating = false;
  int _limiteHistorico = 30;

  @override
  void initState() {
    super.initState();
    _presencasDatasource = PresencasApiDatasource();
    _carregarDados();
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _carregarDados() async {
    final savedRole = await _sessionStorage.getUserRole();
    cooperativaUid = widget.cooperativaUid;
    if (cooperativaUid == null && savedRole?.toLowerCase() == 'cooperativa') {
      cooperativaUid = await _sessionStorage.getCooperativaId();
    }

    if (cooperativaUid == null || cooperativaUid!.isEmpty) {
      if (mounted) {
        setState(() {
          loading = false;
          _errorMessage = 'Não foi possível identificar a cooperativa.';
        });
      }
      return;
    }

    final apiClient = AuthenticatedApiClient(TokenStorage());
    _cooperadosDatasource = CooperadosApiDatasource(
      apiClient,
      cooperativaId: cooperativaUid!,
    );
    await Future.wait([
      _carregarCooperados(),
      _carregarPresencas(),
    ]);

    if (mounted) setState(() => loading = false);
  }

  Future<void> _carregarCooperados() async {
    try {
      _cooperados = await _cooperadosDatasource.getAll();
    } catch (error) {
      _cooperadosError = 'Erro ao carregar cooperados: $error';
    }
  }

  Future<void> _carregarPresencas() async {
    final id = cooperativaUid;
    if (id == null) return;
    try {
      final presencas = await _presencasDatasource.filtrarPresencasCooperativa(
        cooperativaId: id,
        cooperadoId: _selectedCooperadoId,
        data: _dateController.text.trim(),
        status: _selectedStatus,
      );
      presencas.sort((a, b) {
        final aDate = _parseDate(a.data);
        final bDate = _parseDate(b.data);
        if (aDate == null || bDate == null) return b.data.compareTo(a.data);
        final dateOrder = bDate.compareTo(aDate);
        return dateOrder != 0 ? dateOrder : a.turno.compareTo(b.turno);
      });
      if (!mounted) return;
      setState(() {
        _presencas = presencas;
        _selectedPresencas.clear();
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Erro ao carregar presenças: $error');
    }
  }

  Future<void> _selecionarData() async {
    final now = DateTime.now();
    final initialDate = _parseDate(_dateController.text) ?? now;
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
    );
    if (selectedDate == null || !mounted) return;
    setState(() {
      _dateController.text = '${selectedDate.day.toString().padLeft(2, '0')}/'
          '${selectedDate.month.toString().padLeft(2, '0')}/'
          '${selectedDate.year}';
    });
    await _carregarPresencas();
  }

  DateTime? _parseDate(String value) {
    final isoDate = DateTime.tryParse(value);
    if (isoDate != null) return isoDate;
    final parts = value.split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  String _formatarDataPresenca(String value) {
    final date = _parseDate(value);
    if (date == null) return value;
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _nomeCooperado(String cooperadoId) {
    for (final cooperado in _cooperados) {
      if (cooperado.id == cooperadoId) return cooperado.nome;
    }
    return cooperadoId;
  }

  Future<void> _avaliarSelecionadas(String status) async {
    final cooperativeId = cooperativaUid;
    if (cooperativeId == null || _selectedPresencas.isEmpty) return;
    if (_selectedPresencas.length > _maxAvaliacaoLote) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Selecione no máximo 100 presenças por vez.')),
      );
      return;
    }

    setState(() => _isUpdating = true);
    try {
      await _presencasDatasource.avaliarPresencasEmLote(
        cooperativaId: cooperativeId,
        presencaIds: _selectedPresencas.toList(),
        status: status,
      );
      await _carregarPresencas();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'CONFIRMADO'
                ? 'Presenças confirmadas.'
                : 'Presenças marcadas como ausentes.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao atualizar presenças: $error')),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _avaliarPresencaIndividual(
    PresencaModel presenca,
    String status,
  ) async {
    final cooperativeId = cooperativaUid;
    final presenceId = presenca.id;
    if (cooperativeId == null || presenceId == null) return;

    final observationController = TextEditingController();
    final observation = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Avaliar presença: $status'),
        content: TextField(
          controller: observationController,
          maxLength: 1000,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Observação (opcional)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, observationController.text.trim()),
            child: const Text('Salvar avaliação'),
          ),
        ],
      ),
    );
    observationController.dispose();
    if (observation == null || !mounted) return;

    setState(() => _isUpdating = true);
    try {
      await _presencasDatasource.avaliarPresenca(
        presencaId: presenceId,
        cooperativaId: cooperativeId,
        status: status,
        observacao: observation.isEmpty ? null : observation,
      );
      await _carregarPresencas();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Presença avaliada: $status.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao avaliar presença: $error')),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  void _exportCsv() {
    final headers = [
      'NOME',
      'DATA',
      'TURNO',
      'STATUS',
      'CONFIRMADO PELO COOPERADO'
    ];
    final rows = _presencas.map((presenca) {
      return [
        _nomeCooperado(presenca.cooperadoId),
        _formatarDataPresenca(presenca.data),
        presenca.turno,
        presenca.status.label,
        presenca.confirmadoPeloCooperado ? 'Sim' : 'Não',
      ];
    }).toList();
    XlsxExporter.exportData(
      context,
      headers: headers,
      rows: rows,
      fileName: 'presencas_cooperativa',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final visiblePresencas = _limiteHistorico == -1
        ? _presencas
        : _presencas.take(_limiteHistorico).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green,
        title: const Text('Presenças da Cooperativa'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _exportCsv,
            tooltip: 'Exportar',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                if (_cooperadosError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _cooperadosError!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 250,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedCooperadoId,
                        decoration: const InputDecoration(
                          labelText: 'Cooperado',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<String>(
                            value: null,
                            child: Text('Todos os cooperados'),
                          ),
                          ..._cooperados
                              .where((cooperado) => cooperado.id != null)
                              .map(
                                (cooperado) => DropdownMenuItem<String>(
                                  value: cooperado.id,
                                  child: Text(cooperado.nome),
                                ),
                              ),
                        ],
                        onChanged: (value) {
                          setState(() => _selectedCooperadoId = value);
                          _carregarPresencas();
                        },
                      ),
                    ),
                    SizedBox(
                      width: 190,
                      child: TextField(
                        controller: _dateController,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Data',
                          hintText: 'Todas as datas',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_today),
                            onPressed: _selecionarData,
                          ),
                        ),
                        onTap: _selecionarData,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Limpar data',
                      onPressed: () {
                        setState(() => _dateController.clear());
                        _carregarPresencas();
                      },
                      icon: const Icon(Icons.clear),
                    ),
                    SizedBox(
                      width: 190,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedStatus,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: '', child: Text('Todos')),
                          DropdownMenuItem(
                            value: 'PENDENTE',
                            child: Text('Pendente'),
                          ),
                          DropdownMenuItem(
                            value: 'CONFIRMADO',
                            child: Text('Confirmado'),
                          ),
                          DropdownMenuItem(
                            value: 'AUSENTE',
                            child: Text('Ausente'),
                          ),
                          DropdownMenuItem(
                            value: 'REJEITADO',
                            child: Text('Rejeitado'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() => _selectedStatus = value ?? '');
                          _carregarPresencas();
                        },
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<int>(
                        initialValue: _limiteHistorico,
                        decoration: const InputDecoration(
                          labelText: 'Exibir',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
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
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (!widget.viewOnly)
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _isUpdating || _selectedPresencas.isEmpty
                            ? null
                            : () => _avaliarSelecionadas('CONFIRMADO'),
                        icon: const Icon(Icons.check),
                        label: Text(
                          'Confirmar selecionadas (${_selectedPresencas.length})',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isUpdating || _selectedPresencas.isEmpty
                            ? null
                            : () => _avaliarSelecionadas('AUSENTE'),
                        icon: const Icon(Icons.block),
                        label: const Text('Marcar como ausentes'),
                      ),
                      if (_isUpdating)
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                const SizedBox(height: 12),
                if (_presencas.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('Nenhuma presença encontrada.')),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      showCheckboxColumn: !widget.viewOnly,
                      onSelectAll: widget.viewOnly
                          ? null
                          : (selected) {
                              final ids = selected == true
                                  ? visiblePresencas
                                      .where((item) => item.id != null)
                                      .map((item) => item.id!)
                                      .take(_maxAvaliacaoLote)
                                      .toList()
                                  : <String>[];
                              setState(() {
                                _selectedPresencas
                                  ..clear()
                                  ..addAll(ids);
                              });
                              if (selected == true &&
                                  visiblePresencas
                                          .where((item) => item.id != null)
                                          .length >
                                      _maxAvaliacaoLote) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Foram selecionadas as primeiras 100 presenças.',
                                    ),
                                  ),
                                );
                              }
                            },
                      columns: [
                        DataColumn(label: Text('COOPERADO')),
                        DataColumn(label: Text('DATA')),
                        DataColumn(label: Text('TURNO')),
                        DataColumn(label: Text('STATUS')),
                        DataColumn(label: Text('PRESENÇA DECLARADA')),
                        DataColumn(label: Text('CONFIRMAÇÃO')),
                        if (!widget.viewOnly) DataColumn(label: Text('AÇÕES')),
                      ],
                      rows: visiblePresencas.map((presenca) {
                        final id = presenca.id;
                        return DataRow(
                          selected:
                              id != null && _selectedPresencas.contains(id),
                          onSelectChanged: widget.viewOnly || id == null
                              ? null
                              : (selected) {
                                  if (selected == true &&
                                      _selectedPresencas.length >=
                                          _maxAvaliacaoLote) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Selecione no máximo 100 presenças por vez.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  setState(() {
                                    if (selected == true) {
                                      _selectedPresencas.add(id);
                                    } else {
                                      _selectedPresencas.remove(id);
                                    }
                                  });
                                },
                          cells: [
                            DataCell(
                                Text(_nomeCooperado(presenca.cooperadoId))),
                            DataCell(
                                Text(_formatarDataPresenca(presenca.data))),
                            DataCell(Text(presenca.turno)),
                            DataCell(Text(presenca.status.label)),
                            DataCell(
                              Text(
                                presenca.confirmadoPeloCooperado
                                    ? 'Sim'
                                    : 'Não',
                              ),
                            ),
                            DataCell(
                              Text(
                                presenca.confirmadoPelaCooperativa
                                    ? 'Avaliada'
                                    : 'Pendente',
                              ),
                            ),
                            if (!widget.viewOnly)
                              DataCell(
                                PopupMenuButton<String>(
                                  tooltip: 'Avaliar presença',
                                  enabled: !_isUpdating,
                                  onSelected: (status) =>
                                      _avaliarPresencaIndividual(
                                    presenca,
                                    status,
                                  ),
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: 'CONFIRMADO',
                                      child: Text('Confirmar'),
                                    ),
                                    PopupMenuItem(
                                      value: 'REJEITADO',
                                      child: Text('Rejeitar'),
                                    ),
                                    PopupMenuItem(
                                      value: 'AUSENTE',
                                      child: Text('Marcar como ausente'),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                const SizedBox(height: 16),
                Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MenuPage(),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(150, 48),
                      backgroundColor: Colors.orange,
                    ),
                    child: const Text(
                      'Voltar',
                      style: TextStyle(color: Colors.white),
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
}
