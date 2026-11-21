import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme/udesc_theme.dart';
import '../widgets/item_image_widget.dart';
import '../widgets/udesc_header.dart';
import 'auth_admin_screen.dart';
import 'voucher_retirada_screen.dart';

class OcorrenciasScreen extends StatefulWidget {
  final AppController controller;

  const OcorrenciasScreen({super.key, required this.controller});

  @override
  State<OcorrenciasScreen> createState() => _OcorrenciasScreenState();
}

class _OcorrenciasScreenState extends State<OcorrenciasScreen> {
  bool _exibirConcluidas = false;

  Future<void> _confirmarCancelamento(OcorrenciaModel oc) async {
    final motivoCtrl = TextEditingController();
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Cancelar Solicitação?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ao cancelar ${oc.codigoCurto} (${oc.itemTitulo}), o evento de compensação `ocorrencia.cancelada` liberará o item de volta ao catálogo.',
              style: const TextStyle(
                fontSize: 13.5,
                color: UdescColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: motivoCtrl,
              decoration: const InputDecoration(
                hintText: 'Motivo do cancelamento (opcional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Voltar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: UdescColors.redDot,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirmar Cancelamento'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      await widget.controller.cancelarOcorrencia(
        oc.id,
        motivo: motivoCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ocorrência ${oc.codigoCurto} cancelada. Pertence liberado no catálogo!',
          ),
          backgroundColor: UdescColors.slateText,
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
        final emAndamento = widget.controller.ocorrenciasEmAndamento;
        final concluidas = widget.controller.ocorrenciasConcluidas;
        final listaVisivel = _exibirConcluidas ? concluidas : emAndamento;

        return Column(
          children: [
            UdescHeader(
              subtitulo: 'Ocorrências',
              usuarioLogado: widget.controller.usuarioAtual,
              onProfileTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        AuthAdminScreen(controller: widget.controller),
                  ),
                );
              },
            ),
            Expanded(
              child: RefreshIndicator(
                color: UdescColors.primaryBlue,
                onRefresh: () => widget.controller.sincronizarComBackend(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                  children: [
                    // Linha de Título + Badge "N ativas" + Botão de Histórico (Protótipo 4)
                    Row(
                      children: [
                        const Flexible(
                          child: Text(
                            'Minhas Ocorrências',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: UdescColors.textPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${emAndamento.length} ativas',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: UdescColors.primaryBlue,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Alternar histórico de concluídas',
                          onPressed: () {
                            setState(
                              () => _exibirConcluidas = !_exibirConcluidas,
                            );
                          },
                          icon: const Icon(
                            Icons.history_rounded,
                            color: UdescColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Acompanhe em tempo real as etapas de validação e resgate dos seus pertences perdidos no campus.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: UdescColors.textSecondary,
                        height: 1.38,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Abas Segmentadas: "Em Andamento (2)" | "Concluídas (4)" (Protótipo 4)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF0FA),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _TabCounterButton(
                              label: 'Em Andamento',
                              count: emAndamento.length,
                              selected: !_exibirConcluidas,
                              onTap: () =>
                                  setState(() => _exibirConcluidas = false),
                            ),
                          ),
                          Expanded(
                            child: _TabCounterButton(
                              label: 'Concluídas',
                              count: concluidas.length,
                              selected: _exibirConcluidas,
                              onTap: () =>
                                  setState(() => _exibirConcluidas = true),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Lista de Cards de Ocorrências
                    if (listaVisivel.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE6ECF5)),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.assignment_turned_in_outlined,
                              size: 46,
                              color: Colors.blueGrey.shade300,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _exibirConcluidas
                                  ? 'Nenhuma ocorrência concluída ainda'
                                  : 'Nenhuma ocorrência em andamento',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: UdescColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Você pode abrir uma solicitação de retirada a partir dos detalhes de qualquer item disponível no Catálogo.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: UdescColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: listaVisivel.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final oc = listaVisivel[index];
                          return _OcorrenciaCard(
                            ocorrencia: oc,
                            onCancelar: () => _confirmarCancelamento(oc),
                            onAbrirVoucher: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => VoucherRetiradaScreen(
                                    controller: widget.controller,
                                    ocorrenciaId: oc.id,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),

                    const SizedBox(height: 18),

                    // Caixa Informativa Inferior (Protótipo 4)
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDF3FC),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: UdescColors.textSecondary,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Dúvidas sobre o fluxo? Os pontos de atendimento UDESC funcionam de segunda a sexta, das 07h30 às 21h30.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: UdescColors.textSecondary,
                                height: 1.38,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TabCounterButton extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _TabCounterButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(26),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? UdescColors.primaryBlue
                      : UdescColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFDBEAFE)
                    : const Color(0xFFDDE5F2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? UdescColors.primaryBlue
                      : UdescColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OcorrenciaCard extends StatelessWidget {
  final OcorrenciaModel ocorrencia;
  final VoidCallback onCancelar;
  final VoidCallback onAbrirVoucher;

  const _OcorrenciaCard({
    required this.ocorrencia,
    required this.onCancelar,
    required this.onAbrirVoucher,
  });

  @override
  Widget build(BuildContext context) {
    final isEmAnalise = ocorrencia.status == StatusOcorrencia.EM_ANALISE ||
        ocorrencia.status == StatusOcorrencia.AGUARDANDO_RESERVA;
    final isAprovada = ocorrencia.status == StatusOcorrencia.APROVADA;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE6ECF5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabeçalho do Card (Foto + Código #OC + Badge + Título + Local/Data)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onAbrirVoucher,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ItemImageWidget(
                  imageKey: ocorrencia.imageKey,
                  width: 62,
                  height: 62,
                  borderRadius: 14,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              ocorrencia.codigoCurto,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: UdescColors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusOcorrenciaBadge(status: ocorrencia.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ocorrencia.itemTitulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: UdescColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            isAprovada
                                ? Icons.calendar_today_outlined
                                : Icons.location_on_outlined,
                            size: 14,
                            color: UdescColors.textMuted,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              isAprovada
                                  ? (ocorrencia.dataAprovacaoTexto ??
                                      'Aprovada hoje às 09:15')
                                  : ocorrencia.localizacao,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: UdescColors.textSecondary,
                                fontWeight: FontWeight.w500,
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

          // Se estiver EM_ANALISE: Stepper de 3 etapas + Aguardando validação + Cancelar solicitação (Protótipo 4)
          if (isEmAnalise) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9FD),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  // Passo 1: Solicitado (concluído)
                  const _StepNode(
                    label: 'Solicitado',
                    completed: true,
                    active: false,
                  ),
                  Expanded(
                    child: Container(
                      height: 2.5,
                      margin: const EdgeInsets.only(bottom: 18),
                      color: UdescColors.primaryBlue,
                    ),
                  ),
                  // Passo 2: Em Análise (ativo)
                  const _StepNode(
                    label: 'Em Análise',
                    completed: false,
                    active: true,
                  ),
                  Expanded(
                    child: Container(
                      height: 2,
                      margin: const EdgeInsets.only(bottom: 18),
                      color: const Color(0xFFDBE2EE),
                    ),
                  ),
                  // Passo 3: Pronto (pendente)
                  const _StepNode(
                    label: 'Pronto',
                    completed: false,
                    active: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.hourglass_top_rounded,
                        size: 16,
                        color: UdescColors.primaryBlue,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Aguardando validação...',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: UdescColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onCancelar,
                  style: TextButton.styleFrom(
                    foregroundColor: UdescColors.redText,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                  ),
                  child: const Text(
                    'Cancelar solicitação',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Se estiver APROVADA: Caixa Verde "Instrução de Coleta" + Botão "Ver Código de Retirada (Voucher)" (Protótipo 4)
          if (isAprovada) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFD1FAE5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    color: Color(0xFF047857),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Instrução de Coleta',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF065F46),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          ocorrencia.instrucaoColeta ??
                              'Comparecer à Portaria do Bloco B com documento com foto até 18/11 às 18h.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF065F46),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onAbrirVoucher,
                icon: const Icon(Icons.qr_code_2_rounded, size: 20),
                label: const Text('Ver Código de Retirada (Voucher)'),
              ),
            ),
          ],

          // Se estiver CONCLUÍDA (Devolvida, Cancelada ou Recusada)
          if (!isEmAnalise && !isAprovada) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      ocorrencia.observacaoAdmin ??
                          ocorrencia.motivoFinal ??
                          'Processo finalizado.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: UdescColors.textSecondary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onAbrirVoucher,
                    icon: const Icon(Icons.timeline_rounded, size: 16),
                    label: const Text(
                      'Ver Histórico',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  final String label;
  final bool completed;
  final bool active;

  const _StepNode({
    required this.label,
    required this.completed,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (completed)
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: UdescColors.primaryBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 16,
            ),
          )
        else if (active)
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: const Color(0xFFDBEAFE),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFBFDBFE),
                width: 4,
              ),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                color: UdescColors.primaryBlue,
                shape: BoxShape.circle,
              ),
            ),
          )
        else
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Color(0xFFE2E8F0),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: Color(0xFF94A3B8),
                shape: BoxShape.circle,
              ),
            ),
          ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight:
                (completed || active) ? FontWeight.w800 : FontWeight.w600,
            color: active
                ? UdescColors.primaryBlue
                : (completed
                    ? UdescColors.textPrimary
                    : UdescColors.textMuted),
          ),
        ),
      ],
    );
  }
}
