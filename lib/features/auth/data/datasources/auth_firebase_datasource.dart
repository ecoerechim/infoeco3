class AuthFirebaseDatasource {
  bool get isAvailable => false;

  Future<void> sendPasswordResetEmail(String email) async {
    throw StateError('Redefinição de senha deve ser feita pela API Java.');
  }

  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String errorMessage) onVerificationFailed,
  }) async {
    throw StateError('Verificação de telefone não é usada pelo aplicativo.');
  }

  Future<void> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    throw StateError('Verificação de SMS não é usada pelo aplicativo.');
  }

  Future<String> signInWithCustomToken(String customToken) async {
    throw StateError(
        'Login deve ser feito pela API Java, sem Firebase no cliente.');
  }

  Future<String> linkEmailAndPassword({
    required String email,
    required String password,
  }) async {
    throw StateError(
        'Cadastro deve ser feito pela API Java, sem Firebase no cliente.');
  }
}
