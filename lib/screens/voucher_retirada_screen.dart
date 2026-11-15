import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme/udesc_theme.dart';
import '../widgets/item_image_widget.dart';
import '../widgets/udesc_header.dart';

class VoucherRetiradaScreen extends StatelessWidget {
  final AppController controller;
  final String ocorrenciaId;

  const VoucherRetiradaScreen({
    super.key,
    required this.controller,
    required this.ocorrenciaId,
  });

  String _formatarHora(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m às $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final oc = controller.todasOcorrencias.firstWhere(
          (o) => o.id == ocorrenciaId,
          orElse: () => controller.todasOcorrencias.first,
        );

        return Scaffold(
          backgroundColor: UdescColors.scaffoldBg,
          body: SafeArea(
            child: Column(
              children: [
                const UdescHeader(
                  subtitulo: 'Voucher & Histórico da Saga',
                  mostrarVoltar: true,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                    children: [
                      // Card do Voucher Digital com QR Code
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: UdescColors.primaryBlue
                                  .withValues(alpha: 0.06),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                ItemImageWidget(
                                  imageKey: oc.imageKey,
                                  width: 60,
                                  height: 60,
                                  borderRadius: 14,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            oc.codigoCurto,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: UdescColors.textMuted,
                                            ),
                                          ),
                                          StatusOcorrenciaBadge(
                                            status: oc.status,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        oc.itemTitulo,
                                        style: const TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          color: UdescColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        oc.localizacao,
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
                            const SizedBox(height: 20),
                            const Divider(height: 1),
                            const SizedBox(height: 20),

                            // QR Code Digital CustomPaint
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFDBEAFE),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                children: [
                                  CustomPaint(
                                    size: const Size(156, 156),
                                    painter: _QrCodeVoucherPainter(
                                      seed: oc.codigoVoucher.hashCode,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: UdescColors.primaryBlueLight,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      oc.codigoVoucher,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.2,
                                        color: UdescColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Dados do titular e instrução
                            _VoucherInfoRow(
                              label: 'Solicitante',
                              value:
                                  '${oc.solicitanteNome} (${oc.solicitanteCurso})',
                            ),
                            const SizedBox(height: 8),
                            _VoucherInfoRow(
                              label: 'Instrução de Coleta',
                              value: oc.instrucaoColeta ??
                                  'Comparecer à Portaria / Chefia do Bloco com documento oficial com foto.',
                            ),
                            if (oc.status == StatusOcorrencia.APROVADA) ...[
                              const SizedBox(height: 18),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF059669),
                                  ),
                                  onPressed: () async {
                                    await controller
                                        .confirmarDevolucaoAdmin(oc.id);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Entrega física confirmada! Evento `ocorrencia.devolucao-confirmada` publicado.',
                                        ),
                                        backgroundColor: UdescColors.greenText,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.verified_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Confirmar Entrega Física na Portaria',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Seção: Histórico de Transições da Saga (GET /api/ocorrencias/{id}/historico)
                      const Row(
                        children: [
                          Icon(
                            Icons.timeline_rounded,
                            color: UdescColors.primaryBlue,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Histórico da Saga (ocorrencia-service)',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: UdescColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Rastreabilidade de estados e eventos RabbitMQ (achados.events)',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: UdescColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),

                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE6ECF5)),
                        ),
                        child: oc.historico.isEmpty
                            ? const Text(
                                'Transição inicial registrada no banco H2.',
                                style: TextStyle(
                                  color: UdescColors.textSecondary,
                                ),
                              )
                            : Column(
                                children: List.generate(
                                  oc.historico.length,
                                  (index) {
                                    final h = oc.historico[index];
                                    final isLast =
                                        index == oc.historico.length - 1;
                                    return IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Column(
                                            children: [
                                              Container(
                                                width: 14,
                                                height: 14,
                                                decoration: BoxDecoration(
                                                  color: isLast
                                                      ? UdescColors.primaryBlue
                                                      : const Color(0xFF93C5FD),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              if (!isLast)
                                                Expanded(
                                                  child: Container(
                                                    width: 2,
                                                    color:
                                                        const Color(0xFFDBEAFE),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Padding(
                                              padding: EdgeInsets.only(
                                                bottom: isLast ? 0 : 16,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Text(
                                                        h.de != null
                                                            ? '${h.de!.name} → ${h.para.name}'
                                                            : h.para.name,
                                                        style: const TextStyle(
                                                          fontSize: 12.5,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: UdescColors
                                                              .primaryBlue,
                                                        ),
                                                      ),
                                                      Text(
                                                        _formatarHora(
                                                          h.criadoEm,
                                                        ),
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          color: UdescColors
                                                              .textMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    h.motivo,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color: UdescColors
                                                          .textPrimary,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'Autor: ${h.autor}',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color: UdescColors
                                                          .textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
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

class _VoucherInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _VoucherInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: UdescColors.textMuted,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: UdescColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _QrCodeVoucherPainter extends CustomPainter {
  final int seed;

  const _QrCodeVoucherPainter({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 15;
    final cell = size.width / grid;
    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.fill;

    bool isFinderPattern(int r, int c) {
      final topLeft = r < 4 && c < 4;
      final topRight = r < 4 && c >= grid - 4;
      final bottomLeft = r >= grid - 4 && c < 4;
      return topLeft || topRight || bottomLeft;
    }

    for (int r = 0; r < grid; r++) {
      for (int c = 0; c < grid; c++) {
        if (isFinderPattern(r, c)) {
          final localR = r >= grid - 4 ? r - (grid - 4) : r;
          final localC = c >= grid - 4 ? c - (grid - 4) : c;
          final border =
              localR == 0 || localR == 3 || localC == 0 || localC == 3;
          final center = (localR == 1 || localR == 2) &&
              (localC == 1 || localC == 2);
          if (border || center) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(c * cell, r * cell, cell - 1, cell - 1),
                const Radius.circular(2),
              ),
              paint,
            );
          }
        } else {
          final hash = ((r * 31 + c * 17 + seed) & 0xFF);
          if (hash % 2 == 0) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(c * cell, r * cell, cell - 1.2, cell - 1.2),
                const Radius.circular(2),
              ),
              paint,
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrCodeVoucherPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
