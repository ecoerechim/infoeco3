import 'package:flutter/material.dart';

class PhoneAuthPage extends StatelessWidget {
  const PhoneAuthPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Telefone'),
        backgroundColor: Colors.green,
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'A verificação por telefone não é necessária. Entre com e-mail e senha.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
