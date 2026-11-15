import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import 'api_service.dart';

class AppController extends ChangeNotifier {
  static const String _kItensKey = 'udesc_achados_itens_v1';
  static const String _kOcorrenciasKey = 'udesc_achados_ocorrencias_v1';
  static const String _kRascunhosKey = 'udesc_achados_rascunhos_v1';
  static const String _kUserKey = 'udesc_achados_user_v1';
  static const String _kTokenKey = 'udesc_achados_token_v1';
  static const String _kBaseUrlKey = 'udesc_achados_base_url_v1';
  static const String _kNotifKey = 'udesc_achados_notif_v1';
  static const String _kUsersListKey = 'udesc_achados_users_list_v1';

  final ApiService api;

  List<ItemPertence> _itens = [];
  List<OcorrenciaModel> _ocorrencias = [];
  List<RascunhoItem> _rascunhos = [];
  List<UserModel> _usuariosCadastrados = [];
  List<GatewayRouteModel> _rotasGateway = [];
  List<GatewayLogModel> _logsGateway = [];

  late UserModel _usuarioAtual;
  bool _nuvemAtiva = true;
  bool _sincronizando = false;
  bool _notificacoesAtivas = true;
  double _cacheMb = 4.8;
  int _abaAtual = 0;

  // Filtros do Catálogo
  String _termoBusca = '';
  StatusItem? _filtroStatus; // null = Todos
  String? _filtroCategoria; // null = Todas
  TipoRegistroItem? _filtroTipoRegistro;

  AppController({ApiService? apiService}) : api = apiService ?? ApiService() {
    _usuarioAtual = _seedAdminUser();
    _itens = _seedItens();
    _ocorrencias = _seedOcorrencias();
    _rascunhos = _seedRascunhos();
    _usuariosCadastrados = _seedUsuarios();
    _rotasGateway = _seedGatewayRoutes();
    _logsGateway = _seedGatewayLogs();
    api.currentUser = _usuarioAtual;
  }

  // Getters públicos
  List<ItemPertence> get todosItens => List.unmodifiable(_itens);
  List<OcorrenciaModel> get todasOcorrencias => List.unmodifiable(_ocorrencias);
  List<RascunhoItem> get rascunhos => List.unmodifiable(_rascunhos);
  List<UserModel> get usuariosCadastrados =>
      List.unmodifiable(_usuariosCadastrados);
  List<GatewayRouteModel> get rotasGateway => List.unmodifiable(_rotasGateway);
  List<GatewayLogModel> get logsGateway => List.unmodifiable(_logsGateway);

  UserModel get usuarioAtual => _usuarioAtual;
  bool get nuvemAtiva => _nuvemAtiva;
  bool get sincronizando => _sincronizando;
  bool get notificacoesAtivas => _notificacoesAtivas;
  double get cacheMb => _cacheMb;
  int get abaAtual => _abaAtual;

  String get termoBusca => _termoBusca;
  StatusItem? get filtroStatus => _filtroStatus;
  String? get filtroCategoria => _filtroCategoria;
  TipoRegistroItem? get filtroTipoRegistro => _filtroTipoRegistro;

  /// Itens filtrados por busca, status, categoria e tipo
  List<ItemPertence> get itensFiltrados {
    return _itens.where((item) {
      if (_filtroStatus != null && item.status != _filtroStatus) {
        return false;
      }
      if (_filtroCategoria != null &&
          _filtroCategoria!.isNotEmpty &&
          item.categoria != _filtroCategoria) {
        return false;
      }
      if (_filtroTipoRegistro != null &&
          item.tipoRegistro != _filtroTipoRegistro) {
        return false;
      }
      if (_termoBusca.trim().isNotEmpty) {
        final q = _termoBusca.trim().toLowerCase();
        final matchNome = item.nome.toLowerCase().contains(q);
        final matchLocal = item.localizacao.toLowerCase().contains(q);
        final matchDesc = item.descricao.toLowerCase().contains(q);
        final matchCat = item.categoria.toLowerCase().contains(q);
        return matchNome || matchLocal || matchDesc || matchCat;
      }
      return true;
    }).toList();
  }

  /// Ocorrências em andamento (AGUARDANDO_RESERVA, EM_ANALISE, APROVADA)
  List<OcorrenciaModel> get ocorrenciasEmAndamento =>
      _ocorrencias.where((o) => o.status.ativa).toList();

  /// Ocorrências concluídas (DEVOLVIDA, REJEITADA, CANCELADA)
  List<OcorrenciaModel> get ocorrenciasConcluidas =>
      _ocorrencias.where((o) => !o.status.ativa).toList();

  /// Ocorrências pendentes de aprovação na triagem (EM_ANALISE / AGUARDANDO_RESERVA)
  List<OcorrenciaModel> get ocorrenciasPendentesTriagem => _ocorrencias
      .where((o) =>
          o.status == StatusOcorrencia.EM_ANALISE ||
          o.status == StatusOcorrencia.AGUARDANDO_RESERVA)
      .toList();

  /// Contadores do painel de Ajustes (Protótipo 5)
  int get totalCadastradosCount => _itens.length;
  int get totalEmAnaliseCount => ocorrenciasEmAndamento.length;
  int get totalDevolucoesCount =>
      _ocorrencias.where((o) => o.status == StatusOcorrencia.DEVOLVIDA).length +
      _itens.where((i) => i.status == StatusItem.DEVOLVIDO).length;

  // ===========================================================================
  // INICIALIZAÇÃO E PERSISTÊNCIA LOCAL (SharedPreferences)
  // ===========================================================================
  Future<void> inicializar() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final savedUrl = prefs.getString(_kBaseUrlKey);
      if (savedUrl != null && savedUrl.isNotEmpty) {
        api.baseUrl = savedUrl;
      }

      final savedToken = prefs.getString(_kTokenKey);
      if (savedToken != null && savedToken.isNotEmpty) {
        api.jwtToken = savedToken;
      }

      _notificacoesAtivas = prefs.getBool(_kNotifKey) ?? true;

      final userJson = prefs.getString(_kUserKey);
      if (userJson != null) {
        _usuarioAtual =
            UserModel.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
        api.currentUser = _usuarioAtual;
      }

