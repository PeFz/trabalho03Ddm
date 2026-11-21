import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme/udesc_theme.dart';
import '../widgets/udesc_header.dart';
import 'auth_admin_screen.dart';

class AjustesScreen extends StatelessWidget {
  final AppController controller;

  const AjustesScreen({super.key, required this.controller});

  Future<void> _recusarSolicitacaoDialog(
    BuildContext context,
    OcorrenciaModel oc,
  ) async {
    final motivoCtrl = TextEditingController(
      text: 'Descrição insuficiente para comprovar titularidade do item.',
    );

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Recusar Solicitação de Retirada',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informe o motivo da recusa (mínimo 5 caracteres conforme regra RN-O4 do ocorrencia-service):',
              style: TextStyle(
                fontSize: 13,
                color: UdescColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: motivoCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Motivo da rejeição...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: UdescColors.redDot,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Recusar e Liberar Item'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      try {
        await controller.rejeitarOcorrenciaAdmin(
          oc.id,
          motivo: motivoCtrl.text,
        );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Solicitação ${oc.codigoCurto} recusada. Status do item restaurado para DISPONIVEL na API!',
            ),
            backgroundColor: UdescColors.redText,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: UdescColors.redDot,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final user = controller.usuarioAtual;
        final isAdmin = user.isAdmin;
        final pendentes = controller.ocorrenciasPendentesTriagem;

        return Column(
          children: [
            UdescHeader(
              subtitulo: 'Perfil & Triagem',
              usuarioLogado: user,
              onProfileTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AuthAdminScreen(controller: controller),
                  ),
                );
              },
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
                children: [
                  // ===========================================================
                  // CABEÇALHO DO PERFIL LOGADO (ALUNO PERACIO ZACCHI vs ADMIN)
                  // ===========================================================
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isAdmin
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFFBFDBFE),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: isAdmin
                                        ? const Color(0xFFFEF3C7)
                                        : const Color(0xFFDBEAFE),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    user.iniciais,
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      color: isAdmin
                                          ? const Color(0xFFB45309)
                                          : UdescColors.primaryBlue,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 2,
                                  bottom: 2,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF059669),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isAdmin
                                          ? const Color(0xFFFEF3C7)
                                          : const Color(0xFFDBEAFE),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      isAdmin
                                          ? 'PERFIL ADMINISTRADOR (ADMIN)'
                                          : 'PERFIL ALUNO (USER)',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                        color: isAdmin
                                            ? const Color(0xFFB45309)
                                            : UdescColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    user.nome,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: UdescColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Matrícula: ${user.matricula} • ${user.vinculo}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: UdescColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    user.email,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: UdescColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Divider(height: 1),
                        const SizedBox(height: 12),

