import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:infoeco_client/features/auth/data/models/login_response.dart';
import 'package:infoeco_client/features/auth/presentation/controllers/auth_controller.dart';
import 'package:infoeco_client/features/ajuda/presentation/pages/ajuda_page.dart';
import 'package:infoeco_client/features/calendario/presentation/pages/calendario_page.dart';
import 'package:infoeco_client/features/cooperativas/presentation/pages/cooperativas_page.dart';
import 'package:infoeco_client/features/cooperados/presentation/pages/cooperados_page.dart';
import 'package:infoeco_client/features/configuracoes/presentation/pages/configuracoes_page.dart';
import 'package:infoeco_client/features/documentos/presentation/pages/documentos_page.dart';
import 'package:infoeco_client/features/financeiro/presentation/pages/finance_page.dart';
import 'package:infoeco_client/features/materiais/presentation/pages/materiais_coletados_page.dart';
import 'package:infoeco_client/features/materiais/presentation/pages/materiais_page.dart';
import 'package:infoeco_client/features/materiais/presentation/pages/registrar_coleta_page.dart';
import 'package:infoeco_client/features/menu/data/datasources/menu_firebase_datasource.dart';
import 'package:infoeco_client/features/menu/data/repositories/menu_repository_impl.dart';
import 'package:infoeco_client/features/menu/presentation/controllers/menu_controller.dart'
    as menu_feature;
import 'package:infoeco_client/features/perfil/data/datasources/user_profile_datasource.dart';
import 'package:infoeco_client/features/perfil/presentation/pages/perfil_page.dart';
import 'package:infoeco_client/features/presencas/presentation/pages/presencas_cooperativa_page.dart';
import 'package:infoeco_client/features/presencas/presentation/pages/presencas_page.dart';
import 'package:infoeco_client/main.dart';
import 'package:infoeco_client/widgets/large_menu_button.dart';

