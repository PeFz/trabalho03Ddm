import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/udesc_theme.dart';

/// Cabeçalho institucional UDESC com indicador claro do perfil logado
/// (ALUNO: Peracio Zacchi vs ADMIN: Triagem UDESC)
class UdescHeader extends StatelessWidget {
  final String subtitulo;
  final VoidCallback? onProfileTap;
  final bool mostrarVoltar;
  final UserModel? usuarioLogado;

  const UdescHeader({
    super.key,
    required this.subtitulo,
    this.onProfileTap,
    this.mostrarVoltar = false,
    this.usuarioLogado,
  });

  @override
  Widget build(BuildContext context) {
    final isAdmin = usuarioLogado?.isAdmin ?? false;
    final nomeCurto = isAdmin
        ? 'ADMIN • Triagem'
        : 'ALUNO • ${usuarioLogado?.nome.split(' ').first ?? 'Peracio'}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFEEF2F8), width: 1),
        ),
      ),
      child: Row(
        children: [
          if (mostrarVoltar) ...[
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).maybePop(),
              child: const Padding(
                padding: EdgeInsets.all(6.0),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: UdescColors.textPrimary,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                subtitulo,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: UdescColors.textPrimary,
                ),
              ),
            ),
          ] else ...[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: UdescColors.primaryBlue,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: UdescColors.primaryBlue.withValues(alpha: 0.22),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Text(
                'U',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'UDESC',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: UdescColors.primaryBlue,
                    ),
                  ),
                  Text(
                    subtitulo,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: UdescColors.textPrimary,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (usuarioLogado != null) ...[
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onProfileTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isAdmin
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isAdmin
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFF93C5FD),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isAdmin
                          ? Icons.admin_panel_settings_rounded
                          : Icons.school_rounded,
                      size: 15,
                      color: isAdmin
                          ? const Color(0xFFB45309)
                          : UdescColors.primaryBlue,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      nomeCurto,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: isAdmin
                            ? const Color(0xFFB45309)
                            : UdescColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Material(
            color: UdescColors.primaryBlue,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onProfileTap,
              child: const Padding(
                padding: EdgeInsets.all(9.0),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge de status para ItemPertence (Disponível, Reservado, Devolvido)
class StatusItemBadge extends StatelessWidget {
  final StatusItem status;
  final bool compacto;

  const StatusItemBadge({
    super.key,
    required this.status,
    this.compacto = false,
  });

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Color dot;

    switch (status) {
      case StatusItem.DISPONIVEL:
        bg = const Color(0xFFCCFBF1);
        fg = const Color(0xFF047857);
        dot = const Color(0xFF059669);
        break;
      case StatusItem.RESERVADO:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        dot = const Color(0xFFD97706);
        break;
      case StatusItem.DEVOLVIDO:
        bg = const Color(0xFFE2E8F0);
        fg = const Color(0xFF475569);
        dot = const Color(0xFF64748B);
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 9 : 11,
        vertical: compacto ? 3.5 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6.5,
            height: 6.5,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5.5),
          Text(
            status.label,
            style: TextStyle(
              color: fg,
              fontSize: compacto ? 11.5 : 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge de status para Ocorrência (Em Análise, Pronta para Retirada, etc.)
class StatusOcorrenciaBadge extends StatelessWidget {
  final StatusOcorrencia status;

  const StatusOcorrenciaBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Color dot;

    switch (status) {
      case StatusOcorrencia.AGUARDANDO_RESERVA:
      case StatusOcorrencia.EM_ANALISE:
        bg = UdescColors.analysisBg;
        fg = UdescColors.analysisText;
        dot = UdescColors.analysisDot;
        break;
      case StatusOcorrencia.APROVADA:
        bg = const Color(0xFFA7F3D0);
        fg = const Color(0xFF065F46);
        dot = const Color(0xFF059669);
        break;
      case StatusOcorrencia.DEVOLVIDA:
        bg = UdescColors.slateBg;
        fg = UdescColors.slateText;
        dot = UdescColors.slateDot;
        break;
      case StatusOcorrencia.REJEITADA:
      case StatusOcorrencia.CANCELADA:
        bg = UdescColors.redBg;
        fg = UdescColors.redText;
        dot = UdescColors.redDot;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6.5,
            height: 6.5,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5.5),
          Text(
            status.badgeLabel,
            style: TextStyle(
              color: fg,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