                        // Botões claros para Alternar entre Aluno (Peracio Zacchi) e Admin ou Sair
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isAdmin
                                      ? UdescColors.primaryBlue
                                      : const Color(0xFF0F172A),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 11,
                                    horizontal: 12,
                                  ),
                                ),
                                onPressed: controller.sincronizando
                                    ? null
                                    : () async {
                                        try {
                                          final msg = await controller
                                              .alternarPerfilAlunoAdmin();
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(msg),
                                              backgroundColor:
                                                  UdescColors.greenText,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        } catch (e) {
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                e.toString().replaceFirst(
                                                      'Exception: ',
                                                      '',
                                                    ),
                                              ),
                                              backgroundColor:
                                                  UdescColors.redDot,
                                            ),
                                          );
                                        }
                                      },
                                icon: Icon(
                                  isAdmin
                                      ? Icons.school_rounded
                                      : Icons.admin_panel_settings_rounded,
                                  size: 17,
                                ),
                                label: Text(
                                  isAdmin
                                      ? 'Mudar p/ Aluno (Peracio Zacchi)'
                                      : 'Mudar p/ Admin (Triagem)',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: UdescColors.redText,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                  horizontal: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: controller.realizarLogout,
                              icon: const Icon(Icons.logout_rounded, size: 17),
                              label: const Text(
                                'Sair',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 3 Cards de Resumo em Tempo Real da API
                  Row(
                    children: [
                      Expanded(
                        child: _StatCounterCard(
                          numero: '${controller.totalCadastradosCount}',
                          label: 'Cadastrados',
                          corNumero: UdescColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCounterCard(
                          numero: '${controller.totalEmAnaliseCount}',
                          label: 'Em Análise',
                          corNumero: const Color(0xFFB45309),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCounterCard(
                          numero: '${controller.totalDevolucoesCount}',
                          label: 'Devoluções',
                          corNumero: const Color(0xFF059669),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // ===========================================================
                  // SEÇÃO: INTEGRAÇÃO ONLINE COM OS MICROSSERVIÇOS (API)
                  // ===========================================================
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Conexão com Backend & API',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: UdescColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: controller.erroApi == null
                              ? const Color(0xFFD1FAE5)
                              : UdescColors.redBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6.5,
                              height: 6.5,
                              decoration: BoxDecoration(
                                color: controller.erroApi == null
                                    ? const Color(0xFF059669)
                                    : UdescColors.redDot,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              controller.erroApi == null
                                  ? '100% Online'
                                  : 'Verificar API',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: controller.erroApi == null
                                    ? const Color(0xFF047857)
                                    : UdescColors.redText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE6ECF5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEBF2FC),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.cloud_done_outlined,
                                color: UdescColors.primaryBlue,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Gateway / API: ${controller.api.baseUrl}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: UdescColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    controller.statusConexaoTexto,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: UdescColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(0xFFDCE8FC),
                              foregroundColor: UdescColors.primaryBlue,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: controller.sincronizando
                                ? null
                                : () async {
                                    final ok = await controller
                                        .sincronizarComBackend();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          ok
                                              ? 'Dados atualizados diretamente dos microsserviços!'
                                              : 'Não foi possível conectar em ${controller.api.baseUrl}',
                                        ),
                                        backgroundColor: ok
                                            ? UdescColors.greenText
                                            : UdescColors.redDot,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                            icon: controller.sincronizando
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.sync_rounded, size: 19),
                            label: const Text(
                              'Recarregar Dados do Backend Agora',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // ===========================================================
                  // SEÇÃO: APROVAÇÕES PENDENTES (TRIAGEM ADMINISTRATIVA)
                  // ===========================================================
                  Row(
                    children: [
                      const Flexible(
                        child: Text(
                          'Aprovações Pendentes',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: UdescColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${pendentes.length}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: UdescColors.redText,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isAdmin ? 'Modo Admin Ativo' : 'Exige Perfil Admin',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isAdmin
                              ? UdescColors.greenText
                              : UdescColors.amberText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (!isAdmin)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_person_outlined,
                            color: Color(0xFFB45309),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Você está logado como Aluno (Peracio Zacchi). Para aprovar ou recusar solicitações na triagem, mude para o perfil Administrador.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF92400E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                controller.alternarPerfilAlunoAdmin(),
                            child: const Text(
                              'Virar Admin',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (pendentes.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE6ECF5)),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            color: Color(0xFF059669),
                            size: 24,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Todas as solicitações de retirada foram avaliadas pela triagem!',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: UdescColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...pendentes.map(
                      (oc) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE6ECF5)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEBF2FC),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.inventory_2_outlined,
                                      color: UdescColors.primaryBlue,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                oc.itemTitulo,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w800,
                                                  color:
                                                      UdescColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE8EEF8),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                oc.localizacao
                                                    .split('•')
                                                    .last
                                                    .trim(),
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: UdescColors
                                                      .textSecondary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Solicitante: ${oc.solicitanteNome} (${oc.solicitanteCurso})',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: UdescColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F6FB),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'JUSTIFICATIVA DA RETIRADA',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.7,
                                        color: UdescColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '"${oc.justificativa}"',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontStyle: FontStyle.italic,
                                        color: UdescColors.textPrimary,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextButton.icon(
                                      style: TextButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFFEEF2F8),
                                        foregroundColor:
                                            UdescColors.textPrimary,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      onPressed: isAdmin
                                          ? () => _recusarSolicitacaoDialog(
                                                context,
                                                oc,
                                              )
                                          : null,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                      label: const Text(
                                        'Recusar',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextButton.icon(
                                      style: TextButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF6EE7B7),
                                        foregroundColor:
                                            const Color(0xFF064E3B),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      onPressed: isAdmin
                                          ? () async {
                                              await controller
                                                  .aprovarOcorrenciaAdmin(
                                                oc.id,
                                              );
                                              if (!context.mounted) return;
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Retirada ${oc.codigoCurto} aprovada! Voucher liberado para ${oc.solicitanteNome}.',
                                                  ),
                                                  backgroundColor:
                                                      UdescColors.greenText,
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                ),
                                              );
                                            }
                                          : null,
                                      icon: const Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                      ),
                                      label: const Text(
                                        'Aprovar Retirada',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 18),

                  // Seção: Preferências e Administração de Endpoints
                  const Text(
                    'Preferências & Administração da API',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: UdescColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE6ECF5)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Notificações de novos achados',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: UdescColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Alertas no campus Ibirama CEAVI',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: UdescColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: controller.notificacoesAtivas,
                              activeThumbColor: Colors.white,
                              activeTrackColor: UdescColors.primaryBlue,
                              onChanged: controller.alternarNotificacoes,
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(height: 1),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: UdescColors.primaryBlueLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.hub_outlined,
                                color: UdescColors.primaryBlue,
                                size: 20,
                              ),
                            ),
                            title: const Text(
                              'Endpoints, Usuários JWT & API Gateway',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: UdescColors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              'Endpoint ativo: ${controller.api.baseUrl}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: UdescColors.textMuted,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      AuthAdminScreen(controller: controller),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  const Center(
                    child: Column(
                      children: [
                        Text(
                          'Sistema Integrado de Achados e Perdidos • UDESC CEAVI',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: UdescColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Integração REST 100% Online • Microsserviços UDESC',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: UdescColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatCounterCard extends StatelessWidget {
  final String numero;
  final String label;
  final Color corNumero;

  const _StatCounterCard({
    required this.numero,
    required this.label,
    required this.corNumero,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6ECF5)),
      ),
      child: Column(
        children: [
          Text(
            numero,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: corNumero,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: UdescColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