// Legacy screens were already migrated or intentionally removed.

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  late final menu_feature.MenuController _menuController;

  @override
  void initState() {
    super.initState();
    _menuController = menu_feature.MenuController(
      MenuRepositoryImpl(MenuFirebaseDatasource()),
    )..addListener(_onControllerChanged);
    _menuController.loadProfile();
  }

  @override
  void dispose() {
    _menuController
      ..removeListener(_onControllerChanged)
      ..dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _abrirComoCooperativa(
    BuildContext context,
    Widget Function(String cooperativaUid, String prefeituraUid) builder,
  ) async {
    final prefeituraUid = _menuController.state.profile?.prefeituraUid;
    if (prefeituraUid == null) return;
    final cooperativas = await _menuController.loadCooperatives(prefeituraUid);
    if (!context.mounted) return;
    if (cooperativas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhuma cooperativa vinculada.')),
      );
      return;
    }
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Selecione uma Cooperativa'),
        children: cooperativas
            .map((cooperative) => SimpleDialogOption(
                  child: Text(cooperative.name),
                  onPressed: () => Navigator.pop(context, cooperative.id),
                ))
            .toList(),
      ),
    );
    if (selected != null) {
      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => builder(selected, prefeituraUid),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _menuController.state;
    final authState = context.watch<AuthController>().state;

    if (state.isLoading) {
      return Scaffold(
        appBar:
            AppBar(title: const Text('Menu'), backgroundColor: Colors.green),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    UserProfileInfo? profile = state.profile;

    if (profile == null && authState.user is LoginResponse) {
      final loginUser = authState.user as LoginResponse;
      final roleString = loginUser.role.toLowerCase();
      final userRole = UserRole.values.firstWhere(
        (e) => e.toString().split('.').last == roleString,
        orElse: () => UserRole.unknown,
      );
      profile = UserProfileInfo(role: userRole);
    }

    if (profile == null || profile.role == UserRole.unknown) {
      return Scaffold(
        appBar:
            AppBar(title: const Text('Menu'), backgroundColor: Colors.green),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                state.errorMessage ?? 'Erro ao carregar perfil.',
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => _menuController.loadProfile(),
                child: const Text('Tentar Novamente'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () async {
                  await _menuController.signOut();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => const MyApp()),
                    (Route<dynamic> route) => false,
                  );
                },
                child: const Text('Sair'),
              ),
            ],
          ),
        ),
      );
    }

    final isAdmin = profile.role == UserRole.admin;
    final isPrefeitura = profile.role == UserRole.prefeitura;
    final isCooperativa = profile.role == UserRole.cooperativa;
    final isCooperado = profile.role == UserRole.cooperado;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          final bool confirmLogout = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Confirmar Saída'),
                  content: const Text(
                      'Você tem certeza que deseja sair da conta?'),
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

          if (confirmLogout) {
            await _menuController.signOut();
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const MyApp()),
              (Route<dynamic> route) => false,
            );
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Menu'),
          backgroundColor: Colors.green,
          automaticallyImplyLeading: false,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              final bool confirmLogout = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Confirmar Saída'),
                      content: const Text(
                          'Você tem certeza que deseja sair da conta?'),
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

              if (confirmLogout) {
                await _menuController.signOut();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const MyApp()),
                  (Route<dynamic> route) => false,
                );
              }
            },
          ),
        ),
        body: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _menuItem(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const PerfilPage()),
                      ),
                      text: 'PERFIL',
                      color: const Color.fromARGB(255, 255, 179, 65),
                    ),
                    if (isAdmin)
                      ..._buildAdminButtons(context)
                    else if (isPrefeitura)
                      ..._buildPrefeituraButtons(context, profile.prefeituraUid)
                    else if (isCooperativa)
                      ..._buildCooperativaButtons(
                          context, profile.cooperativaUid)
                    else if (isCooperado)
                      ..._buildCooperadoButtons(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildAdminButtons(BuildContext context) {
    return [
      _menuItem(
        onPressed: () => _openPage(context, const DocumentosPage()),
        text: 'GERENCIAR DOCUMENTOS',
        color: Colors.blueGrey,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const CalendarioPage()),
        text: 'CALENDÁRIO',
        color: Colors.orange,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const ConfiguracoesPage()),
        text: 'CONFIGURAÇÕES',
        color: const Color.fromARGB(255, 255, 179, 65),
      ),
      _menuItem(
        onPressed: () => _openPage(context, const AjudaPage()),
        text: 'AJUDA',
        color: Colors.teal,
      ),
    ];
  }

  List<Widget> _buildPrefeituraButtons(
    BuildContext context,
    String? prefeituraId,
  ) {
    return [
      _menuItem(
        onPressed: () {
          final id = prefeituraId?.trim();
          if (id == null || id.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Não foi possível identificar a Prefeitura.'),
              ),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CooperativasPage(prefeituraId: id),
            ),
          );
        },
        text: 'COOPERATIVAS',
        color: Colors.teal,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const CalendarioPage()),
        text: 'AGENDAR REUNIÕES',
        color: Colors.indigo,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const DocumentosPage()),
        text: 'CONSULTAR DOCUMENTOS',
        color: Colors.blueGrey,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const DocumentosPage()),
        text: 'APROVAR DOCUMENTOS',
        color: Colors.blueGrey,
      ),
      _menuItem(
        onPressed: () => _abrirComoCooperativa(
            context,
            (coopUid, prefUid) => MateriaisPage(
                  viewOnly: true,
                  cooperativaId: coopUid,
                )),
        text: 'GERENCIAR TIPOS DE MATERIAIS',
        color: Colors.orange,
      ),
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const FinancePage(prefeitura: true),
          ),
        ),
        text: 'HISTÓRICO FINANCEIRO',
        color: Colors.deepPurple,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const ConfiguracoesPage()),
        text: 'CONFIGURAÇÕES',
        color: const Color.fromARGB(255, 255, 179, 65),
      ),
      _menuItem(
        onPressed: () => _openPage(context, const AjudaPage()),
        text: 'AJUDA',
        color: Colors.teal,
      ),
    ];
  }

  void _openFinanceForCooperativa(BuildContext context, String? cooperativaId) {
    final id = cooperativaId?.trim();
    if (id == null || id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Não foi possível identificar a Cooperativa.')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FinancePage(cooperativaId: id),
      ),
    );
  }

  List<Widget> _buildCooperativaButtons(
    BuildContext context,
    String? cooperativaId,
  ) {
    return [
      _menuItem(
        onPressed: () {
          final id = cooperativaId?.trim();
          if (id == null || id.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Não foi possível identificar a Cooperativa.'),
              ),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CooperadosPage(cooperativaId: id),
            ),
          );
        },
        text: 'COOPERADOS',
        color: Colors.green,
      ),
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const MateriaisPage(viewOnly: false),
          ),
        ),
        text: 'ENTRADA DE MATERIAIS',
        color: Colors.orange,
      ),
      _menuItem(
        onPressed: () => _openFinanceForCooperativa(context, cooperativaId),
        text: 'REGISTRAR VENDA',
        color: Colors.blue,
      ),
      _menuItem(
        onPressed: () => _openFinanceForCooperativa(context, cooperativaId),
        text: 'CONSULTAR ESTOQUE',
        color: Colors.blue,
      ),
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MateriaisColetadosPage(
              cooperativaId: cooperativaId,
            ),
          ),
        ),
        text: 'CONSULTAR REGISTROS',
        color: Colors.deepPurple,
      ),
      _menuItem(
        onPressed: () => _openFinanceForCooperativa(context, cooperativaId),
        text: 'CONSULTAR PARTILHAS',
        color: Colors.cyan,
      ),
      _menuItem(
        onPressed: () => _openFinanceForCooperativa(context, cooperativaId),
        text: 'CONSULTAR PAGAMENTOS',
        color: Colors.cyan,
      ),
      _menuItem(
        onPressed: () => _openFinanceForCooperativa(context, cooperativaId),
        text: 'CONSULTAR HISTÓRICO',
        color: Colors.deepPurple,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const DocumentosPage()),
        text: 'ENVIAR DOCUMENTOS',
        color: Colors.teal,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const DocumentosPage()),
        text: 'ATUALIZAR DOCUMENTOS',
        color: Colors.teal,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const DocumentosPage()),
        text: 'CONSULTAR VENCIMENTOS',
        color: Colors.blueGrey,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const CalendarioPage()),
        text: 'CALENDÁRIO',
        color: Colors.orange,
      ),
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => const PresencasCooperativaPage()),
        ),
        text: 'GERENCIAR PRESENÇAS',
        color: const Color.fromARGB(255, 255, 196, 0),
      ),
      _menuItem(
        onPressed: () {
          final id = cooperativaId?.trim();
          if (id == null || id.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Não foi possível identificar a Cooperativa.')),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MateriaisColetadosPage(cooperativaId: id),
            ),
          );
        },
        text: 'CONSULTAR COLETAS DA COOPERATIVA',
        color: Colors.amber,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const ConfiguracoesPage()),
        text: 'CONFIGURAÇÕES',
        color: const Color.fromARGB(255, 255, 179, 65),
      ),
      _menuItem(
        onPressed: () => _openPage(context, const AjudaPage()),
        text: 'AJUDA',
        color: Colors.teal,
      ),
    ];
  }

  List<Widget> _buildCooperadoButtons(BuildContext context) {
    return [
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const PerfilPage()),
        ),
        text: 'VISUALIZAR MEUS DADOS',
        color: const Color.fromARGB(255, 255, 179, 65),
      ),
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const PerfilPage()),
        ),
        text: 'ATUALIZAR TELEFONE/ENDEREÇO',
        color: const Color.fromARGB(255, 255, 179, 65),
      ),
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const PresencasPage()),
        ),
        text: 'PRESENÇA',
        color: const Color.fromARGB(255, 255, 196, 0),
      ),
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const RegistrarColetaPage()),
        ),
        text: 'REGISTRAR PESAGEM',
        color: const Color.fromARGB(255, 255, 179, 65),
      ),
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => const MateriaisColetadosPage()),
        ),
        text: 'MATERIAIS EM MEU NOME',
        color: const Color.fromARGB(255, 255, 179, 65),
      ),
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const FinancePage(cooperado: true),
          ),
        ),
        text: 'CONSULTAR PARTILHAS',
        color: const Color.fromARGB(255, 29, 145, 64),
      ),
      _menuItem(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const FinancePage(cooperado: true),
          ),
        ),
        text: 'CONSULTAR PAGAMENTOS',
        color: const Color.fromARGB(255, 29, 145, 64),
      ),
      _menuItem(
        onPressed: () => _openPage(context, const DocumentosPage()),
        text: 'CONSULTAR DOCUMENTOS',
        color: Colors.teal,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const CalendarioPage()),
        text: 'CONFIRMAR PRESENÇA REUNIÕES',
        color: Colors.orange,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const CalendarioPage()),
        text: 'CONSULTAR CALENDÁRIO',
        color: Colors.orange,
      ),
      _menuItem(
        onPressed: () => _openPage(context, const ConfiguracoesPage()),
        text: 'CONFIGURAÇÕES',
        color: const Color.fromARGB(255, 255, 179, 65),
      ),
      _menuItem(
        onPressed: () => _openPage(context, const AjudaPage()),
        text: 'AJUDA',
        color: Colors.teal,
      ),
    ];
  }

  void _openPage(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  Widget _menuItem({
    required VoidCallback onPressed,
    required String text,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: LargeMenuButton(
        onPressed: onPressed,
        backgroundColor: color,
        child: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}