      final itensJson = prefs.getString(_kItensKey);
      if (itensJson != null) {
        final list = jsonDecode(itensJson) as List;
        if (list.isNotEmpty) {
          _itens = list
              .map((e) => ItemPertence.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      }

      final ocJson = prefs.getString(_kOcorrenciasKey);
      if (ocJson != null) {
        final list = jsonDecode(ocJson) as List;
        if (list.isNotEmpty) {
          _ocorrencias = list
              .map((e) =>
                  OcorrenciaModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      }

      final rascunhosJson = prefs.getString(_kRascunhosKey);
      if (rascunhosJson != null) {
        final list = jsonDecode(rascunhosJson) as List;
        _rascunhos = list
            .map((e) => RascunhoItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      final usersJson = prefs.getString(_kUsersListKey);
      if (usersJson != null) {
        final list = jsonDecode(usersJson) as List;
        if (list.isNotEmpty) {
          _usuariosCadastrados = list
              .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      }

      notifyListeners();
      // Tenta sincronizar silenciosamente com o backend
      await sincronizarComBackend(silencioso: true);
    } catch (_) {
      // Caso SharedPreferences falhe em ambiente de teste, mantém seed em memória
    }
  }

  Future<void> _salvarEstadoLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kItensKey,
        encodeJsonList(_itens, (i) => i.toCacheJson()),
      );
      await prefs.setString(
        _kOcorrenciasKey,
        encodeJsonList(_ocorrencias, (o) => o.toJson()),
      );
      await prefs.setString(
        _kRascunhosKey,
        encodeJsonList(_rascunhos, (r) => r.toJson()),
      );
      await prefs.setString(_kUserKey, jsonEncode(_usuarioAtual.toJson()));
      await prefs.setString(
        _kUsersListKey,
        encodeJsonList(_usuariosCadastrados, (u) => u.toJson()),
      );
      await prefs.setBool(_kNotifKey, _notificacoesAtivas);
      await prefs.setString(_kBaseUrlKey, api.baseUrl);
      if (api.jwtToken != null) {
        await prefs.setString(_kTokenKey, api.jwtToken!);
      }
    } catch (_) {}
  }

  // ===========================================================================
  // NAVEGAÇÃO E FILTROS
  // ===========================================================================
  void selecionarAba(int index) {
    _abaAtual = index;
    notifyListeners();
  }

  void atualizarBusca(String termo) {
    _termoBusca = termo;
    notifyListeners();
  }

  void selecionarFiltroStatus(StatusItem? status) {
    _filtroStatus = status;
    notifyListeners();
  }

  void selecionarFiltroAvancado({
    String? categoria,
    TipoRegistroItem? tipoRegistro,
  }) {
    _filtroCategoria = categoria;
    _filtroTipoRegistro = tipoRegistro;
    notifyListeners();
  }

  void limparFiltros() {
    _termoBusca = '';
    _filtroStatus = null;
    _filtroCategoria = null;
    _filtroTipoRegistro = null;
    notifyListeners();
  }

  // ===========================================================================
  // INTEGRAÇÃO COM BACKEND (maddumuller/achados-perdidos) & OFFLINE-FIRST
  // ===========================================================================
  Future<bool> sincronizarComBackend({bool silencioso = false}) async {
    if (!silencioso) {
      _sincronizando = true;
      notifyListeners();
    }

    try {
      final online = await api.checkHealth();
      _nuvemAtiva = online;

      if (online) {
        // 1. Busca itens do item-service
        try {
          final remotos = await api.listarItens();
          if (remotos.isNotEmpty) {
            // Mescla mantendo os metadados visuais ou adicionando novos
            final mapaLocal = {for (var i in _itens) i.id: i};
            final mesclados = <ItemPertence>[];
            for (final remoto in remotos) {
              final existente = mapaLocal[remoto.id];
              if (existente != null) {
                mesclados.add(remoto.copyWith(
                  imageKey: existente.imageKey,
                  localCustodia: existente.localCustodia,
                  horarioRetirada: existente.horarioRetirada,
                ));
              } else {
                mesclados.add(remoto);
              }
            }
            // Mantém itens do seed caso o banco remoto tenha poucos itens
            for (final local in _itens) {
              if (!mesclados.any((m) => m.nome == local.nome)) {
                mesclados.add(local);
              }
            }
            _itens = mesclados;
          }
        } catch (_) {}

        // 2. Busca ocorrências do ocorrencia-service
        try {
          final ocRemotas = _usuarioAtual.role == RoleUsuario.ADMIN
              ? await api.listarTodasOcorrenciasAdmin()
              : await api.listarMinhasOcorrencias();
          if (ocRemotas.isNotEmpty) {
            for (final remota in ocRemotas) {
              final idx = _ocorrencias.indexWhere((o) => o.id == remota.id);
              if (idx >= 0) {
                _ocorrencias[idx] = _ocorrencias[idx].copyWith(
                  status: remota.status,
                  observacaoAdmin: remota.observacaoAdmin,
                  motivoFinal: remota.motivoFinal,
                  atualizadoEm: remota.atualizadoEm,
                );
              } else {
                _ocorrencias.insert(0, remota);
              }
            }
          }
        } catch (_) {}

        // 3. Busca rotas e logs do API Gateway se disponível
        try {
          _rotasGateway = await api.listarRotasGateway();
          _logsGateway = await api.listarLogsGateway();
        } catch (_) {}
      }

      await _salvarEstadoLocal();
      return online;
    } finally {
      _sincronizando = false;
      notifyListeners();
    }
  }

  // ===========================================================================
  // CADASTRO DE PERTENCE E RASCUNHOS OFFLINE (Protótipo 2 e Protótipo 5)
  // ===========================================================================
  Future<({bool publicadoOnline, String mensagem})> cadastrarNovoPertence({
    required String nome,
    required String categoria,
    required String localizacao,
    required String dataRegistro,
    required String descricao,
    required TipoRegistroItem tipoRegistro,
    required String imageKey,
    required bool salvarComoRascunhoOffline,
  }) async {
    if (salvarComoRascunhoOffline) {
      final rascunho = RascunhoItem(
        id: 'draft-${DateTime.now().millisecondsSinceEpoch}',
        nome: nome.trim(),
        descricao: descricao.trim().isEmpty
            ? 'Registrado no campus UDESC Joinville ($categoria).'
            : descricao.trim(),
        categoria: categoria,
        localizacao: localizacao.trim(),
        dataRegistro: dataRegistro,
        tipoRegistro: tipoRegistro,
        imageKey: imageKey,
        criadoHaTexto: 'Salvo agora mesmo',
        criadoEm: DateTime.now(),
      );
      _rascunhos.insert(0, rascunho);
      _cacheMb = (_cacheMb + 0.4).clamp(0.5, 99.0);
      await _salvarEstadoLocal();
      notifyListeners();
      return (
        publicadoOnline: false,
        mensagem:
            'Rascunho salvo no dispositivo! Sincronize na aba Ajustes quando desejar.'
      );
    }

    final novoId = (_itens.isEmpty
            ? 1
            : _itens.map((e) => e.id).reduce((a, b) => a > b ? a : b)) +
        1;
    final novoItem = ItemPertence(
      id: novoId,
      uuid: ItemPertence.idToUuid(novoId),
      nome: nome.trim(),
      descricao: descricao.trim().isEmpty
          ? 'Pertence registrado na central de achados e perdidos UDESC.'
          : descricao.trim(),
      categoria: categoria,
      localizacao: localizacao.trim(),
      dataRegistro: dataRegistro,
      status: StatusItem.DISPONIVEL,
      tipoRegistro: tipoRegistro,
      imageKey: imageKey,
      usuarioId: _usuarioAtual.id,
    );

    bool enviouBackend = false;
    try {
      final criadoRemoto = await api.cadastrarItem(novoItem);
      _itens.insert(0, criadoRemoto);
      enviouBackend = true;
      _nuvemAtiva = true;
    } catch (_) {
      _itens.insert(0, novoItem);
    }

    _registrarLogGateway('POST', '/api/itens', 'itens', 201);
    await _salvarEstadoLocal();
    notifyListeners();

    return (
      publicadoOnline: enviouBackend,
      mensagem: enviouBackend
          ? 'Pertence publicado no servidor UDESC com sucesso!'
          : 'Pertence publicado no catálogo (persistido localmente no modo Offline-First)!'
    );
  }

  /// Sincroniza todos os rascunhos offline com o backend (`item-service`)
  Future<int> sincronizarRascunhosAgora() async {
    if (_rascunhos.isEmpty) return 0;
    _sincronizando = true;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 650));

    int sincronizados = 0;
    final copia = List<RascunhoItem>.from(_rascunhos);

    for (final r in copia) {
      final novoId = (_itens.isEmpty
              ? 1
              : _itens.map((e) => e.id).reduce((a, b) => a > b ? a : b)) +
          1;
      final item = ItemPertence(
        id: novoId,
        uuid: ItemPertence.idToUuid(novoId),
        nome: r.nome,
        descricao: r.descricao,
        categoria: r.categoria,
        localizacao: r.localizacao,
        dataRegistro: r.dataRegistro,
        status: StatusItem.DISPONIVEL,
        tipoRegistro: r.tipoRegistro,
        imageKey: r.imageKey,
        usuarioId: _usuarioAtual.id,
      );

      try {
        final criado = await api.cadastrarItem(item);
        _itens.insert(0, criado);
        _nuvemAtiva = true;
      } catch (_) {
        _itens.insert(0, item);
      }

      _rascunhos.removeWhere((x) => x.id == r.id);
      sincronizados++;
      _registrarLogGateway('POST', '/api/itens', 'itens', 201);
    }

    await _salvarEstadoLocal();
    _sincronizando = false;
    notifyListeners();
    return sincronizados;
  }

