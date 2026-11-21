import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme/udesc_theme.dart';
import '../widgets/item_image_widget.dart';
import '../widgets/udesc_header.dart';
import 'auth_admin_screen.dart';

class DetalhesItemScreen extends StatefulWidget {
  final AppController controller;
  final int itemId;

  const DetalhesItemScreen({
    super.key,
    required this.controller,
    required this.itemId,
  });

  @override
  State<DetalhesItemScreen> createState() => _DetalhesItemScreenState();
}

class _DetalhesItemScreenState extends State<DetalhesItemScreen> {
  final _justificativaCtrl = TextEditingController();
  String? _anexoSelecionado;
  bool _enviando = false;

  static const Map<int, String> _mesesExtenso = {
    1: 'Janeiro',
    2: 'Fevereiro',
    3: 'Março',
    4: 'Abril',
    5: 'Maio',
    6: 'Junho',
    7: 'Julho',
    8: 'Agosto',
    9: 'Setembro',
    10: 'Outubro',
    11: 'Novembro',
    12: 'Dezembro',
  };

  @override
  void dispose() {
    _justificativaCtrl.dispose();
    super.dispose();
  }

  String _formatarDataExtenso(String iso) {
    final parts = iso.split('-');
    if (parts.length == 3) {
      final ano = parts[0];
      final mes = int.tryParse(parts[1]) ?? 11;
      final dia = parts[2];
      return '$dia de ${_mesesExtenso[mes] ?? 'Novembro'} de $ano';
    }
    return iso;
  }

