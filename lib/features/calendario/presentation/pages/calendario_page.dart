import 'package:flutter/material.dart';

import '../../../perfil/data/datasources/user_profile_datasource.dart';
import '../../data/datasources/event_api_datasource.dart';
import '../../data/models/event_model.dart';

class CalendarioPage extends StatefulWidget {
  const CalendarioPage({super.key});

  @override
  State<CalendarioPage> createState() => _CalendarioPageState();
}

class _CalendarioPageState extends State<CalendarioPage> {
  final _eventsApi = EventApiDatasource();
  final _profileApi = UserProfileService();
  List<EventModel> _events = const [];
  UserProfileInfo? _profile;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        _eventsApi.list(),
        _profileApi.getUserProfileInfo(),
      ]);
      if (!mounted) return;
      setState(() {
        _events = values[0] as List<EventModel>;
        _profile = values[1] as UserProfileInfo;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _createEvent() async {
    final input = await _eventInput();
    if (input == null) return;
    try {
      await _eventsApi.create(
        title: input.title,
        description: input.description,
        startAt: input.startAt,
        endAt: input.endAt,
      );
      await _load();
      _showMessage('Evento criado.');
    } catch (error) {
      _showMessage('Falha ao criar evento: $error');
    }
  }

  Future<_EventInput?> _eventInput() async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    DateTime start = DateTime.now().add(const Duration(hours: 1));
    DateTime end = start.add(const Duration(hours: 1));

    final input = await showDialog<_EventInput>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Agendar reunião ou evento'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: titleController,
                      maxLength: 120,
                      decoration: const InputDecoration(labelText: 'Título'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Informe um título.'
                              : null,
                    ),
                    TextFormField(
                      controller: descriptionController,
                      maxLength: 2000,
                      maxLines: 3,
                      decoration: const InputDecoration(
                          labelText: 'Descrição (opcional)'),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Início'),
                      subtitle: Text(_dateTime(start)),
                      trailing: const Icon(Icons.edit_calendar),
                      onTap: () async {
                        final value = await _pickDateTime(start);
                        if (value != null) {
                          setDialogState(() {
                            start = value;
                            if (!end.isAfter(start)) {
                              end = start.add(const Duration(hours: 1));
                            }
                          });
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Fim'),
                      subtitle: Text(_dateTime(end)),
                      trailing: const Icon(Icons.edit_calendar),
                      onTap: () async {
                        final value = await _pickDateTime(end);
                        if (value != null) setDialogState(() => end = value);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                if (!end.isAfter(start)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('O fim deve ser posterior ao início.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(
                  context,
                  _EventInput(
                    titleController.text.trim(),
                    descriptionController.text.trim(),
                    start,
                    end,
                  ),
                );
              },
              child: const Text('Criar evento'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    descriptionController.dispose();
    return input;
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _confirm(EventModel event) async {
    try {
      await _eventsApi.confirmAttendance(event.id);
      await _load();
      _showMessage('Presença confirmada.');
    } catch (error) {
      _showMessage('Falha ao confirmar presença: $error');
    }
  }

  Future<void> _delete(EventModel event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir evento?'),
        content: Text('Deseja excluir "${event.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _eventsApi.delete(event.id);
      await _load();
      _showMessage('Evento excluído.');
    } catch (error) {
      _showMessage('Falha ao excluir evento: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _dateTime(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year} ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final canCreate = profile?.role == UserRole.admin ||
        profile?.role == UserRole.prefeitura ||
        profile?.role == UserRole.cooperativa;
    final isCooperado = profile?.role == UserRole.cooperado;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendário'),
        backgroundColor: Colors.green,
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: _createEvent,
              icon: const Icon(Icons.add),
              label: const Text('Agendar'),
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(_error!, textAlign: TextAlign.center),
                      ),
                      ElevatedButton(
                        onPressed: _load,
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                )
              : _events.isEmpty
                  ? const Center(child: Text('Nenhum evento agendado.'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                      itemCount: _events.length,
                      itemBuilder: (context, index) {
                        final event = _events[index];
                        final canDelete = profile?.role == UserRole.admin ||
                            event.createdBy == profile?.id;
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.event),
                            title: Text(event.title),
                            subtitle: Text(
                              '${_dateTime(event.startAt)} – ${_dateTime(event.endAt)}'
                              '${event.description.isEmpty ? '' : '\n${event.description}'}',
                            ),
                            isThreeLine: event.description.isNotEmpty,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isCooperado)
                                  TextButton(
                                    onPressed: event.attendanceConfirmed
                                        ? null
                                        : () => _confirm(event),
                                    child: Text(event.attendanceConfirmed
                                        ? 'Confirmada'
                                        : 'Confirmar'),
                                  ),
                                if (canDelete)
                                  IconButton(
                                    tooltip: 'Excluir evento',
                                    onPressed: () => _delete(event),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}

class _EventInput {
  const _EventInput(this.title, this.description, this.startAt, this.endAt);

  final String title;
  final String description;
  final DateTime startAt;
  final DateTime endAt;
}