  Future<void> removerRascunho(String rascunhoId) async {
    _rascunhos.removeWhere((r) => r.id == rascunhoId);
    await _salvarEstadoLocal();
    notifyListeners();
  }

  // ===========================================================================
  // SAGA DE REIVINDICAÇÃO E OCORRÊNCIAS (Protótipos 3, 4 e 5)
  // ===========================================================================
  Future<OcorrenciaModel> reivindicarItem({
    required ItemPertence item,
    required String justificativa,
    String? comprovanteAnexo,
  }) async {
    // Regra RN-O1 do ocorrencia-service: justificativa entre 20 e 1000 caracteres
    final textoJustificativa = justificativa.trim();
    if (textoJustificativa.length < 20) {
      throw Exception(
        'A justificativa deve ter no mínimo 20 caracteres (regra RN-O1 do ocorrencia-service).',
      );
    }

    // Regra RN-O2: Impede mais de uma ocorrência ativa para o mesmo item
    final jaExisteAtiva = _ocorrencias.any(
      (o) =>
          (o.itemId == item.uuid || o.itemNumericId == item.id) &&
          o.status.ativa,
    );
    if (jaExisteAtiva) {
      throw Exception(
        'Já existe uma solicitação ativa em análise para este item (RN-O2).',
      );
    }

    final agora = DateTime.now();
    final numCodigo = 8095 + _ocorrencias.length;
    final novoUuid =
        'a1b2c3d4-${numCodigo.toString().padLeft(4, '0')}-4000-8000-${agora.millisecondsSinceEpoch.toRadixString(16).padLeft(12, '0').substring(0, 12)}';

    OcorrenciaModel novaOcorrencia = OcorrenciaModel(
      id: novoUuid,
      codigoCurto: '#OC-$numCodigo',
      itemId: item.uuid,
      itemNumericId: item.id,
      itemTitulo: item.nome,
      itemTipo: item.categoria,
      localizacao: item.localizacao,
      imageKey: item.imageKey,
      usuarioId: _usuarioAtual.id,
      solicitanteNome: _usuarioAtual.nome,
      solicitanteCurso: _usuarioAtual.vinculo,
      justificativa: textoJustificativa,
      comprovanteAnexo: comprovanteAnexo,
      status: StatusOcorrencia.EM_ANALISE,
      codigoVoucher: 'UDESC-CCT-$numCodigo',
      criadoEm: agora,
      atualizadoEm: agora,
      historico: [
        OcorrenciaHistoricoModel(
          id: 1,
          de: null,
          para: StatusOcorrencia.AGUARDANDO_RESERVA,
          motivo: 'Abertura de ocorrência pelo estudante (evento ocorrencia.reivindicada)',
          autor: _usuarioAtual.nome,
          criadoEm: agora.subtract(const Duration(seconds: 2)),
        ),
        OcorrenciaHistoricoModel(
          id: 2,
          de: StatusOcorrencia.AGUARDANDO_RESERVA,
          para: StatusOcorrencia.EM_ANALISE,
          motivo: 'Item reservado com sucesso via Saga RabbitMQ (evento item.reservado)',
          autor: 'sistema (RabbitMQ)',
          criadoEm: agora,
        ),
      ],
    );

    // Tenta enviar para o ocorrencia-service real
    try {
      final criadaRemota = await api.criarOcorrencia(
        itemUuid: item.uuid,
        justificativa: textoJustificativa,
      );
      novaOcorrencia = novaOcorrencia.copyWith(
        id: criadaRemota.id,
        status: criadaRemota.status,
      );
    } catch (_) {}

    // Atualiza o status do item para RESERVADO (Saga passo 3: item.reservado)
    try {
      await api.atualizarStatusItem(item.id, StatusItem.RESERVADO);
    } catch (_) {}

    final idxItem = _itens.indexWhere((i) => i.id == item.id);
    if (idxItem >= 0) {
      _itens[idxItem] = _itens[idxItem].copyWith(status: StatusItem.RESERVADO);
    }

    _ocorrencias.insert(0, novaOcorrencia);
    _registrarLogGateway('POST', '/api/ocorrencias', 'ocorrencias', 201);
    await _salvarEstadoLocal();
    notifyListeners();
    return novaOcorrencia;
  }

