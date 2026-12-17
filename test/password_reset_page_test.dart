import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infoeco_client/features/auth/data/models/login_response.dart';
import 'package:infoeco_client/features/auth/data/models/register_request.dart';
import 'package:infoeco_client/features/auth/domain/repositories/auth_repository.dart';
import 'package:infoeco_client/features/auth/domain/usecases/send_password_reset_email_use_case.dart';
import 'package:infoeco_client/features/auth/presentation/pages/password_reset_page.dart';
import 'package:provider/provider.dart';

class _PasswordResetRepository implements AuthRepository {
  String? requestedEmail;

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    requestedEmail = email;
  }

  @override
  Future<LoginResponse> login({
    required String identifier,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> register(RegisterRequest request) => throw UnimplementedError();

  @override
  Future<void> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> verifyPhone({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String errorMessage) onVerificationFailed,
  }) =>
      throw UnimplementedError();
}

void main() {
  testWidgets('sends a validated email and displays generic confirmation',
      (tester) async {
    final repository = _PasswordResetRepository();
    final useCase = SendPasswordResetEmailUseCase(repository);
    await tester.pumpWidget(
      Provider<SendPasswordResetEmailUseCase>.value(
        value: useCase,
        child: const MaterialApp(home: PasswordResetPage()),
      ),
    );

    await tester.enterText(
      find.byType(TextFormField),
      ' pessoa@example.com ',
    );
    await tester.tap(find.text('ENVIAR LINK'));
    await tester.pumpAndSettle();

    expect(repository.requestedEmail, 'pessoa@example.com');
    expect(
      find.text(
        'Se houver uma conta associada a esse e-mail, você receberá instruções para redefinir a senha.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('rejects invalid email without sending a reset request',
      (tester) async {
    final repository = _PasswordResetRepository();
    await tester.pumpWidget(
      Provider<SendPasswordResetEmailUseCase>.value(
        value: SendPasswordResetEmailUseCase(repository),
        child: const MaterialApp(home: PasswordResetPage()),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'not-an-email');
    await tester.tap(find.text('ENVIAR LINK'));
    await tester.pump();

    expect(find.text('Informe um e-mail válido.'), findsOneWidget);
    expect(repository.requestedEmail, isNull);
  });
}
