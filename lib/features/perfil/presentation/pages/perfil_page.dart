import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/datasources/user_profile_datasource.dart';

class PerfilPage extends StatefulWidget {
  const PerfilPage({super.key});

  @override
  State<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends State<PerfilPage> {
  final _service = UserProfileService();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  UserProfileInfo? _profile;
  Uint8List? _avatar;
  String? _error;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final profile = await _service.getUserProfileInfo();
      final avatar = profile.temFoto ? await _service.getAvatar() : null;
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _avatar = avatar;
        _nameController.text = profile.nome ?? '';
        _addressController.text = profile.endereco ?? '';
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

  Future<void> _changeAvatar() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (image == null) return;
    final bytes = await image.readAsBytes();
    if (!mounted) return;
    if (bytes.length > 5 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A foto deve ter no máximo 5 MB.')),
      );
      return;
    }

    setState(() => _isUploadingAvatar = true);
    try {
      await _service.uploadAvatar(bytes: bytes, fileName: image.name);
      await _loadProfile();
      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto de perfil atualizada.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha ao atualizar foto: $error')),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final updated = await _service.updateProfile(
        nome: _nameController.text.trim(),
        endereco: _addressController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil atualizado.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível atualizar o perfil: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        backgroundColor: Colors.green,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loadProfile,
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                )
              : profile == null
                  ? const Center(child: Text('Perfil indisponível.'))
                  : Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            CircleAvatar(
                              radius: 42,
                              backgroundImage: _avatar == null
                                  ? null
                                  : MemoryImage(_avatar!),
                              child: _avatar == null
                                  ? const Icon(Icons.person, size: 48)
                                  : null,
                            ),
                            const SizedBox(height: 20),
                            OutlinedButton.icon(
                              onPressed:
                                  _isUploadingAvatar ? null : _changeAvatar,
                              icon: _isUploadingAvatar
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.photo_camera_outlined),
                              label: const Text('Alterar foto de perfil'),
                            ),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      TextFormField(
                                        controller: _nameController,
                                        decoration: const InputDecoration(
                                          labelText: 'Nome',
                                        ),
                                        maxLength: 200,
                                        validator: (value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'Informe seu nome.';
                                          }
                                          return null;
                                        },
                                      ),
                                      TextFormField(
                                        initialValue: _roleLabel(profile.role),
                                        readOnly: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Perfil de acesso',
                                        ),
                                      ),
                                      TextFormField(
                                        initialValue: profile.documento ?? '-',
                                        readOnly: true,
                                        decoration: const InputDecoration(
                                          labelText: 'CPF/CNPJ',
                                        ),
                                      ),
                                      TextFormField(
                                        initialValue: profile.email ?? '-',
                                        readOnly: true,
                                        decoration: const InputDecoration(
                                          labelText: 'E-mail',
                                        ),
                                      ),
                                      TextFormField(
                                        initialValue: profile.telefone ?? '-',
                                        readOnly: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Telefone verificado',
                                          helperText:
                                              'Para alterar o telefone, é necessário validar o novo número no Firebase.',
                                        ),
                                      ),
                                      TextFormField(
                                        controller: _addressController,
                                        decoration: const InputDecoration(
                                          labelText: 'Endereço',
                                        ),
                                        maxLength: 300,
                                      ),
                                      if (profile.cooperativaNome != null)
                                        ListTile(
                                          contentPadding: EdgeInsets.zero,
                                          title: const Text('Cooperativa'),
                                          subtitle:
                                              Text(profile.cooperativaNome!),
                                        ),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        onPressed:
                                            _isSaving ? null : _saveProfile,
                                        child: _isSaving
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : const Text('Salvar alterações'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
    );
  }

  String _roleLabel(UserRole role) {
    switch (role) {
      case UserRole.cooperado:
        return 'Cooperado';
      case UserRole.cooperativa:
        return 'Cooperativa';
      case UserRole.prefeitura:
        return 'Prefeitura';
      case UserRole.admin:
        return 'Administrador';
      case UserRole.unknown:
        return 'Indefinido';
    }
  }
}
