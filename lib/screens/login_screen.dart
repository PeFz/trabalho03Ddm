import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/app_controller.dart';
import '../theme/udesc_theme.dart';

/// Tela inicial dedicada de Login Online (Aluno: Peracio Zacchi vs Administrador: Triagem UDESC)
class LoginScreen extends StatefulWidget {
  final AppController controller;

  const LoginScreen({super.key, required this.controller});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController(
    text: 'peracio.zacchi@edu.udesc.br',
  );
  final _senhaCtrl = TextEditingController(text: 'Peracio@1234');
  final _nomeCtrl = TextEditingController(text: 'Peracio Zacchi');
  final _matriculaCtrl = TextEditingController(text: '2023104921');
  late final TextEditingController _apiUrlCtrl;

  bool _perfilSelecionadoAdmin = false;
  bool _modoCadastro = false;
  bool _mostrarConfigApi = false;

  @override
  void initState() {
    super.initState();
    _apiUrlCtrl = TextEditingController(text: widget.controller.api.baseUrl);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    _nomeCtrl.dispose();
    _matriculaCtrl.dispose();
    _apiUrlCtrl.dispose();
    super.dispose();
  }

  void _selecionarPerfilRapido(bool isAdmin) {
    setState(() {
      _perfilSelecionadoAdmin = isAdmin;
      _modoCadastro = false;
      if (isAdmin) {
        _emailCtrl.text = 'admin@achados.local';
        _senhaCtrl.text = 'Admin@1234';
      } else {
        _emailCtrl.text = 'peracio.zacchi@edu.udesc.br';
        _senhaCtrl.text = 'Peracio@1234';
      }
    });
  }

