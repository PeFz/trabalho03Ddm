import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme/udesc_theme.dart';
import '../widgets/item_image_widget.dart';
import '../widgets/udesc_header.dart';
import 'auth_admin_screen.dart';

class CadastrarItemScreen extends StatefulWidget {
  final AppController controller;
  final VoidCallback? onPublicadoSucesso;

  const CadastrarItemScreen({
    super.key,
    required this.controller,
    this.onPublicadoSucesso,
  });

  @override
  State<CadastrarItemScreen> createState() => _CadastrarItemScreenState();
}

class _CadastrarItemScreenState extends State<CadastrarItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeCtrl = TextEditingController();
  final _localCtrl = TextEditingController();
  final _descricaoCtrl = TextEditingController();

  TipoRegistroItem _tipoSelecionado = TipoRegistroItem.ENCONTREI;
  String? _categoriaSelecionada;
  DateTime _dataSelecionada = DateTime(2026, 11, 15);
  String _imageKeySelecionada = 'mochila';
  bool _fotoEscolhidaManualmente = false;
  bool _enviando = false;

  static const List<String> _categoriasAcademicas = [
    'Eletrônicos & Calculadoras',
    'Vestuário & Mochilas',
    'Garrafas & Utensílios',
    'Chaves & Acessórios',
    'Material Acadêmico / Livros',
    'Documentos & Carteirinhas',
  ];

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _localCtrl.dispose();
    _descricaoCtrl.dispose();
    super.dispose();
  }

  String _formatarDataBr(DateTime d) {
    final dia = d.day.toString().padLeft(2, '0');
    final mes = d.month.toString().padLeft(2, '0');
    return '$dia/$mes/${d.year}';
  }

  String _formatarDataIso(DateTime d) {
    final dia = d.day.toString().padLeft(2, '0');
    final mes = d.month.toString().padLeft(2, '0');
    return '${d.year}-$mes-$dia';
  }

  Future<void> _selecionarData() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _dataSelecionada,
      firstDate: DateTime(2024),
      lastDate: DateTime(2028),
    );
    if (escolhida != null) {
      setState(() => _dataSelecionada = escolhida);
    }
  }

  void _abrirSeletorDeFoto() {
    final urlCtrl = TextEditingController(
      text: _imageKeySelecionada.startsWith('http') ? _imageKeySelecionada : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Selecionar ou Fotografar Objeto',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: UdescColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Escolha um modelo visual nítido ou informe a URL de uma foto:',
                style: TextStyle(
                  fontSize: 13,
                  color: UdescColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ItemImageWidget.galeriaOpcoes.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final op = ItemImageWidget.galeriaOpcoes[index];
                    final sel = _imageKeySelecionada == op.key;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        setState(() {
                          _imageKeySelecionada = op.key;
                          _fotoEscolhidaManualmente = true;
                        });
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        width: 96,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: sel
                              ? UdescColors.primaryBlueLight
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: sel
                                ? UdescColors.primaryBlue
                                : const Color(0xFFE2E8F0),
                            width: sel ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ItemImageWidget(
                              imageKey: op.key,
                              width: 54,
                              height: 54,
                              borderRadius: 10,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              op.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight:
                                    sel ? FontWeight.w800 : FontWeight.w600,
                                color: sel
                                    ? UdescColors.primaryBlue
                                    : UdescColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: urlCtrl,
                decoration: InputDecoration(
                  hintText: 'Ou cole uma URL de imagem (https://...)',
                  prefixIcon: const Icon(Icons.link_rounded, size: 20),
                  suffixIcon: TextButton(
                    onPressed: () {
                      if (urlCtrl.text.trim().isNotEmpty) {
                        setState(() {
                          _imageKeySelecionada = urlCtrl.text.trim();
                          _fotoEscolhidaManualmente = true;
                        });
                        Navigator.of(ctx).pop();
                      }
                    },
                    child: const Text('Usar URL'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submeterFormulario() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoriaSelecionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione uma categoria acadêmica para o item.'),
          backgroundColor: UdescColors.redDot,
        ),
      );
      return;
    }

    setState(() => _enviando = true);

    final imgKey = _fotoEscolhidaManualmente
        ? _imageKeySelecionada
        : ItemPertence.inferImageKey(_nomeCtrl.text, _categoriaSelecionada!);

    try {
      final resultado = await widget.controller.cadastrarNovoPertence(
        nome: _nomeCtrl.text,
        categoria: _categoriaSelecionada!,
        localizacao: _localCtrl.text,
        dataRegistro: _formatarDataIso(_dataSelecionada),
        descricao: _descricaoCtrl.text,
        tipoRegistro: _tipoSelecionado,
        imageKey: imgKey,
      );

      if (!mounted) return;
      setState(() => _enviando = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resultado.mensagem),
          backgroundColor: UdescColors.greenText,
          behavior: SnackBarBehavior.floating,
        ),
      );

      _nomeCtrl.clear();
      _localCtrl.clear();
      _descricaoCtrl.clear();
      setState(() {
        _categoriaSelecionada = null;
        _fotoEscolhidaManualmente = false;
      });

      if (widget.onPublicadoSucesso != null) {
        widget.onPublicadoSucesso!();
      } else {
        widget.controller.selecionarAba(0);
      }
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
        final isEncontrei = _tipoSelecionado == TipoRegistroItem.ENCONTREI;
        final user = widget.controller.usuarioAtual;

        return Column(
          children: [
            UdescHeader(
              subtitulo: 'Cadastrar',
              usuarioLogado: user,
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
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
                  children: [
                    const Text(
                      'Cadastrar Pertence',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: UdescColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Informe os detalhes do objeto encontrado ou perdido na UDESC para publicação imediata no servidor',
                      style: TextStyle(
                        fontSize: 14,
                        color: UdescColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Seletor segmentado "Encontrei" vs "Perdi"
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF0FA),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _SegmentOption(
                              icon: Icons.verified_outlined,
                              label: 'Encontrei',
                              selected: isEncontrei,
                              onTap: () => setState(
                                () => _tipoSelecionado =
                                    TipoRegistroItem.ENCONTREI,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _SegmentOption(
                              icon: Icons.search_rounded,
                              label: 'Perdi',
                              selected: !isEncontrei,
                              onTap: () => setState(
                                () =>
                                    _tipoSelecionado = TipoRegistroItem.PERDI,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Card de Upload de Foto
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _abrirSeletorDeFoto,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 22,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F6FC),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFDCE6F5),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            if (_fotoEscolhidaManualmente) ...[
                              ItemImageWidget(
                                imageKey: _imageKeySelecionada,
                                width: 96,
                                height: 96,
                                borderRadius: 16,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Foto selecionada (toque para alterar)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: UdescColors.primaryBlue,
                                ),
                              ),
                            ] else ...[
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCE8FC),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.photo_camera_outlined,
                                  color: UdescColors.primaryBlue,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Adicionar foto do objeto',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: UdescColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'Toque para selecionar ou fotografar',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: UdescColors.textMuted,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE4EEFA),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_user_outlined,
                                    size: 14,
                                    color: UdescColors.primaryBlue,
                                  ),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Imagens nítidas agilizam a devolução',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: UdescColors.primaryBlue,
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
                    const SizedBox(height: 20),

                    // Campo: Nome do Item *
                    const _FieldLabel(text: 'Nome do Item', obrigatorio: true),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nomeCtrl,
                      validator: (v) {
                        if (v == null || v.trim().length < 3) {
                          return 'Informe o nome do pertence (mín. 3 caracteres)';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        hintText: 'Ex: Mochila Dell Preta com chaveiro',
                        prefixIcon: Icon(
                          Icons.assignment_turned_in_outlined,
                          size: 20,
                          color: UdescColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Campo: Categoria *
                    const _FieldLabel(text: 'Categoria', obrigatorio: true),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _categoriaSelecionada,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(
                          Icons.category_outlined,
                          size: 20,
                          color: UdescColors.textSecondary,
                        ),
                      ),
                      hint: const Text(
                        'Selecione uma categoria acadêmica',
                        style: TextStyle(
                          fontSize: 14,
                          color: UdescColors.textPrimary,
                        ),
                      ),
                      items: _categoriasAcademicas
                          .map(
                            (cat) => DropdownMenuItem(
                              value: cat,
                              child: Text(
                                cat,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _categoriaSelecionada = val),
                    ),
                    const SizedBox(height: 16),

                    // Campo: Onde foi encontrado / perdido *
                    _FieldLabel(
                      text: isEncontrei
                          ? 'Onde foi encontrado'
                          : 'Onde foi visto por último',
                      obrigatorio: true,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _localCtrl,
                      validator: (v) {
                        if (v == null || v.trim().length < 3) {
                          return 'Informe o bloco, sala ou setor do campus';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        hintText: 'Ex: Bloco B - Sala 102 (auditório)',
                        prefixIcon: Icon(
                          Icons.location_on_outlined,
                          size: 20,
                          color: UdescColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Campo: Data aproximada *
                    const _FieldLabel(
                      text: 'Data aproximada',
                      obrigatorio: true,
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _selecionarData,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(
                            Icons.calendar_today_outlined,
                            size: 19,
                            color: UdescColors.textSecondary,
                          ),
                          suffixIcon: Icon(
                            Icons.calendar_month_rounded,
                            size: 20,
                            color: UdescColors.textSecondary,
                          ),
                        ),
                        child: Text(
                          _formatarDataBr(_dataSelecionada),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: UdescColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Campo: Descrição do item + label "Detalhes distintivos"
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: _FieldLabel(
                            text: 'Descrição do item',
                            obrigatorio: false,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Detalhes distintivos',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: UdescColors.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _descricaoCtrl,
                      maxLines: 3,
                      validator: (v) {
                        if (v == null || v.trim().length < 5) {
                          return 'Descreva brevemente o pertence (mín. 5 caracteres)';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        hintText:
                            'Insira marcas de uso, cor exata, adesivos ou detalhes específicos para facilitar a identificação segura...',
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Card informativo: Publicação Online na API (PostgreSQL item-service)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE5ECF6)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: UdescColors.greenBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.cloud_done_outlined,
                              color: UdescColors.greenText,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Publicação Online • ${user.nome}',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: UdescColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Envia POST direto para ${widget.controller.api.baseUrl}/api/itens (PostgreSQL)',
                                  style: const TextStyle(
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
                    const SizedBox(height: 20),

                    // Botão Primário: Publicar Pertence
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _enviando ? null : _submeterFormulario,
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
                        label: const Text('Publicar Pertence na API'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Center(
                      child: Text(
                        'Gravado imediatamente no banco PostgreSQL do item-service',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: UdescColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Alerta Informativo de Custódia no rodapé
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDF3FC),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: UdescColors.primaryBlue,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Itens de alto valor são entregues presencialmente à portaria do campus após confirmação de posse.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF334E7B),
                                height: 1.35,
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

class _SegmentOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentOption({
    required this.icon,
    required this.label,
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
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected
                  ? UdescColors.primaryBlue
                  : UdescColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? UdescColors.primaryBlue
                    : UdescColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final bool obrigatorio;

  const _FieldLabel({required this.text, required this.obrigatorio});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: UdescColors.textPrimary,
        ),
        children: [
          if (obrigatorio)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                color: UdescColors.redDot,
                fontWeight: FontWeight.w800,
              ),
            ),
        ],
      ),
    );
  }
}
