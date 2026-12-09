import 'package:flutter/material.dart';

class AjudaPage extends StatelessWidget {
  const AjudaPage({super.key});

  static const _questions = <_Faq>[
    _Faq(
      'Como atualizar meu perfil?',
      'Acesse Perfil no menu. Nome e endereço podem ser alterados; o telefone de login precisa ser verificado novamente.',
    ),
    _Faq(
      'Como enviar documentos?',
      'Abra Documentos, selecione um arquivo PDF, JPG ou PNG de até 10 MB e informe o tipo e a validade, se houver.',
    ),
    _Faq(
      'Como confirmar presença em uma reunião?',
      'Abra Calendário e toque em Confirmar no evento desejado. A confirmação fica vinculada à sua conta.',
    ),
    _Faq(
      'Quem pode aprovar documentos?',
      'A cooperativa revisa documentos enviados por seus cooperados. A prefeitura revisa documentos do seu escopo.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajuda'),
        backgroundColor: Colors.green,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Perguntas frequentes',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final item in _questions)
            Card(
              child: ExpansionTile(
                title: Text(item.question),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(item.answer),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'Se o problema persistir, entre em contato com o suporte da sua cooperativa ou prefeitura.',
          ),
        ],
      ),
    );
  }
}

class _Faq {
  const _Faq(this.question, this.answer);

  final String question;
  final String answer;
}
