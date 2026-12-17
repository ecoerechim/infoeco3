// Este arquivo é o ponto de entrada principal do aplicativo.
// Ele inicializa o Firebase e define a tela inicial do aplicativo.

import 'package:flutter/material.dart';
import 'package:infoeco_client/features/auth/presentation/pages/login_page.dart';
import 'package:infoeco_client/features/auth/presentation/pages/register_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:infoeco_client/features/auth/presentation/controllers/auth_controller.dart';
import 'package:infoeco_client/features/auth/domain/usecases/sign_in_use_case.dart';
import 'package:infoeco_client/features/auth/domain/usecases/register_use_case.dart';
import 'package:infoeco_client/features/auth/domain/usecases/send_password_reset_email_use_case.dart';
import 'package:infoeco_client/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:infoeco_client/features/auth/data/datasources/auth_api_datasource.dart';
import 'package:infoeco_client/features/auth/data/datasources/auth_firebase_datasource.dart';
import 'package:infoeco_client/core/storage/token_storage.dart';
import 'package:infoeco_client/core/storage/session_storage.dart';
import 'package:infoeco_client/core/config/api_config.dart';
import 'package:infoeco_client/features/menu/presentation/pages/menu_page.dart';
import 'package:infoeco_client/features/perfil/data/datasources/user_profile_datasource.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const String baseUrl = ApiConfig.baseUrl;

    return MultiProvider(
      providers: [
        Provider(create: (_) => TokenStorage()),
        Provider(create: (_) => AuthApiDatasource(baseUrl)),
        ProxyProvider<AuthApiDatasource, AuthRepositoryImpl>(
          update: (_, apiDatasource, __) =>
              AuthRepositoryImpl(apiDatasource, null),
        ),
        ProxyProvider<AuthRepositoryImpl, SignInUseCase>(
          update: (_, repository, __) => SignInUseCase(repository),
        ),
        ProxyProvider<AuthRepositoryImpl, RegisterUseCase>(
          update: (_, repository, __) => RegisterUseCase(repository),
        ),
        ProxyProvider<AuthRepositoryImpl, SendPasswordResetEmailUseCase>(
          update: (_, repository, __) =>
              SendPasswordResetEmailUseCase(repository),
        ),
        ChangeNotifierProxyProvider3<SignInUseCase, RegisterUseCase,
            TokenStorage, AuthController>(
          create: (context) => AuthController(
            context.read<SignInUseCase>(),
            context.read<RegisterUseCase>(),
            context.read<TokenStorage>(),
          ),
          update: (context, signInUseCase, registerUseCase, tokenStorage,
                  previous) =>
              previous ??
              AuthController(signInUseCase, registerUseCase, tokenStorage),
        ),
      ],
      child: MaterialApp(
        title: 'InfoEco',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.green, // Cor primária
          // Define um tema global para todos os ElevatedButtons no aplicativo.
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0)),
            ),
          ),
        ),
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('pt', 'BR'),
        ],
        home: const MyHomePage(title: 'InfoEco'),
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  bool _isCheckingSession = true;
  bool _hasSession = false;
  String? _sessionError;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final token = await TokenStorage().getValidToken();
    final userId = await SessionStorage().getUserId();
    if (token == null || token.isEmpty || userId == null || userId.isEmpty) {
      if (!mounted) return;
      setState(() {
        _isCheckingSession = false;
        _hasSession = false;
      });
      return;
    }

    setState(() {
      _isCheckingSession = true;
      _sessionError = null;
    });
    try {
      await UserProfileService().getUserProfileInfo();
      if (!mounted) return;
      setState(() {
        _hasSession = true;
        _isCheckingSession = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _hasSession = false;
        _sessionError = error.toString();
        _isCheckingSession = false;
      });
    }
  }

  Future<void> _useDifferentAccount() async {
    await TokenStorage().clear();
    await SessionStorage().clearSession();
    if (!mounted) return;
    setState(() {
      _hasSession = false;
      _sessionError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_hasSession) return const MenuPage();
    if (_sessionError != null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.green,
          title: Text(widget.title),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'Não foi possível validar a sessão. Verifique a conexão e tente novamente.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _sessionError!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _restoreSession,
                  child: const Text('Tentar novamente'),
                ),
                TextButton(
                  onPressed: _useDifferentAccount,
                  child: const Text('Usar outra conta'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final bool confirmExit = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Confirmar Saída'),
                content: const Text(
                    'Você tem certeza que deseja sair do aplicativo?'),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancelar'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Sair'),
                  ),
                ],
              ),
            ) ??
            false;

        if (confirmExit && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.green,
          title: Text(widget.title),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image(
                image: const AssetImage(
                  'assets/img/LogoNome.png',
                ),
                width: 250,
                height: 250,
              ),
              const Padding(padding: EdgeInsets.all(10)),
              const Padding(padding: EdgeInsets.only(bottom: 70)),
              ElevatedButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (context) => const LoginPage())),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  minimumSize: const Size(300, 75),
                ),
                child: const Text('INICIAR SESSÃO',
                    style: TextStyle(color: Colors.white)),
              ),
              const Padding(padding: EdgeInsets.all(10)),
              ElevatedButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const RegisterPage())),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  minimumSize: const Size(300,
                      75), // Re-apply specific size if needed, or remove for full responsiveness
                ),
                child: const Text('CRIAR CONTA',
                    style: TextStyle(color: Colors.white)),
              ),
              const Padding(padding: EdgeInsets.all(10)),
            ],
          ),
        ),
      ),
    );
  }
}
