import 'package:flutter/material.dart';

class ConfiguracoesPage extends StatelessWidget {
  const ConfiguracoesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurações'),
        backgroundColor: Colors.green,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Autenticação segura'),
            subtitle: Text(
              'O acesso é validado pelo Firebase. CPF/CNPJ e telefone não são alterados nesta tela.',
            ),
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.storage_outlined),
            title: Text('Dados e documentos'),
            subtitle: Text(
              'Os dados de negócio são tratados pela API do InfoEco. Documentos enviados ficam privados e são acessados conforme seu perfil.',
            ),
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Preferências'),
            subtitle: Text(
              'Não há preferências locais configuráveis no momento.',
            ),
          ),
        ],
      ),
    );
  }
}