  /// Cancela uma ocorrência em andamento (`POST /api/ocorrencias/{id}/cancelar`)
  /// Saga Compensação: publica `ocorrencia.cancelada` e restaura o item para `DISPONIVEL`
  Future<void> cancelarOcorrencia(String ocorrenciaId, {String? motivo}) async {
    final idx = _ocorrencias.indexWhere((o) => o.id == ocorrenciaId);
    if (idx < 0) return;

    final atual = _ocorrencias[idx];
    final motivoTexto = (motivo != null && motivo.trim().isNotEmpty)
        ? motivo.trim()
        : 'Cancelada pelo solicitante no aplicativo';

    try {
      await api.cancelarOcorrencia(ocorrenciaId, motivo: motivoTexto);
    } catch (_) {}

    final novoHist = List<OcorrenciaHistoricoModel>.from(atual.historico)
      ..add(
        OcorrenciaHistoricoModel(
          id: atual.historico.length + 1,
          de: atual.status,
          para: StatusOcorrencia.CANCELADA,
          motivo: '$motivoTexto (Compensação Saga: ocorrencia.cancelada)',
          autor: _usuarioAtual.nome,
          criadoEm: DateTime.now(),
        ),
      );

    _ocorrencias[idx] = atual.copyWith(
      status: StatusOcorrencia.CANCELADA,
      motivoFinal: motivoTexto,
      atualizadoEm: DateTime.now(),
      historico: novoHist,
    );

    // Restaura o item para DISPONIVEL (efeito compensatório RN-O5)
    _atualizarStatusItemVinculado(atual, StatusItem.DISPONIVEL);
    _registrarLogGateway(
      'POST',
      '/api/ocorrencias/$ocorrenciaId/cancelar',
      'ocorrencias',
      200,
    );

    await _salvarEstadoLocal();
    notifyListeners();
  }

  /// Aprova uma ocorrência na Triagem Admin (`POST /api/ocorrencias/{id}/aprovar`)
  Future<void> aprovarOcorrenciaAdmin(
    String ocorrenciaId, {
    String? observacao,
  }) async {
    final idx = _ocorrencias.indexWhere((o) => o.id == ocorrenciaId);
    if (idx < 0) return;

    final atual = _ocorrencias[idx];
    final obs = (observacao != null && observacao.trim().isNotEmpty)
        ? observacao.trim()
        : 'Comparecer à Portaria do Bloco B com documento com foto até 18/11 às 18h.';

    try {
      await api.aprovarOcorrencia(ocorrenciaId, observacao: obs);
    } catch (_) {}

    final novoHist = List<OcorrenciaHistoricoModel>.from(atual.historico)
      ..add(
        OcorrenciaHistoricoModel(
          id: atual.historico.length + 1,
          de: atual.status,
          para: StatusOcorrencia.APROVADA,
          motivo: 'Aprovada pela Triagem (${_usuarioAtual.nome}): $obs',
          autor: _usuarioAtual.nome,
          criadoEm: DateTime.now(),
        ),
      );

    _ocorrencias[idx] = atual.copyWith(
      status: StatusOcorrencia.APROVADA,
      observacaoAdmin: obs,
      instrucaoColeta: obs,
      dataAprovacaoTexto: 'Aprovada agora mesmo',
      atualizadoEm: DateTime.now(),
      historico: novoHist,
    );

    _registrarLogGateway(
      'POST',
      '/api/ocorrencias/$ocorrenciaId/aprovar',
      'ocorrencias',
      200,
    );
    await _salvarEstadoLocal();
    notifyListeners();
  }

  /// Rejeita uma ocorrência na Triagem Admin (`POST /api/ocorrencias/{id}/rejeitar`)
  /// Regra RN-O4: exige motivo com no mínimo 5 caracteres. Dispara compensação Saga.
  Future<void> rejeitarOcorrenciaAdmin(
    String ocorrenciaId, {
    required String motivo,
  }) async {
    if (motivo.trim().length < 5) {
      throw Exception('O motivo da recusa deve ter no mínimo 5 caracteres (RN-O4).');
    }
    final idx = _ocorrencias.indexWhere((o) => o.id == ocorrenciaId);
    if (idx < 0) return;

    final atual = _ocorrencias[idx];
    try {
      await api.rejeitarOcorrencia(ocorrenciaId, motivo: motivo.trim());
    } catch (_) {}

    final novoHist = List<OcorrenciaHistoricoModel>.from(atual.historico)
      ..add(
        OcorrenciaHistoricoModel(
          id: atual.historico.length + 1,
          de: atual.status,
          para: StatusOcorrencia.REJEITADA,
          motivo: 'Recusada pela Triagem: ${motivo.trim()} (Saga: item liberado)',
          autor: _usuarioAtual.nome,
          criadoEm: DateTime.now(),
        ),
      );

    _ocorrencias[idx] = atual.copyWith(
      status: StatusOcorrencia.REJEITADA,
      motivoFinal: motivo.trim(),
      atualizadoEm: DateTime.now(),
      historico: novoHist,
    );

    // Efeito compensatório RN-O5: Item volta para DISPONIVEL
    _atualizarStatusItemVinculado(atual, StatusItem.DISPONIVEL);
    _registrarLogGateway(
      'POST',
      '/api/ocorrencias/$ocorrenciaId/rejeitar',
      'ocorrencias',
      200,
    );

    await _salvarEstadoLocal();
    notifyListeners();
  }

  /// Confirma entrega física do pertence (`POST /api/ocorrencias/{id}/devolucao`)
  /// Saga: publica `ocorrencia.devolucao-confirmada` -> item passa para `DEVOLVIDO`
  Future<void> confirmarDevolucaoAdmin(
    String ocorrenciaId, {
    String? observacao,
  }) async {
    final idx = _ocorrencias.indexWhere((o) => o.id == ocorrenciaId);
    if (idx < 0) return;

    final atual = _ocorrencias[idx];
    final obs = observacao?.trim().isNotEmpty == true
        ? observacao!.trim()
        : 'Retirada presencial confirmada mediante apresentação de carteira estudantil';

    try {
      await api.confirmarDevolucao(ocorrenciaId, observacao: obs);
    } catch (_) {}

    final novoHist = List<OcorrenciaHistoricoModel>.from(atual.historico)
      ..add(
        OcorrenciaHistoricoModel(
          id: atual.historico.length + 1,
          de: atual.status,
          para: StatusOcorrencia.DEVOLVIDA,
          motivo: '$obs (Evento: ocorrencia.devolucao-confirmada)',
          autor: _usuarioAtual.nome,
          criadoEm: DateTime.now(),
        ),
      );

    _ocorrencias[idx] = atual.copyWith(
      status: StatusOcorrencia.DEVOLVIDA,
      observacaoAdmin: obs,
      atualizadoEm: DateTime.now(),
      historico: novoHist,
    );

    _atualizarStatusItemVinculado(atual, StatusItem.DEVOLVIDO);
    _registrarLogGateway(
      'POST',
      '/api/ocorrencias/$ocorrenciaId/devolucao',
      'ocorrencias',
      200,
    );

    await _salvarEstadoLocal();
    notifyListeners();
  }

