import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/app_controller.dart';
import '../theme/udesc_theme.dart';
import '../widgets/item_image_widget.dart';
import '../widgets/udesc_header.dart';
import 'auth_admin_screen.dart';
import 'detalhes_item_screen.dart';

class CatalogoScreen extends StatefulWidget {
  final AppController controller;

  const CatalogoScreen({super.key, required this.controller});

  @override
  State<CatalogoScreen> createState() => _CatalogoScreenState();
}

class _CatalogoScreenState extends State<CatalogoScreen> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.controller.termoBusca);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatarDataCurta(String isoDate) {
    if (isoDate == '2026-11-14') return 'Ontem';
    final parts = isoDate.split('-');
    if (parts.length == 3) {
      return '${parts[2]}/${parts[1]}';
    }
    return isoDate;
  }

  IconData _iconeLocalizacao(String local) {
    final lower = local.toLowerCase();
    if (lower.contains('biblioteca')) return Icons.local_library_outlined;
    if (lower.contains('cantina') || lower.contains('restaurante')) {
      return Icons.storefront_outlined;
    }
    if (lower.contains('secretaria') || lower.contains('portaria')) {
      return Icons.apartment_rounded;
    }
    return Icons.location_on_outlined;
  }

  void _abrirModalFiltroAvancado() {
    final categorias = <String>[
      'Eletrônicos & Calculadoras',
      'Garrafas & Utensílios',
      'Chaves & Acessórios',
      'Vestuário & Mochilas',
      'Material Acadêmico / Livros',
      'Documentos & Carteirinhas',
    ];

    String? catTemp = widget.controller.filtroCategoria;
    TipoRegistroItem? tipoTemp = widget.controller.filtroTipoRegistro;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filtros Avançados',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: UdescColors.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            catTemp = null;
                            tipoTemp = null;
                          });
                        },
                        child: const Text('Limpar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Tipo de Registro',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: UdescColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Todos'),
                        selected: tipoTemp == null,
                        onSelected: (_) =>
                            setModalState(() => tipoTemp = null),
                      ),
                      ChoiceChip(
                        label: const Text('Itens Encontrados'),
                        selected: tipoTemp == TipoRegistroItem.ENCONTREI,
                        onSelected: (_) => setModalState(
                          () => tipoTemp = TipoRegistroItem.ENCONTREI,
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Itens Perdidos'),
                        selected: tipoTemp == TipoRegistroItem.PERDI,
                        onSelected: (_) => setModalState(
                          () => tipoTemp = TipoRegistroItem.PERDI,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Categoria Acadêmica',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: UdescColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: categorias.map((c) {
                      final sel = catTemp == c;
                      return FilterChip(
                        label: Text(
                          c,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                sel ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        selected: sel,
                        onSelected: (v) {
                          setModalState(() => catTemp = v ? c : null);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        widget.controller.selecionarFiltroAvancado(
                          categoria: catTemp,
                          tipoRegistro: tipoTemp,
                        );
                        Navigator.of(ctx).pop();
                      },
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Aplicar Filtros'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final itens = widget.controller.itensFiltrados;
        final filtroStatus = widget.controller.filtroStatus;
        final temFiltroExtra = widget.controller.filtroCategoria != null ||
            widget.controller.filtroTipoRegistro != null;
        final erroApi = widget.controller.erroApi;

        return Column(
          children: [
            UdescHeader(
              subtitulo: 'Catálogo',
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
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
                  children: [
                    const Text(
                      'Explorar Pertences',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: UdescColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Achados e perdidos no campus universitário (100% Online)',
                      style: TextStyle(
                        fontSize: 14.5,
                        color: UdescColors.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Barra de Status da API Online
                    if (erroApi != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: UdescColors.redBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: UdescColors.redDot.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.cloud_off_rounded,
                                  color: UdescColors.redText,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'API de Itens (item-service) não respondeu',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: UdescColors.redText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              erroApi,
                              style: const TextStyle(
                                fontSize: 12,
                                color: UdescColors.redText,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: UdescColors.redText,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: () => widget.controller
                                      .sincronizarComBackend(),
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Tentar Reconectar',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => AuthAdminScreen(
                                          controller: widget.controller,
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    'Configurar URL da API',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                    // Barra de Busca Arredondada com Ícone de Filtro
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF3FA),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        children: [
                          const SizedBox(width: 10),
                          const Icon(
                            Icons.search_rounded,
                            color: UdescColors.textMuted,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchCtrl,
                              onChanged: widget.controller.atualizarBusca,
                              decoration: const InputDecoration(
                                hintText: 'Buscar por item ou local...',
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                          if (_searchCtrl.text.isNotEmpty)
                            IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: UdescColors.textMuted,
                              ),
                              onPressed: () {
                                _searchCtrl.clear();
                                widget.controller.atualizarBusca('');
                              },
                            ),
                          IconButton(
                            tooltip: 'Filtrar por categoria',
                            onPressed: _abrirModalFiltroAvancado,
                            icon: Badge(
                              isLabelVisible: temFiltroExtra,
                              backgroundColor: UdescColors.primaryBlue,
                              child: const Icon(
                                Icons.tune_rounded,
                                color: UdescColors.textSecondary,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Chips horizontais de Status (Todos | Disponíveis | Reservados | Devolvidos)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _StatusChipPill(
                            label: 'Todos',
                            selected: filtroStatus == null,
                            onTap: () =>
                                widget.controller.selecionarFiltroStatus(null),
                          ),
                          const SizedBox(width: 8),
                          _StatusChipPill(
                            label: 'Disponíveis',
                            selected: filtroStatus == StatusItem.DISPONIVEL,
                            onTap: () => widget.controller
                                .selecionarFiltroStatus(StatusItem.DISPONIVEL),
                          ),
                          const SizedBox(width: 8),
                          _StatusChipPill(
                            label: 'Reservados',
                            selected: filtroStatus == StatusItem.RESERVADO,
                            onTap: () => widget.controller
                                .selecionarFiltroStatus(StatusItem.RESERVADO),
                          ),
                          const SizedBox(width: 8),
                          _StatusChipPill(
                            label: 'Devolvidos',
                            selected: filtroStatus == StatusItem.DEVOLVIDO,
                            onTap: () => widget.controller
                                .selecionarFiltroStatus(StatusItem.DEVOLVIDO),
                          ),
                        ],
                      ),
                    ),
                    if (temFiltroExtra) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (widget.controller.filtroCategoria != null)
                            InputChip(
                              label: Text(
                                widget.controller.filtroCategoria!,
                                style: const TextStyle(fontSize: 12),
                              ),
                              onDeleted: () =>
                                  widget.controller.selecionarFiltroAvancado(
                                categoria: null,
                                tipoRegistro:
                                    widget.controller.filtroTipoRegistro,
                              ),
                            ),
                          if (widget.controller.filtroTipoRegistro != null)
                            InputChip(
                              label: Text(
                                widget.controller.filtroTipoRegistro!.label,
                                style: const TextStyle(fontSize: 12),
                              ),
                              onDeleted: () =>
                                  widget.controller.selecionarFiltroAvancado(
                                categoria: widget.controller.filtroCategoria,
                                tipoRegistro: null,
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),

                    // ListView de Cards de Pertences vindos do Backend
                    if (itens.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 42,
                          horizontal: 20,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE8EEF5)),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.cloud_sync_rounded,
                              size: 48,
                              color: Colors.blueGrey.shade300,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              widget.controller.todosItens.isEmpty
                                  ? 'Nenhum pertence retornado pela API (${widget.controller.api.baseUrl})'
                                  : 'Nenhum pertence encontrado com este filtro',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: UdescColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.controller.todosItens.isEmpty
                                  ? 'Certifique-se de que o backend Docker Compose está ativo ou clique abaixo para popular o banco PostgreSQL via POST /itens.'
                                  : 'Tente limpar os filtros ou cadastre um novo objeto.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: UdescColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (widget.controller.todosItens.isEmpty)
                              ElevatedButton.icon(
                                onPressed: () async {
                                  try {
                                    final qtd = await widget.controller
                                        .popularBancoBackendComItensUdesc();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '$qtd itens enviados via POST para o PostgreSQL da API!',
                                        ),
                                        backgroundColor: UdescColors.greenText,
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
                                icon: const Icon(
                                  Icons.cloud_upload_outlined,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Popular Banco da API (POST /itens)',
                                ),
                              )
                            else
                              OutlinedButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  widget.controller.limparFiltros();
                                },
                                child: const Text('Mostrar Todos'),
                              ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: itens.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = itens[index];
                          final isDevolvido =
                              item.status == StatusItem.DEVOLVIDO;

                          return Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => DetalhesItemScreen(
                                      controller: widget.controller,
                                      itemId: item.id,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFE6ECF5),
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black
                                          .withValues(alpha: 0.025),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    ItemImageWidget(
                                      imageKey: item.imageKey,
                                      width: 78,
                                      height: 78,
                                      borderRadius: 14,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              StatusItemBadge(
                                                status: item.status,
                                                compacto: true,
                                              ),
                                              Text(
                                                _formatarDataCurta(
                                                  item.dataRegistro,
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: UdescColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 7),
                                          Text(
                                            item.nome,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: UdescColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Row(
                                            children: [
                                              Icon(
                                                _iconeLocalizacao(
                                                  item.localizacao,
                                                ),
                                                size: 15,
                                                color: UdescColors.textMuted,
                                              ),
                                              const SizedBox(width: 5),
                                              Expanded(
                                                child: Text(
                                                  item.localizacao,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: UdescColors
                                                        .textSecondary,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (isDevolvido)
                                      Icon(
                                        Icons.check_circle_outline_rounded,
                                        color: Colors.blueGrey.shade300,
                                        size: 22,
                                      )
                                    else
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: UdescColors.textMuted,
                                        size: 22,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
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

class _StatusChipPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StatusChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? UdescColors.primaryBlue : const Color(0xFFEEF3FA),
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : UdescColors.textSecondary,
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
