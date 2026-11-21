import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/app_controller.dart';
import '../theme/udesc_theme.dart';
import '../widgets/udesc_header.dart';

class AuthAdminScreen extends StatefulWidget {
  final AppController controller;

  const AuthAdminScreen({super.key, required this.controller});

  @override
  State<AuthAdminScreen> createState() => _AuthAdminScreenState();
}

class _AuthAdminScreenState extends State<AuthAdminScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  final _emailCtrl = TextEditingController(
    text: 'peracio.zacchi@edu.udesc.br',
  );
  final _senhaCtrl = TextEditingController(text: 'Peracio@1234');
  final _nomeRegCtrl = TextEditingController(text: 'Peracio Zacchi');
  final _matriculaRegCtrl = TextEditingController(text: '2023104921');
  late final TextEditingController _urlCtrl;

  bool _modoCadastro = false;
  bool _carregando = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _urlCtrl = TextEditingController(text: widget.controller.api.baseUrl);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    _nomeRegCtrl.dispose();
    _matriculaRegCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _executarAuth() async {
    setState(() => _carregando = true);
    try {
      String msg;
      if (_modoCadastro) {
        msg = await widget.controller.registrarNovoUsuario(
          nome: _nomeRegCtrl.text,
          email: _emailCtrl.text,
          senha: _senhaCtrl.text,
          matricula: _matriculaRegCtrl.text,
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
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final user = widget.controller.usuarioAtual;

        return Scaffold(
          backgroundColor: UdescColors.scaffoldBg,
          body: SafeArea(
            child: Column(
              children: [
                UdescHeader(
                  subtitulo: 'Conta JWT & Microsserviços',
                  mostrarVoltar: true,
                  usuarioLogado: user,
                ),
                Container(
                  color: Colors.white,
                  child: TabBar(
                    controller: _tabCtrl,
                    labelColor: UdescColors.primaryBlue,
                    unselectedLabelColor: UdescColors.textMuted,
                    indicatorColor: UdescColors.primaryBlue,
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                    tabs: const [
                      Tab(text: 'Auth JWT'),
                      Tab(text: 'Usuários API'),
                      Tab(text: 'API Gateway'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      // ABA 1: LOGIN E CADASTRO (auth-service)
                      ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border:
                                  Border.all(color: const Color(0xFFE6ECF5)),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: UdescColors.primaryBlueLight,
                                  child: Text(
                                    user.iniciais,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: UdescColors.primaryBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user.nome,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        '${user.email} • Papel: ${user.role.name}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: UdescColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    user.role.name,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  backgroundColor: user.isAdmin
                                      ? const Color(0xFFB45309)
                                      : UdescColors.primaryBlue,
                                  padding: EdgeInsets.zero,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          const Text(
                            'Troca Rápida de Perfil Online (/api/auth/login)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: UdescColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: UdescColors.primaryBlue,
                                  ),
                                  onPressed: _carregando
                                      ? null
                                      : () async {
                                          setState(() {
                                            _modoCadastro = false;
                                            _emailCtrl.text =
                                                'peracio.zacchi@edu.udesc.br';
                                            _senhaCtrl.text = 'Peracio@1234';
                                          });
                                          await _executarAuth();
                                        },
                                  icon: const Icon(
                                    Icons.school_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Aluno: Peracio Zacchi',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0F172A),
                                  ),
                                  onPressed: _carregando
                                      ? null
                                      : () async {
                                          setState(() {
                                            _modoCadastro = false;
                                            _emailCtrl.text =
                                                'admin@achados.local';
                                            _senhaCtrl.text = 'Admin@1234';
                                          });
                                          await _executarAuth();
                                        },
                                  icon: const Icon(
                                    Icons.admin_panel_settings_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Admin (Seed)',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border:
                                  Border.all(color: const Color(0xFFE6ECF5)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _modoCadastro
                                      ? 'Cadastrar Usuário (POST /api/auth/register)'
                                      : 'Autenticar JWT (POST /api/auth/login)',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: UdescColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                if (_modoCadastro) ...[
                                  TextField(
                                    controller: _nomeRegCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Nome Completo (2-100 chars)',
                                      prefixIcon: Icon(Icons.person_outline),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _matriculaRegCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Matrícula UDESC',
                                      prefixIcon: Icon(Icons.badge_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                TextField(
                                  controller: _emailCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'E-mail Institucional',
                                    prefixIcon: Icon(Icons.email_outlined),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _senhaCtrl,
                                  obscureText: true,
                                  decoration: const InputDecoration(
                                    labelText:
                                        'Senha (mín. 8 chars, 1 letra e 1 número)',
                                    prefixIcon: Icon(Icons.lock_outline),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed:
                                        _carregando ? null : _executarAuth,
                                    icon: const Icon(
                                      Icons.login_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _modoCadastro
                                          ? 'Criar Conta no Auth-Service'
                                          : 'Entrar e Obter Token JWT',
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Center(
                                  child: TextButton(
                                    onPressed: () => setState(
                                      () => _modoCadastro = !_modoCadastro,
                                    ),
                                    child: Text(
                                      _modoCadastro
                                          ? 'Já possui conta? Fazer Login'
                                          : 'Novo estudante? Criar conta (/api/auth/register)',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: () async {
                              try {
                                final qtd = await widget.controller
                                    .popularBancoBackendComItensUdesc();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '$qtd itens enviados via POST para o banco PostgreSQL do item-service!',
                                    ),
                                    backgroundColor: UdescColors.greenText,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      e
                                          .toString()
                                          .replaceFirst('Exception: ', ''),
                                    ),
                                    backgroundColor: UdescColors.redDot,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.cloud_upload_outlined),
                            label: const Text(
                              'Popular Banco PostgreSQL da API (POST /itens)',
                            ),
                          ),
                        ],
                      ),

                      // ABA 2: GESTÃO DE USUÁRIOS (/api/auth/users)
                      ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          const Text(
                            'Usuários no Auth-Service (GET /api/auth/users)',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: UdescColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Exclusivo para ADMIN. Desativar um usuário publica `usuario.desativado` no RabbitMQ e cancela suas ocorrências ativas.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: UdescColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (widget.controller.usuariosCadastrados.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Text(
                                'Faça login como ADMIN (admin@achados.local) para listar os usuários de /api/auth/users.',
                                style: TextStyle(
                                  color: UdescColors.textSecondary,
                                ),
                              ),
                            )
                          else
                            ...widget.controller.usuariosCadastrados.map(
                              (u) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFFE6ECF5),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: u.ativo
                                                ? UdescColors.primaryBlueLight
                                                : UdescColors.redBg,
                                            child: Text(
                                              u.iniciais,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: u.ativo
                                                    ? UdescColors.primaryBlue
                                                    : UdescColors.redText,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  u.nome,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 14.5,
                                                  ),
                                                ),
                                                Text(
                                                  '${u.email} • ${u.role.name}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: UdescColors
                                                        .textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: u.ativo
                                                  ? UdescColors.greenBg
                                                  : UdescColors.redBg,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              u.ativo ? 'ATIVO' : 'INATIVO',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                color: u.ativo
                                                    ? UdescColors.greenText
                                                    : UdescColors.redText,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          TextButton.icon(
                                            onPressed: () => widget.controller
                                                .alternarPapelUsuarioAdmin(
                                              u.id,
                                            ),
                                            icon: const Icon(
                                              Icons.swap_horiz_rounded,
                                              size: 16,
                                            ),
                                            label: Text(
                                              'Papel: ${u.role.name}',
                                              style:
                                                  const TextStyle(fontSize: 12),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          TextButton.icon(
                                            style: TextButton.styleFrom(
                                              foregroundColor: u.ativo
                                                  ? UdescColors.redText
                                                  : UdescColors.greenText,
                                            ),
                                            onPressed: () async {
                                              final msg = await widget
                                                  .controller
                                                  .alternarStatusUsuarioAdmin(
                                                u.id,
                                              );
                                              if (!context.mounted) return;
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(msg),
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                ),
                                              );
                                            },
                                            icon: Icon(
                                              u.ativo
                                                  ? Icons.block_rounded
                                                  : Icons.check_circle_outline,
                                              size: 16,
                                            ),
                                            label: Text(
                                              u.ativo
                                                  ? 'Desativar Conta'
                                                  : 'Reativar',
                                              style:
                                                  const TextStyle(fontSize: 12),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),

                      // ABA 3: API GATEWAY, AMBIENTES RENDER E AUDITORIA
                      ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          const Text(
                            'Configuração de Endpoint (Repositório GitHub)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: UdescColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Selecione um ambiente de deploy do repositório `maddumuller/achados-perdidos` ou informe o IP local:',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: UdescColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...BackendEnvironment.presets.map(
                            (env) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  _urlCtrl.text = env.gatewayBaseUrl;
                                  widget.controller.api.aplicarPreset(env);
                                  widget.controller.alterarAmbienteBackend(
                                    env.gatewayBaseUrl,
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: widget.controller.api.baseUrl ==
                                            env.gatewayBaseUrl
                                        ? UdescColors.primaryBlueLight
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: widget.controller.api.baseUrl ==
                                              env.gatewayBaseUrl
                                          ? UdescColors.primaryBlue
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.cloud_queue_rounded,
                                        color: UdescColors.primaryBlue,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              env.name,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              env.gatewayBaseUrl,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color:
                                                    UdescColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _urlCtrl,
                                  decoration: const InputDecoration(
                                    hintText: 'http://localhost:8080',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () async {
                                  await widget.controller
                                      .alterarAmbienteBackend(_urlCtrl.text);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Endpoint atualizado para ${_urlCtrl.text}',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                                child: const Text('Conectar'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          const Text(
                            'Rotas no API Gateway (/gateway/admin/routes)',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...widget.controller.rotasGateway.map(
                            (r) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE6ECF5),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${r.pathPrefix}/** → ${r.targetUrl}',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            'Auth JWT: ${r.requiresAuth ? "Sim" : "Público"} • Rate Limit: ${r.rateLimitPerMinute}/min',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: UdescColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: Color(0xFF059669),
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          const Text(
                            'Logs de Auditoria (/gateway/admin/logs)',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...widget.controller.logsGateway.take(6).map(
                                (log) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFE6ECF5),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                UdescColors.primaryBlueLight,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            log.method,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: UdescColors.primaryBlue,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            log.path,
                                            style: const TextStyle(
                                              fontFamily: 'monospace',
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          'HTTP ${log.statusCode} (${log.durationMs}ms)',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: UdescColors.greenText,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                        ],
                      ),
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