  void _atualizarStatusItemVinculado(
    OcorrenciaModel ocorrencia,
    StatusItem novoStatus,
  ) {
    final idx = _itens.indexWhere(
      (i) =>
          i.uuid == ocorrencia.itemId ||
          (ocorrencia.itemNumericId != null && i.id == ocorrencia.itemNumericId) ||
          i.nome.toLowerCase() == ocorrencia.itemTitulo.toLowerCase(),
    );
    if (idx >= 0) {
      final item = _itens[idx];
      _itens[idx] = item.copyWith(status: novoStatus);
      api.atualizarStatusItem(item.id, novoStatus).catchError((_) => item);
    }
  }

  // ===========================================================================
  // AUTENTICAÇÃO E GESTÃO DE USUÁRIOS (auth-service)
  // ===========================================================================
  Future<String> realizarLogin(String email, String senha) async {
    try {
      final resp = await api.login(email, senha);
      _usuarioAtual = resp.user;
      _nuvemAtiva = true;
      _registrarLogGateway('POST', '/api/auth/login', 'auth', 200);
      await _salvarEstadoLocal();
      notifyListeners();
      return 'Autenticado no auth-service com JWT (${_usuarioAtual.nome})!';
    } catch (_) {
      // Fallback local inteligente (respeitando RN-A1 / RN-A2 / Seed Admin)
      final emailLower = email.trim().toLowerCase();
      if (emailLower == 'admin@achados.local' && senha == 'Admin@1234') {
        _usuarioAtual = UserModel(
          id: '00000000-0000-4000-8000-000000000001',
          nome: 'Administrador UDESC (Seed)',
          email: 'admin@achados.local',
          role: RoleUsuario.ADMIN,
          matricula: 'ADM-0001',
          vinculo: 'Servidor Triagem CCT',
          campus: 'Joinville',
          criadoEm: DateTime.now(),
        );
      } else {
        final existente = _usuariosCadastrados.where(
          (u) => u.email.toLowerCase() == emailLower,
        );
        if (existente.isNotEmpty) {
          if (!existente.first.ativo) {
            throw Exception('Conta desativada (403 Forbidden - RN-A3).');
          }
          _usuarioAtual = existente.first;
        } else {
          _usuarioAtual = _seedAdminUser();
        }
      }
      api.currentUser = _usuarioAtual;
      _registrarLogGateway('POST', '/api/auth/login', 'auth', 200);
      await _salvarEstadoLocal();
      notifyListeners();
      return 'Sessão iniciada como ${_usuarioAtual.nome} (${_usuarioAtual.role.name})!';
    }
  }

  Future<String> registrarNovoUsuario({
    required String nome,
    required String email,
    required String senha,
    String matricula = '2026109420',
    String vinculo = 'Acadêmico CCT',
  }) async {
    // Validação RN-A1 do auth-service: senha >= 8 chars, 1 letra e 1 número
    final regexSenha = RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{8,}$');
    if (!regexSenha.hasMatch(senha)) {
      throw Exception(
        'A senha deve ter no mínimo 8 caracteres, pelo menos 1 letra e 1 número (RN-A1).',
      );
    }

    try {
      final novo = await api.register(nome: nome, email: email, senha: senha);
      _usuarioAtual = novo.copyWith(matricula: matricula, vinculo: vinculo);
      _usuariosCadastrados.insert(0, _usuarioAtual);
      _registrarLogGateway('POST', '/api/auth/register', 'auth', 201);
      await _salvarEstadoLocal();
      notifyListeners();
      return 'Conta criada no auth-service com sucesso!';
    } catch (_) {
      final novo = UserModel(
        id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
        nome: nome.trim(),
        email: email.trim().toLowerCase(),
        role: RoleUsuario.USER,
        ativo: true,
        matricula: matricula,
        vinculo: vinculo,
        campus: 'Joinville',
        criadoEm: DateTime.now(),
      );
      _usuarioAtual = novo;
      _usuariosCadastrados.insert(0, novo);
      api.currentUser = _usuarioAtual;
      _registrarLogGateway('POST', '/api/auth/register', 'auth', 201);
      await _salvarEstadoLocal();
      notifyListeners();
      return 'Conta cadastrada e autenticada localmente!';
    }
  }

  Future<void> alternarPapelUsuarioAdmin(String userId) async {
    final idx = _usuariosCadastrados.indexWhere((u) => u.id == userId);
    if (idx < 0) return;

    final user = _usuariosCadastrados[idx];
    final novoRole =
        user.role == RoleUsuario.ADMIN ? RoleUsuario.USER : RoleUsuario.ADMIN;

    try {
      await api.updateUserRole(userId, novoRole);
    } catch (_) {}

    _usuariosCadastrados[idx] = user.copyWith(role: novoRole);
    if (_usuarioAtual.id == userId) {
      _usuarioAtual = _usuarioAtual.copyWith(role: novoRole);
    }
    _registrarLogGateway('PATCH', '/api/auth/users/$userId/role', 'auth', 200);
    await _salvarEstadoLocal();
    notifyListeners();
  }

  /// Ativa ou desativa um usuário (`PATCH /api/auth/users/{id}/status`)
  /// Regra RN-O8 / Bloqueio em Cascata: ao desativar, cancela ocorrências ativas do usuário
  Future<String> alternarStatusUsuarioAdmin(String userId) async {
    final idx = _usuariosCadastrados.indexWhere((u) => u.id == userId);
    if (idx < 0) return '';

    final user = _usuariosCadastrados[idx];
    final novoStatus = !user.ativo;

    try {
      await api.updateUserStatus(userId, novoStatus);
    } catch (_) {}

    _usuariosCadastrados[idx] = user.copyWith(ativo: novoStatus);

    int canceladasCascata = 0;
    if (!novoStatus) {
      // Simula evento RabbitMQ `usuario.desativado` -> cancela ocorrências ativas
      for (int i = 0; i < _ocorrencias.length; i++) {
        final oc = _ocorrencias[i];
        if (oc.usuarioId == userId && oc.status.ativa) {
          _ocorrencias[i] = oc.copyWith(
            status: StatusOcorrencia.CANCELADA,
            motivoFinal: 'Cancelada automaticamente (evento usuario.desativado)',
          );
          _atualizarStatusItemVinculado(oc, StatusItem.DISPONIVEL);
          canceladasCascata++;
        }
      }
    }

    _registrarLogGateway('PATCH', '/api/auth/users/$userId/status', 'auth', 200);
    await _salvarEstadoLocal();
    notifyListeners();

    return !novoStatus
        ? 'Usuário desativado! Evento `usuario.desativado` disparado ($canceladasCascata ocorrências liberadas).'
        : 'Usuário reativado com sucesso!';
  }