  void _selecionarAnexoComprovante() {
    final opcoes = [
      'Nota_Fiscal_Compra_Casio.pdf',
      'Foto_Antiga_Caderno_Lab03.jpg',
      'Comprovante_Matricula_UDESC_2026.pdf',
      'Foto_Adesivo_Identificacao.png',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Anexar Comprovante ou Foto Antiga',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: UdescColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Selecione um arquivo do dispositivo para anexar à reivindicação:',
                style: TextStyle(
                  fontSize: 13,
                  color: UdescColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              ...opcoes.map(
                (arq) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: UdescColors.primaryBlueLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.attach_file_rounded,
                      color: UdescColors.primaryBlue,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    arq,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: const Icon(Icons.add_circle_outline_rounded),
                  onTap: () {
                    setState(() => _anexoSelecionado = arq);
                    Navigator.of(ctx).pop();
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _enviarReivindicacao(ItemPertence item) async {
    final texto = _justificativaCtrl.text.trim();
    if (texto.length < 20) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Descreva com pelo menos 20 caracteres as características que comprovam sua posse (RN-O1).',
          ),
          backgroundColor: UdescColors.redDot,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _enviando = true);
    try {
      final criada = await widget.controller.reivindicarItem(
        item: item,
        justificativa: texto,
        comprovanteAnexo: _anexoSelecionado,
      );

      if (!mounted) return;
      setState(() => _enviando = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Solicitação ${criada.codigoCurto} aberta! Item reservado para validação.',
          ),
          backgroundColor: UdescColors.greenText,
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Navega para a aba Minhas Ocorrências (índice 2) e fecha detalhes
      widget.controller.selecionarAba(2);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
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
        final item = widget.controller.todosItens.firstWhere(
          (i) => i.id == widget.itemId,
          orElse: () => widget.controller.todosItens.first,
        );
        final disponivel = item.status == StatusItem.DISPONIVEL;

        return Scaffold(
          backgroundColor: UdescColors.scaffoldBg,
          body: SafeArea(
            child: Column(
              children: [
                UdescHeader(
                  subtitulo: 'Detalhes Do Item',
                  mostrarVoltar: true,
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
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                    children: [
                      // Hero Image com Badges sobrepostos (Protótipo 3)
                      Stack(
                        children: [
                          ItemImageWidget(
                            imageKey: item.imageKey,
                            width: double.infinity,
                            height: 215,
                            borderRadius: 22,
                          ),
                          Positioned(
                            top: 14,
                            right: 14,
                            child: StatusItemBadge(status: item.status),
                          ),
                          Positioned(
                            bottom: 14,
                            left: 14,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.photo_camera_outlined,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Foto original do item',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Card Principal de Informações do Item (Protótipo 3)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE6ECF5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.nome,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: UdescColors.textPrimary,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 17,
                                  color: UdescColors.primaryBlue,
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    'Encontrada em ${item.localizacao}',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: UdescColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 16,
                                  color: UdescColors.textMuted,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Registrada em ${_formatarDataExtenso(item.dataRegistro)}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: UdescColors.textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              item.descricao,
                              style: const TextStyle(
                                fontSize: 14,
                                color: UdescColors.textSecondary,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Card LOCAL DE CUSTÓDIA (Protótipo 3)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF3FA),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFDCE6F5)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFD8E5FA),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Icon(
                                Icons.apartment_rounded,
                                color: UdescColors.primaryBlue,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'LOCAL DE CUSTÓDIA',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: UdescColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.localCustodia,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: UdescColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.horarioRetirada,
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
                      ),
                      const SizedBox(height: 14),

                      // Card de Reivindicação: "Este item pertence a você?" (Protótipo 3)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE6ECF5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.verified_user_rounded,
                                  color: UdescColors.primaryBlue,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Este item pertence a você?',
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: UdescColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Para segurança do processo acadêmico, compartilhe detalhes específicos que garantam sua posse.',
                              style: TextStyle(
                                fontSize: 13,
                                color: UdescColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (!disponivel)
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: item.status == StatusItem.RESERVADO
                                      ? UdescColors.amberBg
                                      : UdescColors.slateBg,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.status == StatusItem.RESERVADO
                                          ? 'Este pertence já está RESERVADO em uma ocorrência ativa.'
                                          : 'Este pertence já foi DEVOLVIDO ao seu proprietário.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            item.status == StatusItem.RESERVADO
                                                ? UdescColors.amberText
                                                : UdescColors.slateText,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        widget.controller.selecionarAba(2);
                                        Navigator.of(context).pop();
                                      },
                                      icon: const Icon(
                                        Icons.assignment_outlined,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Acompanhar em Minhas Ocorrências',
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else ...[
                              const Text(
                                'Descreva características que comprovem sua posse',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: UdescColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _justificativaCtrl,
                                maxLines: 3,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  hintText:
                                      'Ex: cor do estojo, marcações internas, número de série ou conteúdo do adesivo...',
                                ),
                              ),
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  '${_justificativaCtrl.text.trim().length}/20 caracteres mínimos (RN-O1)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: _justificativaCtrl.text
                                                .trim()
                                                .length >=
                                            20
                                        ? UdescColors.greenText
                                        : UdescColors.textMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Botão: Anexar comprovante ou foto antiga (opcional)
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: _selecionarAnexoComprovante,
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0F4FA),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFFDCE6F5),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.attach_file_rounded,
                                        size: 18,
                                        color: UdescColors.primaryBlue,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _anexoSelecionado != null
                                              ? 'Anexo: $_anexoSelecionado'
                                              : 'Anexar comprovante ou foto antiga (opcional)',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: UdescColors.primaryBlue,
                                          ),
                                        ),
                                      ),
                                      if (_anexoSelecionado != null)
                                        GestureDetector(
                                          onTap: () => setState(
                                            () => _anexoSelecionado = null,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                            color: UdescColors.textMuted,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Observação de retirada presencial (Protótipo 3)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 17,
                              color: UdescColors.textMuted,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Apresente sua carteira estudantil ou documento institucional ao retirar o pertence na chefia.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: UdescColors.textMuted,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Botão Primário: Enviar Solicitação de Retirada (Protótipo 3)
                      if (disponivel)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _enviando
                                ? null
                                : () => _enviarReivindicacao(item),
                            icon: _enviando
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 18),
                            label: const Text('Enviar Solicitação de Retirada'),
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
