import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:infoeco_client/core/config/api_config.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';
import 'package:infoeco_client/widgets/form_fields.dart';

class TrocaSenhaPage extends StatefulWidget {
  const TrocaSenhaPage({super.key});

  @override
  State<TrocaSenhaPage> createState() => _TrocaSenhaPageState();
}

class _TrocaSenhaPageState extends State<TrocaSenhaPage> {
  final _formKey = GlobalKey<FormState>();
  final _senhaAtualController = TextEditingController();
  final _novaSenhaController = TextEditingController();
  final _confirmarNovaSenhaController = TextEditingController();
  bool _isLoading = false;
  bool _senhaAtualVisivel = true;
  bool _novaSenhaVisivel = true;
  bool _confirmarSenhaVisivel = true;

  @override
  void dispose() {
    _senhaAtualController.dispose();
    _novaSenhaController.dispose();
    _confirmarNovaSenhaController.dispose();
    super.dispose();
  }

  Future<void> _trocarSenha() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final String senhaAtual = _senhaAtualController.text;
    final String novaSenha = _novaSenhaController.text;

    try {
      final token = await TokenStorage().getValidToken();
      if (token == null || token.isEmpty) {
        throw Exception('Usuário não está logado. Faça login novamente.');
      }

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/senha/trocar'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'senhaAtual': senhaAtual,
          'novaSenha': novaSenha,
        }),
      );
      if (response.statusCode != 200) {
        throw Exception(response.body);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Senha alterada com sucesso!')),
        );
        Navigator.of(context).pop();
      }
    } on Exception catch (e) {
      String errorMessage = e.toString().replaceFirst('Exception: ', '');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro desconhecido: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green,
        title: const Text('Trocar Senha'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.lock_reset, size: 80, color: Colors.green),
                  const SizedBox(height: 40),
                  CustomTextFormField(
                    label: 'Senha Atual',
                    controller: _senhaAtualController,
                    obscureText: _senhaAtualVisivel,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor, insira sua senha atual.';
                      }
                      return null;
                    },
                    suffixIcon: IconButton(
                      icon: Icon(_senhaAtualVisivel
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () => setState(
                          () => _senhaAtualVisivel = !_senhaAtualVisivel),
                    ),
                  ),
                  const SizedBox(height: 20),
                  CustomTextFormField(
                    label: 'Nova Senha',
                    controller: _novaSenhaController,
                    obscureText: _novaSenhaVisivel,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor, insira a nova senha.';
                      }
                      if (value.length < 6) {
                        return 'A senha deve ter pelo menos 6 caracteres.';
                      }
                      return null;
                    },
                    suffixIcon: IconButton(
                      icon: Icon(_novaSenhaVisivel
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () => setState(
                          () => _novaSenhaVisivel = !_novaSenhaVisivel),
                    ),
                  ),
                  const SizedBox(height: 20),
                  CustomTextFormField(
                    label: 'Confirmar Nova Senha',
                    controller: _confirmarNovaSenhaController,
                    obscureText: _confirmarSenhaVisivel,
                    validator: (value) {
                      if (value != _novaSenhaController.text) {
                        return 'As senhas não coincidem.';
                      }
                      return null;
                    },
                    suffixIcon: IconButton(
                      icon: Icon(_confirmarSenhaVisivel
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () => setState(() =>
                          _confirmarSenhaVisivel = !_confirmarSenhaVisivel),
                    ),
                  ),
                  const SizedBox(height: 40),
                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: _trocarSenha,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('ALTERAR SENHA'),
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
