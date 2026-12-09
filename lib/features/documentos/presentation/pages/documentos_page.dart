import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../perfil/data/datasources/user_profile_datasource.dart';
import '../../data/datasources/document_api_datasource.dart';
import '../../data/models/document_model.dart';

class DocumentosPage extends StatefulWidget {
  const DocumentosPage({super.key});

  @override
  State<DocumentosPage> createState() => _DocumentosPageState();
}

class _DocumentosPageState extends State<DocumentosPage> {
  final _documentsApi = DocumentApiDatasource();
  final _profileApi = UserProfileService();
  List<DocumentModel> _documents = const [];
  UserProfileInfo? _profile;
  String? _error;
  bool _isLoading = true;
  bool _isUploading = false;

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
        _documentsApi.list(),
        _profileApi.getUserProfileInfo(),
      ]);
      if (!mounted) return;
      setState(() {
        _documents = values[0] as List<DocumentModel>;
        _profile = values[1] as UserProfileInfo;
        _isLoading = false;
        _isUploading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
        _isUploading = false;
      });
    }
  }

  Future<void> _pickAndUpload() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.size > 10 * 1024 * 1024) {
      _showMessage('O arquivo deve ter no máximo 10 MB.');
      return;
    }
    if (file.bytes == null) {
      _showMessage('Não foi possível ler o arquivo selecionado.');
      return;
    }
    final input = await _askDocumentDetails();
    if (input == null || input.type.trim().isEmpty) return;

    setState(() => _isUploading = true);
    try {
      await _documentsApi.upload(
        file: file,
        type: input.type.trim(),
        validUntil: input.validUntil,
      );
      await _load();
      _showMessage('Documento enviado para análise.');
    } catch (error) {
      if (mounted) setState(() => _isUploading = false);
      _showMessage('Falha ao enviar documento: $error');
    }
  }

  Future<_DocumentInput?> _askDocumentDetails() async {
    final typeController = TextEditingController(text: 'DOCUMENTO');
    DateTime? validity;
    final result = await showDialog<_DocumentInput>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Dados do documento'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: typeController,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Tipo'),
              ),
              TextButton.icon(
                onPressed: () async {
                  final selected = await showDatePicker(
                    context: context,
                    initialDate: validity ?? DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (selected != null) {
                    setDialogState(() => validity = selected);
                  }
                },
                icon: const Icon(Icons.event),
                label: Text(validity == null
                    ? 'Definir validade (opcional)'
                    : 'Validade: ${_date(validity!)}'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(
                context,
                _DocumentInput(
                  typeController.text,
                  validity == null ? null : _date(validity!),
                ),
              ),
              child: const Text('Continuar'),
            ),
          ],
        ),
      ),
    );
    typeController.dispose();
    return result;
  }

  Future<void> _download(DocumentModel document) async {
    try {
      final bytes = await _documentsApi.download(document.id);
      final path = await FilePicker.saveFile(
        fileName: document.fileName,
        bytes: Uint8List.fromList(bytes),
      );
      if (path != null) _showMessage('Documento salvo.');
    } catch (error) {
      _showMessage('Falha ao baixar documento: $error');
    }
  }

  Future<void> _review(DocumentModel document, String status) async {
    String? note;
    if (status == 'REJEITADO') {
      final controller = TextEditingController();
      note = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Motivo da rejeição'),
          content: TextField(
            controller: controller,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Descreva o que precisa ser corrigido',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = controller.text.trim();
                if (value.isNotEmpty) Navigator.pop(context, value);
              },
              child: const Text('Rejeitar'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (note == null) return;
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Aprovar documento?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Aprovar'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    try {
      await _documentsApi.review(document.id, status: status, note: note);
      await _load();
      _showMessage(status == 'APROVADO'
          ? 'Documento aprovado.'
          : 'Documento rejeitado.');
    } catch (error) {
      _showMessage('Falha ao revisar documento: $error');
    }
  }

  Future<void> _delete(DocumentModel document) async {
    try {
      await _documentsApi.delete(document.id);
      await _load();
      _showMessage('Documento excluído.');
    } catch (error) {
      _showMessage('Falha ao excluir documento: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final userId = _profile?.id;
    final canReview = _profile != null &&
        _profile!.role != UserRole.cooperado &&
        _profile!.role != UserRole.unknown;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Documentos'),
        backgroundColor: Colors.green,
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isUploading ? null : _pickAndUpload,
        icon: const Icon(Icons.upload_file),
        label: Text(_isUploading ? 'Enviando...' : 'Enviar documento'),
      ),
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
              : _documents.isEmpty
                  ? const Center(child: Text('Nenhum documento cadastrado.'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                      itemCount: _documents.length,
                      itemBuilder: (context, index) {
                        final document = _documents[index];
                        final canDelete = userId == document.ownerId &&
                            document.status == 'PENDENTE';
                        final canReviewDocument = canReview &&
                            userId != document.ownerId &&
                            document.status == 'PENDENTE';
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.description),
                            title: Text(document.fileName),
                            subtitle: Text(
                              '${document.type} • ${document.status}'
                              '${document.validUntil == null ? '' : '\nValidade: ${document.validUntil}'}'
                              '${document.reviewNote == null ? '' : '\nObservação: ${document.reviewNote}'}',
                            ),
                            isThreeLine: document.validUntil != null ||
                                document.reviewNote != null,
                            trailing: PopupMenuButton<String>(
                              onSelected: (action) {
                                switch (action) {
                                  case 'download':
                                    _download(document);
                                    break;
                                  case 'approve':
                                    _review(document, 'APROVADO');
                                    break;
                                  case 'reject':
                                    _review(document, 'REJEITADO');
                                    break;
                                  case 'delete':
                                    _delete(document);
                                    break;
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'download',
                                  child: Text('Baixar'),
                                ),
                                if (canReviewDocument) ...[
                                  const PopupMenuItem(
                                    value: 'approve',
                                    child: Text('Aprovar'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'reject',
                                    child: Text('Rejeitar'),
                                  ),
                                ],
                                if (canDelete)
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Excluir'),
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

class _DocumentInput {
  const _DocumentInput(this.type, this.validUntil);

  final String type;
  final String? validUntil;
}
