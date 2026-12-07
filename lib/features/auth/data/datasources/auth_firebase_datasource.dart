import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:infoeco_client/core/utils/firebase_helper.dart';

class AuthFirebaseDatasource {
  final FirebaseAuth? _auth;

  AuthFirebaseDatasource({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseHelper.auth;

  bool get isAvailable => _auth != null;

  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String errorMessage) onVerificationFailed,
  }) async {
    if (_auth == null) {
      if (!kDebugMode) {
        onVerificationFailed(
          'Serviço de autenticação Firebase não está configurado.',
        );
        return;
      }
      debugPrint('AuthFirebaseDatasource: USANDO MODO DE SIMULAÇÃO (DEBUG)');
      await Future.delayed(const Duration(seconds: 1));
      onCodeSent('verificationId_debug_123456');
      return;
    }

    try {
      await _auth!.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // No Android, isso pode acontecer automaticamente em alguns casos.
          // Por enquanto, focamos no fluxo de código manual via SMS.
        },
        verificationFailed: (FirebaseAuthException e) {
          debugPrint('Firebase Auth Error: ${e.code} - ${e.message}');
          onVerificationFailed(e.message ?? 'Erro na verificação do Firebase');
        },
        codeSent: (String verificationId, int? resendToken) {
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (e) {
      onVerificationFailed(e.toString());
    }
  }

  Future<void> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    if (_auth == null &&
        kDebugMode &&
        verificationId == 'verificationId_debug_123456') {
      if (smsCode == '123456') {
        debugPrint('AuthFirebaseDatasource: OTP Simulado validado com sucesso!');
        return;
      } else {
        throw Exception('Código OTP simulado inválido. Use 123456');
      }
    }

    if (_auth == null) {
      throw Exception('Serviço de SMS (Firebase) não disponível nesta plataforma.');
    }
    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      // Tenta fazer o sign-in com a credencial para validar o código
      await _auth!.signInWithCredential(credential);
    } catch (e) {
      throw Exception('Código OTP inválido ou expirado');
    }
  }

  Future<String> signInWithCustomToken(String customToken) async {
    final auth = _auth;
    if (auth == null) {
      throw StateError('Firebase Authentication não está disponível.');
    }
    if (customToken.trim().isEmpty) {
      throw const FormatException('A API não retornou uma credencial Firebase.');
    }

    final credential = await auth.signInWithCustomToken(customToken);
    return _idTokenFor(credential.user);
  }

  Future<String> linkEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    final user = auth?.currentUser;
    if (auth == null || user == null) {
      throw StateError(
        'Verifique o telefone antes de criar a conta com e-mail e senha.',
      );
    }

    try {
      final alreadyLinked = user.providerData.any(
        (provider) =>
            provider.providerId == EmailAuthProvider.PROVIDER_ID &&
            provider.email?.toLowerCase() == email.trim().toLowerCase(),
      );
      if (alreadyLinked) {
        return await _idTokenFor(user);
      }

      final credential = EmailAuthProvider.credential(
        email: email.trim(),
        password: password,
      );
      final linkedUser = await user.linkWithCredential(credential);
      return await _idTokenFor(linkedUser.user);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'email-already-in-use' ||
          error.code == 'credential-already-in-use') {
        throw Exception('Este e-mail já está vinculado a outra conta.');
      }
      if (error.code == 'weak-password') {
        throw Exception('A senha deve ter pelo menos 6 caracteres.');
      }
      rethrow;
    }
  }

  Future<String> _idTokenFor(User? user) async {
    if (user == null) {
      throw StateError('Firebase não retornou um usuário autenticado.');
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw StateError('Firebase não retornou um ID token válido.');
    }
    return token;
  }
}