  // ===========================================================================
  // PREFERÊNCIAS, CACHE E AMBIENTE DE REDE
  // ===========================================================================
  Future<void> alternarNotificacoes(bool valor) async {
    _notificacoesAtivas = valor;
    await _salvarEstadoLocal();
    notifyListeners();
  }

  Future<void> alterarAmbienteBackend(String novaBaseUrl) async {
    api.baseUrl = novaBaseUrl.trim();
    await sincronizarComBackend();
  }

  Future<void> limparCacheTemporario() async {
    _cacheMb = 0.2;
    await _salvarEstadoLocal();
    notifyListeners();
  }

  Future<void> restaurarDadosDemonstracao() async {
    _itens = _seedItens();
    _ocorrencias = _seedOcorrencias();
    _rascunhos = _seedRascunhos();
    _usuariosCadastrados = _seedUsuarios();
    _usuarioAtual = _seedAdminUser();
    _cacheMb = 4.8;
    await _salvarEstadoLocal();
    notifyListeners();
  }

  void _registrarLogGateway(
    String method,
    String path,
    String routeName,
    int status,
  ) {
    final novoLog = GatewayLogModel(
      id: _logsGateway.length + 1,
      method: method,
      path: path,
      routeName: routeName,
      statusCode: status,
      durationMs: 14 + (_logsGateway.length * 3) % 45,
      clientId: _usuarioAtual.id,
      correlationId:
          'cid-${DateTime.now().millisecondsSinceEpoch.toRadixString(16)}',
      timestamp: DateTime.now(),
    );
    _logsGateway.insert(0, novoLog);
  }

  // ===========================================================================
  // DADOS INICIAIS BASEADOS FIELMENTE NOS 5 PROTÓTIPOS + REPOSITÓRIO
  // ===========================================================================
  static UserModel _seedAdminUser() {
    return UserModel(
      id: '550e8400-e29b-41d4-a716-446655440000',
      nome: 'Lucas Menezes',
      email: 'lucas.menezes@udesc.br',
      role: RoleUsuario.ADMIN,
      ativo: true,
      matricula: '2021004921',
      vinculo: 'Servidor CCT',
      campus: 'Joinville',
      criadoEm: DateTime(2026, 2, 10),
    );
  }

  static List<ItemPertence> _seedItens() {
    return [
      ItemPertence(
        id: 1,
        uuid: ItemPertence.idToUuid(1),
        nome: 'Calculadora Científica Casio fx-82MS',
        descricao:
            'Encontrada sobre a bancada lateral do laboratório. Apresenta marcas de uso e adesivo no verso.',
        categoria: 'Eletrônicos & Calculadoras',
        localizacao: 'Bloco A • Sala 204',
        dataRegistro: '2026-11-14',
        status: StatusItem.DISPONIVEL,
        tipoRegistro: TipoRegistroItem.ENCONTREI,
        localCustodia: 'Guardado na Chefia do Bloco A',
        horarioRetirada: 'Retirada disponível das 08h às 21h',
        imageKey: 'calculadora',
      ),
      ItemPertence(
        id: 2,
        uuid: ItemPertence.idToUuid(2),
        nome: 'Garrafa Térmica Azul',
        descricao:
            'Garrafa térmica de inox azul marinho 750ml com tampa rosqueável preta, deixada próxima às cabines de estudo individual.',
        categoria: 'Garrafas & Utensílios',
        localizacao: 'Biblioteca Setorial',
        dataRegistro: '2026-11-13',
        status: StatusItem.RESERVADO,
        tipoRegistro: TipoRegistroItem.ENCONTREI,
        localCustodia: 'Balcão da Biblioteca Setorial',
        horarioRetirada: 'Retirada disponível das 07h30 às 21h30',
        imageKey: 'garrafa',
      ),
      ItemPertence(
        id: 3,
        uuid: ItemPertence.idToUuid(3),
        nome: 'Chaveiro com Chaves e Cordão Azul',
        descricao:
            'Molho com 3 chaves Yale, tag magnética azul de condomínio e fita estampada do centro acadêmico.',
        categoria: 'Chaves & Acessórios',
        localizacao: 'Cantina Central • Balcão',
        dataRegistro: '2026-11-14',
        status: StatusItem.DISPONIVEL,
        tipoRegistro: TipoRegistroItem.ENCONTREI,
        localCustodia: 'Portaria Central do Campus CCT',
        horarioRetirada: 'Retirada disponível das 07h às 22h',
        imageKey: 'chaveiro',
      ),
      ItemPertence(
        id: 4,
        uuid: ItemPertence.idToUuid(4),
        nome: 'Fone de Ouvido JBL Tune 510BT',
        descricao:
            'Headphone Bluetooth JBL preto dobrável. Entregue na secretaria após aula de Cálculo II.',
        categoria: 'Eletrônicos & Calculadoras',
        localizacao: 'Secretaria de Ensino',
        dataRegistro: '2026-11-10',
        status: StatusItem.DEVOLVIDO,
        tipoRegistro: TipoRegistroItem.ENCONTREI,
        localCustodia: 'Secretaria de Ensino de Graduação',
        horarioRetirada: 'Devolvido ao proprietário mediante documento',
        imageKey: 'fone',
      ),
      ItemPertence(
        id: 5,
        uuid: ItemPertence.idToUuid(5),
        nome: 'Mochila Dell Pro 15 Preta',
        descricao:
            'Mochila preta acolchoada para notebook com detalhes refletivos e bolso lateral com estojo cinza.',
        categoria: 'Vestuário & Mochilas',
        localizacao: 'Bloco B • Sala 102 (Auditório)',
        dataRegistro: '2026-11-12',
        status: StatusItem.RESERVADO,
        tipoRegistro: TipoRegistroItem.ENCONTREI,
        localCustodia: 'Portaria do Bloco B',
        horarioRetirada: 'Retirada disponível das 08h às 21h',
        imageKey: 'mochila',
      ),
    ];
  }