  Future<void> _entrarComoPeracio() async {
    try {
      final msg = await widget.controller.entrarComoAlunoPeracio();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: UdescColors.greenText,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: UdescColors.redDot,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _entrarComoAdmin() async {
    try {
      final msg = await widget.controller.entrarComoAdminSeed();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: UdescColors.primaryBlue,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: UdescColors.redDot,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _submeterManual() async {
    try {
      String msg;
      if (_modoCadastro) {
        msg = await widget.controller.registrarNovoUsuario(
          nome: _nomeCtrl.text,
          email: _emailCtrl.text,
          senha: _senhaCtrl.text,
          matricula: _matriculaCtrl.text,
        );
      } else {
        msg = await widget.controller.realizarLogin(
          _emailCtrl.text,
          _senhaCtrl.text,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: UdescColors.greenText,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: UdescColors.redDot,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final carregando = widget.controller.sincronizando;

        return Scaffold(
          backgroundColor: UdescColors.scaffoldBg,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
              children: [
                // Cabeçalho Institucional UDESC
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: UdescColors.primaryBlue,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: UdescColors.primaryBlue
                                .withValues(alpha: 0.25),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'U',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'UDESC • CAMPUS IBIRAMA CEAVI',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                              color: UdescColors.primaryBlue,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Achados e Perdidos',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: UdescColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: UdescColors.greenBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.cloud_done_rounded,
                            size: 14,
                            color: UdescColors.greenText,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'API Online',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: UdescColors.greenText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                const Text(
                  'Escolha como deseja acessar',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: UdescColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Selecione o perfil de Aluno (Peracio Zacchi) para cadastrar/reivindicar itens ou o perfil de Administrador para aprovar retiradas na triagem.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: UdescColors.textSecondary,
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 16),

                // ===============================================================
                // CARD 1: ACESSO RÁPIDO ALUNO — PERACIO ZACCHI
                // ===============================================================
                _QuickProfileLoginCard(
                  selected: !_perfilSelecionadoAdmin,
                  badgeText: 'PERFIL ALUNO (USER)',
                  badgeBg: const Color(0xFFDBEAFE),
                  badgeFg: UdescColors.primaryBlue,
                  avatarIniciais: 'PZ',
                  avatarColor: UdescColors.primaryBlue,
                  nome: 'Peracio Zacchi',
                  subtitulo: 'Matrícula: 2023104921 • Eng. de Software CEAVI',
                  emailCredencial: 'peracio.zacchi@edu.udesc.br',
                  descricaoPermissoes:
                      '• Explorar catálogo de pertences online (GET /api/itens)\n'
                      '• Cadastrar item encontrado ou perdido (POST /api/itens)\n'
                      '• Reivindicar item e emitir Voucher QR Code (POST /api/ocorrencias)',
                  buttonLabel: 'Entrar como Aluno (Peracio Zacchi)',
                  buttonColor: UdescColors.primaryBlue,
                  carregando: carregando && !_perfilSelecionadoAdmin,
                  onSelectTap: () => _selecionarPerfilRapido(false),
                  onLoginTap: () {
                    _selecionarPerfilRapido(false);
                    _entrarComoPeracio();
                  },
                ),
                const SizedBox(height: 14),

                // ===============================================================
                // CARD 2: ACESSO RÁPIDO ADMINISTRADOR — TRIAGEM UDESC
                // ===============================================================
                _QuickProfileLoginCard(
                  selected: _perfilSelecionadoAdmin,
                  badgeText: 'PERFIL ADMINISTRADOR (ADMIN)',
                  badgeBg: const Color(0xFFFEF3C7),
                  badgeFg: const Color(0xFFB45309),
                  avatarIniciais: 'AD',
                  avatarColor: const Color(0xFFB45309),
                  nome: 'Administrador UDESC (Triagem)',
                  subtitulo: 'Coordenação de Patrimônio & Portaria CEAVI',
                  emailCredencial: 'admin@achados.local  •  Senha: Admin@1234',
                  descricaoPermissoes:
                      '• Avaliar e Aprovar/Recusar solicitações de retirada (/aprovar, /rejeitar)\n'
                      '• Confirmar entrega física do pertence (/devolucao -> DEVOLVIDO)\n'
                      '• Gerenciar usuários (/api/auth/users) e rotas do API Gateway (:8080)',
                  buttonLabel: 'Entrar como Administrador (Triagem)',
                  buttonColor: const Color(0xFF0F172A),
                  carregando: carregando && _perfilSelecionadoAdmin,
                  onSelectTap: () => _selecionarPerfilRapido(true),
                  onLoginTap: () {
                    _selecionarPerfilRapido(true);
                    _entrarComoAdmin();
                  },
                ),
                const SizedBox(height: 20),

                // ===============================================================
                // FORMULÁRIO MANUAL DE LOGIN / CADASTRO JWT (auth-service)
                // ===============================================================
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              _modoCadastro
                                  ? 'Novo Cadastro no Auth-Service'
                                  : 'Login Manual com Credenciais JWT',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: UdescColors.textPrimary,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(
                              () => _modoCadastro = !_modoCadastro,
                            ),
                            child: Text(
                              _modoCadastro ? 'Fazer Login' : 'Criar Conta',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_modoCadastro) ...[
                        TextField(
                          controller: _nomeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nome do Aluno',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _matriculaCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Matrícula UDESC',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      TextField(
                        controller: _emailCtrl,
                        decoration: const InputDecoration(
                          labelText: 'E-mail (/api/auth/login)',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _senhaCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Senha',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: carregando ? null : _submeterManual,
                          icon: const Icon(Icons.vpn_key_outlined, size: 18),
                          label: Text(
                            _modoCadastro
                                ? 'Registrar no Backend (POST /api/auth/register)'
                                : 'Autenticar Credenciais (POST /api/auth/login)',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ===============================================================
                // CONFIGURAÇÃO DE ENDPOINT DO BACKEND (DOCKER LOCAL / RENDER)
                // ===============================================================
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF3FA),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFDCE6F5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () => setState(
                          () => _mostrarConfigApi = !_mostrarConfigApi,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.hub_outlined,
                              size: 18,
                              color: UdescColors.primaryBlue,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Endpoint API: ${widget.controller.api.baseUrl}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: UdescColors.primaryBlue,
                                ),
                              ),
                            ),
                            Text(
                              _mostrarConfigApi ? 'Ocultar' : 'Trocar URL',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: UdescColors.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_mostrarConfigApi) ...[
                        const SizedBox(height: 12),
                        ...BackendEnvironment.presets.map(
                          (env) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  widget.controller.api.aplicarPreset(env);
                                  _apiUrlCtrl.text = env.gatewayBaseUrl;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: widget.controller.api.baseUrl ==
                                            env.gatewayBaseUrl
                                        ? UdescColors.primaryBlue
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      widget.controller.api.baseUrl ==
                                              env.gatewayBaseUrl
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_off,
                                      size: 16,
                                      color: UdescColors.primaryBlue,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${env.name}\n${env.gatewayBaseUrl}',
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuickProfileLoginCard extends StatelessWidget {
  final bool selected;
  final String badgeText;
  final Color badgeBg;
  final Color badgeFg;
  final String avatarIniciais;
  final Color avatarColor;
  final String nome;
  final String subtitulo;
  final String emailCredencial;
  final String descricaoPermissoes;
  final String buttonLabel;
  final Color buttonColor;
  final bool carregando;
  final VoidCallback onSelectTap;
  final VoidCallback onLoginTap;

  const _QuickProfileLoginCard({
    required this.selected,
    required this.badgeText,
    required this.badgeBg,
    required this.badgeFg,
    required this.avatarIniciais,
    required this.avatarColor,
    required this.nome,
    required this.subtitulo,
    required this.emailCredencial,
    required this.descricaoPermissoes,
    required this.buttonLabel,
    required this.buttonColor,
    required this.carregando,
    required this.onSelectTap,
    required this.onLoginTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelectTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? buttonColor : const Color(0xFFE2E8F0),
            width: selected ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: buttonColor.withValues(alpha: selected ? 0.08 : 0.02),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: badgeFg,
                    ),
                  ),
                ),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  color: selected ? buttonColor : Colors.grey.shade300,
                  size: 22,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: avatarColor.withValues(alpha: 0.14),
                  child: Text(
                    avatarIniciais,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: avatarColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nome,
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w900,
                          color: UdescColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitulo,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: UdescColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Login API: $emailCredencial',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: UdescColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              descricaoPermissoes,
              style: const TextStyle(
                fontSize: 12,
                color: UdescColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: buttonColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: carregando ? null : onLoginTap,
                icon: carregando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.login_rounded, size: 18),
                label: Text(
                  buttonLabel,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
