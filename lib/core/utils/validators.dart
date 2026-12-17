// validators.dart
// Funções utilitárias para validação de campos comuns (CPF, CNPJ, email, senha forte)

import 'package:flutter/services.dart';

// Validação de CPF brasileiro
bool validarCPF(String cpf) {
  cpf = cpf.replaceAll(RegExp(r'[^0-9]'), '');
  if (cpf.length != 11 || RegExp(r'^(\d)\1*$').hasMatch(cpf)) {
    return false;
  }
  List<int> numbers = cpf.split('').map(int.parse).toList();
  int sum = 0;
  for (int i = 0; i < 9; i++) {
    sum += numbers[i] * (10 - i);
  }
  int firstDigit = (sum * 10) % 11;
  if (firstDigit == 10) {
    firstDigit = 0;
  }
  if (numbers[9] != firstDigit) {
    return false;
  }
  sum = 0;
  for (int i = 0; i < 10; i++) {
    sum += numbers[i] * (11 - i);
  }
  int secondDigit = (sum * 10) % 11;
  if (secondDigit == 10) {
    secondDigit = 0;
  }
  return numbers[10] == secondDigit;
}

// Validação de CNPJ brasileiro (apenas formato e não repetido)
bool validarCNPJ(String cnpj) {
  final cleaned = cnpj.replaceAll(RegExp(r'[^0-9]'), '');
  return cleaned.length == 14 && !RegExp(r'^(\d)\1*$').hasMatch(cleaned);
}

// Validação básica de email
bool validarEmail(String email) {
  return email.contains('@') && email.contains('.') && email.length >= 6;
}

// Validação de senha forte
Map<String, bool> requisitosSenha(String senha) {
  return {
    'Mínimo de 6 caracteres': senha.length >= 6,
    'Pelo menos uma letra': RegExp(r'[A-Za-z]').hasMatch(senha),
    'Pelo menos um número': RegExp(r'\d').hasMatch(senha),
    'Pelo menos um caractere especial (. , ; ! @ # \$ & * ~)': RegExp(r'[.,;!@#\$&*~]').hasMatch(senha),
  };
}

bool validarSenhaForte(String senha) {
  final reqs = requisitosSenha(senha);
  return reqs.values.every((v) => v);
}

// Validação de telefone brasileiro (formato internacional)
bool validarTelefone(String telefone) {
  final cleaned = telefone.replaceAll(RegExp(r'[^0-9]'), '');
  return cleaned.length == 13 && cleaned.startsWith('55');
}