  static List<RascunhoItem> _seedRascunhos() {
    return [
      RascunhoItem(
        id: 'draft-1',
        nome: 'Guarda-chuva preto',
        descricao:
            'Guarda-chuva compacto automático cabo emborrachado encontrado no corredor do Bloco I.',
        categoria: 'Vestuário & Mochilas',
        localizacao: 'Bloco I • Hall Térreo',
        dataRegistro: '2026-11-15',
        tipoRegistro: TipoRegistroItem.ENCONTREI,
        imageKey: 'guardachuva',
        criadoHaTexto: 'Salvo há 15 minutos',
        criadoEm: DateTime.now().subtract(const Duration(minutes: 15)),
      ),
      RascunhoItem(
        id: 'draft-2',
        nome: 'Caderno 10 matérias',
        descricao:
            'Caderno universitário espiral capa dura azul com anotações de Sistemas Distribuídos e DevOps.',
        categoria: 'Material Acadêmico / Livros',
        localizacao: 'Bloco F • Lab de Informática 02',
        dataRegistro: '2026-11-14',
        tipoRegistro: TipoRegistroItem.ENCONTREI,
        imageKey: 'caderno',
        criadoHaTexto: 'Salvo ontem, 17:40',
        criadoEm: DateTime.now().subtract(const Duration(hours: 20)),
      ),
    ];
  }

  static List<OcorrenciaModel> _seedOcorrencias() {
    final now = DateTime.now();
    return [
      OcorrenciaModel(
        id: '80920000-e29b-41d4-a716-446655448092',
        codigoCurto: '#OC-8092',
        itemId: ItemPertence.idToUuid(1),
        itemNumericId: 1,
        itemTitulo: 'Calculadora Científica Casio fx-82MS',
        itemTipo: 'Eletrônicos & Calculadoras',
        localizacao: 'Bloco A • Sala 204',
        imageKey: 'calculadora',
        usuarioId: '550e8400-e29b-41d4-a716-446655440000',
        solicitanteNome: 'Lucas Menezes',
        solicitanteCurso: 'Eng. Elétrica',
        justificativa:
            'Esqueci sobre a bancada no laboratório de circuitos. Possui meu nome colado com fita adesiva no verso da tampa.',
        status: StatusOcorrencia.EM_ANALISE,
        codigoVoucher: 'UDESC-CCT-8092',
        criadoEm: now.subtract(const Duration(hours: 3)),
        atualizadoEm: now.subtract(const Duration(hours: 2)),
        historico: [
          OcorrenciaHistoricoModel(
            id: 1,
            de: null,
            para: StatusOcorrencia.AGUARDANDO_RESERVA,
            motivo: 'Abertura de ocorrência (evento ocorrencia.reivindicada)',
            autor: 'Lucas Menezes',
            criadoEm: now.subtract(const Duration(hours: 3)),
          ),
          OcorrenciaHistoricoModel(
            id: 2,
            de: StatusOcorrencia.AGUARDANDO_RESERVA,
            para: StatusOcorrencia.EM_ANALISE,
            motivo: 'Item reservado com sucesso no item-service (item.reservado)',
            autor: 'sistema (RabbitMQ)',
            criadoEm: now.subtract(const Duration(hours: 2, minutes: 58)),
          ),
        ],
      ),
      OcorrenciaModel(
        id: '80410000-e29b-41d4-a716-446655448041',
        codigoCurto: '#OC-8041',
        itemId: ItemPertence.idToUuid(5),
        itemNumericId: 5,
        itemTitulo: 'Mochila Dell Pro 15 Preta',
        itemTipo: 'Vestuário & Mochilas',
        localizacao: 'Bloco B • Sala 102',
        imageKey: 'mochila',
        usuarioId: '550e8400-e29b-41d4-a716-446655440000',
        solicitanteNome: 'Lucas Menezes',
        solicitanteCurso: 'Servidor CCT',
        justificativa:
            'Mochila preta deixada na segunda fileira do auditório após palestra. Contém caderno e carregador USB-C no bolso frontal.',
        status: StatusOcorrencia.APROVADA,
        observacaoAdmin: 'Posse comprovada por foto e descrição dos itens internos.',
        instrucaoColeta:
            'Comparecer à Portaria do Bloco B com documento com foto até 18/11 às 18h.',
        dataAprovacaoTexto: 'Aprovada hoje às 09:15',
        codigoVoucher: 'UDESC-VOUCHER-8041',
        criadoEm: now.subtract(const Duration(days: 1)),
        atualizadoEm: now.subtract(const Duration(hours: 5)),
        historico: [
          OcorrenciaHistoricoModel(
            id: 1,
            de: null,
            para: StatusOcorrencia.AGUARDANDO_RESERVA,
            motivo: 'Abertura de ocorrência',
            autor: 'Lucas Menezes',
            criadoEm: now.subtract(const Duration(days: 1)),
          ),
          OcorrenciaHistoricoModel(
            id: 2,
            de: StatusOcorrencia.AGUARDANDO_RESERVA,
            para: StatusOcorrencia.EM_ANALISE,
            motivo: 'Reserva confirmada pelo item-service',
            autor: 'sistema',
            criadoEm: now.subtract(const Duration(hours: 23)),
          ),
          OcorrenciaHistoricoModel(
            id: 3,
            de: StatusOcorrencia.EM_ANALISE,
            para: StatusOcorrencia.APROVADA,
            motivo: 'Aprovada pelo administrador da Portaria Bloco B',
            autor: 'admin@achados.local',
            criadoEm: now.subtract(const Duration(hours: 5)),
          ),
        ],
      ),
      // 4 Ocorrências concluídas para corresponder ao contador "Concluídas (4)" do Protótipo 4
      OcorrenciaModel(
        id: '79800000-e29b-41d4-a716-446655447980',
        codigoCurto: '#OC-7980',
        itemId: ItemPertence.idToUuid(4),
        itemNumericId: 4,
        itemTitulo: 'Fone de Ouvido JBL Tune 510BT',
        itemTipo: 'Eletrônicos & Calculadoras',
        localizacao: 'Secretaria de Ensino',
        imageKey: 'fone',
        usuarioId: '550e8400-e29b-41d4-a716-446655440000',
        solicitanteNome: 'Lucas Menezes',
        solicitanteCurso: 'Eng. Elétrica',
        justificativa:
            'Fone pareado no meu celular com número de série final 4829 e almofada direita com pequeno desgaste.',
        status: StatusOcorrencia.DEVOLVIDA,
        observacaoAdmin: 'Devolução presencial confirmada na Secretaria.',
        dataAprovacaoTexto: 'Entregue em 10/11 às 14:20',
        codigoVoucher: 'UDESC-VOUCHER-7980',
        criadoEm: now.subtract(const Duration(days: 5)),
        atualizadoEm: now.subtract(const Duration(days: 4)),
        historico: [
          OcorrenciaHistoricoModel(
            id: 1,
            de: StatusOcorrencia.APROVADA,
            para: StatusOcorrencia.DEVOLVIDA,
            motivo: 'Devolução confirmada (evento ocorrencia.devolucao-confirmada)',
            autor: 'admin@achados.local',
            criadoEm: now.subtract(const Duration(days: 4)),
          ),
        ],
      ),
      OcorrenciaModel(
        id: '79120000-e29b-41d4-a716-446655447912',
        codigoCurto: '#OC-7912',
        itemId: '00000000-0000-4000-8000-000000000091',
        itemTitulo: 'Óculos de Grau Armação Tartaruga',
        itemTipo: 'Chaves & Acessórios',
        localizacao: 'Bloco C • Sala 105',
        imageKey: 'oculos',
        usuarioId: '550e8400-e29b-41d4-a716-446655440000',
        justificativa:
            'Estojo marrom rígido com flanela azul da ótica, esquecido na carteira próxima à janela.',
        status: StatusOcorrencia.DEVOLVIDA,
        observacaoAdmin: 'Entregue ao aluno mediante documento.',
        dataAprovacaoTexto: 'Entregue em 05/11',
        codigoVoucher: 'UDESC-VOUCHER-7912',
        criadoEm: now.subtract(const Duration(days: 10)),
        atualizadoEm: now.subtract(const Duration(days: 9)),
      ),
      OcorrenciaModel(
        id: '78500000-e29b-41d4-a716-446655447850',
        codigoCurto: '#OC-7850',
        itemId: '00000000-0000-4000-8000-000000000092',
        itemTitulo: 'Carteirinha Estudantil UDESC',
        itemTipo: 'Documentos & Carteirinhas',
        localizacao: 'Restaurante Universitário',
        imageKey: 'documento',
        usuarioId: '550e8400-e29b-41d4-a716-446655440000',
        justificativa:
            'Documento estudantil em porta-crachá transparente perdido no horário de almoço.',
        status: StatusOcorrencia.DEVOLVIDA,
        observacaoAdmin: 'Titularidade validada presencialmente.',
        dataAprovacaoTexto: 'Entregue em 01/11',
        codigoVoucher: 'UDESC-VOUCHER-7850',
        criadoEm: now.subtract(const Duration(days: 14)),
        atualizadoEm: now.subtract(const Duration(days: 13)),
      ),
      OcorrenciaModel(
        id: '78040000-e29b-41d4-a716-446655447804',
        codigoCurto: '#OC-7804',
        itemId: ItemPertence.idToUuid(2),
        itemNumericId: 2,
        itemTitulo: 'Garrafa Térmica Azul (500ml)',
        itemTipo: 'Garrafas & Utensílios',
        localizacao: 'Biblioteca Setorial',
        imageKey: 'garrafa',
        usuarioId: '550e8400-e29b-41d4-a716-446655440000',
        justificativa:
            'Solicitação aberta por engano; verifiquei que a minha garrafa é de 500ml e esta é de 750ml.',
        status: StatusOcorrencia.CANCELADA,
        motivoFinal: 'Cancelada pelo usuário após conferência da capacidade.',
        codigoVoucher: 'UDESC-VOUCHER-7804',
        criadoEm: now.subtract(const Duration(days: 16)),
        atualizadoEm: now.subtract(const Duration(days: 16)),
      ),
    ];
  }

  static List<UserModel> _seedUsuarios() {
    return [
      _seedAdminUser(),
      UserModel(
        id: '00000000-0000-4000-8000-000000000001',
        nome: 'Administrador Geral (Seed)',
        email: 'admin@achados.local',
        role: RoleUsuario.ADMIN,
        ativo: true,
        matricula: 'ADM-0001',
        vinculo: 'Coordenação de Patrimônio',
        campus: 'Joinville',
        criadoEm: DateTime(2026, 1, 15),
      ),
      UserModel(
        id: '00000000-0000-4000-8000-000000000002',
        nome: 'Mariana Costa',
        email: 'mariana.costa@edu.udesc.br',
        role: RoleUsuario.USER,
        ativo: true,
        matricula: '2023104812',
        vinculo: 'Ciência da Computação',
        campus: 'Joinville',
        criadoEm: DateTime(2026, 3, 20),
      ),
      UserModel(
        id: '00000000-0000-4000-8000-000000000003',
        nome: 'Rafael Oliveira',
        email: 'rafael.oliveira@edu.udesc.br',
        role: RoleUsuario.USER,
        ativo: true,
        matricula: '2022201950',
        vinculo: 'Engenharia Mecânica',
        campus: 'Joinville',
        criadoEm: DateTime(2026, 4, 5),
      ),
    ];
  }

  static List<GatewayRouteModel> _seedGatewayRoutes() {
    return const [
      GatewayRouteModel(
        id: 1,
        name: 'auth',
        pathPrefix: '/api/auth',
        targetUrl: 'http://auth-service:8081',
        stripPrefix: false,
        requiresAuth: false,
        rateLimitPerMinute: 60,
        enabled: true,
      ),
      GatewayRouteModel(
        id: 2,
        name: 'ocorrencias',
        pathPrefix: '/api/ocorrencias',
        targetUrl: 'http://ocorrencia-service:8082',
        stripPrefix: false,
        requiresAuth: true,
        rateLimitPerMinute: 60,
        enabled: true,
      ),
      GatewayRouteModel(
        id: 3,
        name: 'itens',
        pathPrefix: '/api/itens',
        targetUrl: 'http://item-service:8081',
        stripPrefix: false,
        requiresAuth: true,
        rateLimitPerMinute: 60,
        enabled: true,
      ),
    ];
  }

  static List<GatewayLogModel> _seedGatewayLogs() {
    final now = DateTime.now();
    return [
      GatewayLogModel(
        id: 1,
        method: 'GET',
        path: '/api/itens',
        routeName: 'itens',
        statusCode: 200,
        durationMs: 18,
        clientId: '550e8400-e29b-41d4-a716-446655440000',
        correlationId: 'cid-98a1f02b',
        timestamp: now.subtract(const Duration(minutes: 2)),
      ),
      GatewayLogModel(
        id: 2,
        method: 'GET',
        path: '/api/ocorrencias/meus',
        routeName: 'ocorrencias',
        statusCode: 200,
        durationMs: 24,
        clientId: '550e8400-e29b-41d4-a716-446655440000',
        correlationId: 'cid-77c4d19e',
        timestamp: now.subtract(const Duration(minutes: 5)),
      ),
      GatewayLogModel(
        id: 3,
        method: 'POST',
        path: '/api/auth/login',
        routeName: 'auth',
        statusCode: 200,
        durationMs: 41,
        clientId: '127.0.0.1',
        correlationId: 'cid-31e9b004',
        timestamp: now.subtract(const Duration(minutes: 12)),
      ),
    ];
  }
}
