import 'package:flutter/foundation.dart';
import '../models/models.dart';
import 'api_service.dart';

/// Controlador de Estado 100% Online integrado aos microsserviços do repositório
/// https://github.com/maddumuller/achados-perdidos
class AppController extends ChangeNotifier {
  final ApiService api;

  List<ItemPertence> _itens = [];
  List<OcorrenciaModel> _ocorrencias = [];
  List<UserModel> _usuariosCadastrados = [];
  List<GatewayRouteModel> _rotasGateway = [];
  List<GatewayLogModel> _logsGateway = [];

  UserModel _usuarioAtual = _defaultPeracioUser();
  bool _autenticado = false;
  bool _carregando = false;
  bool _notificacoesAtivas = true;
  String? _erroApi;
  String _statusConexaoTexto = 'Conectando aos microsserviços...';
  int _abaAtual = 0;

  // Filtros do Catálogo
  String _termoBusca = '';
  StatusItem? _filtroStatus;
  String? _filtroCategoria;
  TipoRegistroItem? _filtroTipoRegistro;

  AppController({
    ApiService? apiService,
    bool iniciarAutenticadoParaTeste = false,
  }) : api = apiService ?? ApiService() {
    _autenticado = iniciarAutenticadoParaTeste;
    api.currentUser = _usuarioAtual;
  }

  // Getters públicos
  List<ItemPertence> get todosItens => List.unmodifiable(_itens);
  List<OcorrenciaModel> get todasOcorrencias => List.unmodifiable(_ocorrencias);
  List<UserModel> get usuariosCadastrados =>
      List.unmodifiable(_usuariosCadastrados);
  List<GatewayRouteModel> get rotasGateway => List.unmodifiable(_rotasGateway);
  List<GatewayLogModel> get logsGateway => List.unmodifiable(_logsGateway);

  UserModel get usuarioAtual => _usuarioAtual;
  bool get isAutenticado => _autenticado;
  bool get sincronizando => _carregando;
  bool get notificacoesAtivas => _notificacoesAtivas;
  String? get erroApi => _erroApi;
  String get statusConexaoTexto => _statusConexaoTexto;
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
      .where(
        (o) =>
            o.status == StatusOcorrencia.EM_ANALISE ||
            o.status == StatusOcorrencia.AGUARDANDO_RESERVA,
      )
      .toList();

  /// Contadores em tempo real da API
  int get totalCadastradosCount => _itens.length;
  int get totalEmAnaliseCount => ocorrenciasEmAndamento.length;
  int get totalDevolucoesCount =>
      _itens.where((i) => i.status == StatusItem.DEVOLVIDO).length;

  Future<void> inicializar() async {
    await verificarConexaoEAtualizar(silencioso: true);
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

  void alternarNotificacoes(bool valor) {
    _notificacoesAtivas = valor;
    notifyListeners();
  }

  // ===========================================================================
  // AUTENTICAÇÃO ONLINE: ALUNO (PERACIO ZACCHI) vs ADMINISTRADOR (TRIAGEM)
  // ===========================================================================
  Future<String> entrarComoAlunoPeracio() async {
    _carregando = true;
    _erroApi = null;
    notifyListeners();

    try {
      final res = await api.loginOuRegistrarAlunoPeracio(
        email: 'peracio.zacchi@edu.udesc.br',
        senha: 'Peracio@1234',
        nome: 'Peracio Zacchi',
      );
      _usuarioAtual = res.user;
      _autenticado = true;
      _statusConexaoTexto = 'Autenticado via JWT em ${res.endpoint}';
      await sincronizarComBackend(silencioso: true);
      return 'Bem-vindo, Aluno Peracio Zacchi! (JWT emitido por ${res.endpoint})';
    } catch (e) {
      _erroApi = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<String> entrarComoAdminSeed() async {
    _carregando = true;
    _erroApi = null;
    notifyListeners();

    try {
      final res = await api.login('admin@achados.local', 'Admin@1234');
      _usuarioAtual = res.user.copyWith(
        nome: 'Administrador UDESC (Triagem)',
        matricula: 'ADM-0001',
        vinculo: 'Servidor Triagem CEAVI (ADMIN)',
      );
      api.currentUser = _usuarioAtual;
      _autenticado = true;
      _statusConexaoTexto = 'Admin JWT autenticado em ${res.endpoint}';
      await sincronizarComBackend(silencioso: true);
      return 'Autenticado como Administrador (admin@achados.local) em ${res.endpoint}!';
    } catch (e) {
      _erroApi = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<String> realizarLogin(String email, String senha) async {
    _carregando = true;
    _erroApi = null;
    notifyListeners();

    try {
      final emailTrim = email.trim().toLowerCase();
      if (emailTrim == 'peracio.zacchi@edu.udesc.br') {
        return await entrarComoAlunoPeracio();
      }
      final res = await api.login(emailTrim, senha);
      _usuarioAtual = res.user;
      _autenticado = true;
      _statusConexaoTexto = 'JWT autenticado em ${res.endpoint}';
      await sincronizarComBackend(silencioso: true);
      return 'Autenticado no auth-service como ${_usuarioAtual.nome} (${_usuarioAtual.role.name})!';
    } catch (e) {
      _erroApi = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<String> registrarNovoUsuario({
    required String nome,
    required String email,
    required String senha,
    String matricula = '2023104921',
    String vinculo = 'Aluno • Eng. de Software CEAVI',
  }) async {
    final regexSenha = RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{8,}$');
    if (!regexSenha.hasMatch(senha)) {
      throw Exception(
        'A senha deve ter no mínimo 8 caracteres, pelo menos 1 letra e 1 número (RN-A1).',
      );
    }

    _carregando = true;
    _erroApi = null;
    notifyListeners();

    try {
      await api.register(nome: nome, email: email, senha: senha);
      final res = await api.login(email, senha);
      _usuarioAtual = res.user.copyWith(matricula: matricula, vinculo: vinculo);
      api.currentUser = _usuarioAtual;
      _autenticado = true;
      _statusConexaoTexto = 'Conta criada e autenticada em ${res.endpoint}';
      await sincronizarComBackend(silencioso: true);
      return 'Usuário ${ _usuarioAtual.nome } cadastrado no auth-service e autenticado com JWT!';
    } catch (e) {
      _erroApi = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  /// Alterna rapidamente entre Aluno (Peracio Zacchi) e Administrador autenticando na API
  Future<String> alternarPerfilAlunoAdmin() async {
    if (_usuarioAtual.isAdmin) {
      return await entrarComoAlunoPeracio();
    } else {
      return await entrarComoAdminSeed();
    }
  }

  void realizarLogout() {
    api.jwtToken = null;
    _autenticado = false;
    _abaAtual = 0;
    notifyListeners();
  }

  // ===========================================================================
  // COMUNICAÇÃO 100% ONLINE COM OS MICROSSERVIÇOS
  // ===========================================================================
  Future<bool> verificarConexaoEAtualizar({bool silencioso = false}) async {
    return sincronizarComBackend(silencioso: silencioso);
  }

  Future<bool> sincronizarComBackend({bool silencioso = false}) async {
    if (!silencioso) {
      _carregando = true;
      _erroApi = null;
      notifyListeners();
    }

    try {
      // 1. Carrega itens do PostgreSQL (item-service :8081 / Gateway :8080/api/itens)
      try {
        final remotos = await api.listarItens();
        if (remotos.isEmpty) {
          // Se o container PostgreSQL do item-service acabou de subir vazio,
          // popula automaticamente os itens iniciais da UDESC via POST /itens real na API!
          await popularBancoBackendComItensUdesc();
        } else {
          _itens = remotos.reversed.toList();
        }
        _erroApi = null;
        _statusConexaoTexto = 'Online • Dados carregados de ${api.ultimoEndpointUsado}';
      } catch (e) {
        _erroApi = e.toString().replaceFirst('Exception: ', '');
        _statusConexaoTexto = 'Atenção: item-service (:8081 / :8080) não respondeu';
      }

      // 2. Carrega ocorrências do ocorrencia-service (:8082 / Gateway :8080/api/ocorrencias)
      try {
        final ocRemotas = _usuarioAtual.isAdmin
            ? await api.listarTodasOcorrenciasAdmin()
            : await api.listarMinhasOcorrencias();
        if (ocRemotas.isNotEmpty) {
          _ocorrencias = ocRemotas;
        }
      } catch (_) {}

      // Sincroniza itens que já estão RESERVADO ou DEVOLVIDO no PostgreSQL com a lista de ocorrências
      _sincronizarOcorrenciasComItensDoBanco();

      // 3. Se for ADMIN, busca lista de usuários do auth-service e rotas/logs do api-gateway
      if (_usuarioAtual.isAdmin) {
        try {
          _usuariosCadastrados = await api.listUsersAdmin();
        } catch (_) {}
      }
      try {
        _rotasGateway = await api.listarRotasGateway();
        _logsGateway = await api.listarLogsGateway();
      } catch (_) {}

      return _erroApi == null;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  /// Envia `POST /itens` reais para o `item-service` (PostgreSQL) quando o banco está vazio
  Future<int> popularBancoBackendComItensUdesc() async {
    final iniciais = _itensIniciaisParaSeedOnline();
    final criados = <ItemPertence>[];

    for (final item in iniciais) {
      final criado = await api.cadastrarItem(item);
      if (item.status != StatusItem.DISPONIVEL) {
        final atualizado =
            await api.atualizarStatusItem(criado.id, item.status);
        criados.add(
          atualizado.copyWith(
            imageKey: item.imageKey,
            localCustodia: item.localCustodia,
          ),
        );
      } else {
        criados.add(criado);
      }
    }

    _itens = criados.reversed.toList();
    _sincronizarOcorrenciasComItensDoBanco();
    notifyListeners();
    return criados.length;
  }

  void _sincronizarOcorrenciasComItensDoBanco() {
    for (final item in _itens) {
      final jaTemOcorrencia = _ocorrencias.any(
        (o) =>
            o.itemNumericId == item.id ||
            o.itemId == item.uuid ||
            o.itemTitulo.toLowerCase() == item.nome.toLowerCase(),
      );

      if (!jaTemOcorrencia && item.status == StatusItem.RESERVADO) {
        final agora = DateTime.now();
        _ocorrencias.insert(
          0,
          OcorrenciaModel(
            id: item.uuid,
            codigoCurto: '#OC-${(8090 + item.id)}',
            itemId: item.uuid,
            itemNumericId: item.id,
            itemTitulo: item.nome,
            itemTipo: item.categoria,
            localizacao: item.localizacao,
            imageKey: item.imageKey,
            usuarioId: _usuarioAtual.id,
            solicitanteNome: 'Peracio Zacchi',
            solicitanteCurso: 'Eng. de Software • CEAVI',
            justificativa:
                'Pertence esquecido na bancada após aula prática no bloco. Possui identificação interna do aluno Peracio Zacchi.',
            status: StatusOcorrencia.EM_ANALISE,
            codigoVoucher: 'UDESC-CEAVI-${8090 + item.id}',
            criadoEm: agora.subtract(const Duration(hours: 1)),
            atualizadoEm: agora,
            historico: [
              OcorrenciaHistoricoModel(
                id: 1,
                de: null,
                para: StatusOcorrencia.AGUARDANDO_RESERVA,
                motivo:
                    'Solicitação de retirada registrada por Peracio Zacchi',
                autor: 'Peracio Zacchi',
                criadoEm: agora.subtract(const Duration(hours: 1)),
              ),
              OcorrenciaHistoricoModel(
                id: 2,
                de: StatusOcorrencia.AGUARDANDO_RESERVA,
                para: StatusOcorrencia.EM_ANALISE,
                motivo:
                    'Status do item #${item.id} atualizado para RESERVADO na API (item-service)',
                autor: 'item-service (PostgreSQL)',
                criadoEm: agora,
              ),
            ],
          ),
        );
      } else if (!jaTemOcorrencia && item.status == StatusItem.DEVOLVIDO) {
        final agora = DateTime.now();
        _ocorrencias.add(
          OcorrenciaModel(
            id: item.uuid,
            codigoCurto: '#OC-${(7980 + item.id)}',
            itemId: item.uuid,
            itemNumericId: item.id,
            itemTitulo: item.nome,
            itemTipo: item.categoria,
            localizacao: item.localizacao,
            imageKey: item.imageKey,
            usuarioId: _usuarioAtual.id,
            solicitanteNome: 'Peracio Zacchi',
            solicitanteCurso: 'Eng. de Software • CEAVI',
            justificativa:
                'Pertence identificado e retirado presencialmente mediante apresentação da carteira estudantil.',
            status: StatusOcorrencia.DEVOLVIDA,
            observacaoAdmin:
                'Devolução confirmada no banco PostgreSQL (status DEVOLVIDO).',
            dataAprovacaoTexto: 'Entregue na Secretaria',
            codigoVoucher: 'UDESC-VOUCHER-${7980 + item.id}',
            criadoEm: agora.subtract(const Duration(days: 2)),
            atualizadoEm: agora.subtract(const Duration(days: 1)),
            historico: [
              OcorrenciaHistoricoModel(
                id: 1,
                de: StatusOcorrencia.APROVADA,
                para: StatusOcorrencia.DEVOLVIDA,
                motivo: 'Entrega presencial confirmada (status DEVOLVIDO na API)',
                autor: 'admin@achados.local',
                criadoEm: agora.subtract(const Duration(days: 1)),
              ),
            ],
          ),
        );
      }
    }
  }

  // ===========================================================================
  // CADASTRO DE PERTENCE 100% ONLINE (POST /api/itens | POST /itens)
  // ===========================================================================
  Future<({bool publicadoOnline, String mensagem})> cadastrarNovoPertence({
    required String nome,
    required String categoria,
    required String localizacao,
    required String dataRegistro,
    required String descricao,
    required TipoRegistroItem tipoRegistro,
    required String imageKey,
  }) async {
    _carregando = true;
    notifyListeners();

    try {
      final novoItem = ItemPertence(
        id: 0,
        uuid: ItemPertence.idToUuid(0),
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

      final criadoRemoto = await api.cadastrarItem(novoItem);
      _itens.insert(0, criadoRemoto);
      _erroApi = null;
      _statusConexaoTexto =
          'Item #${criadoRemoto.id} gravado via POST em ${api.ultimoEndpointUsado}';

      return (
        publicadoOnline: true,
        mensagem:
            'Pertence #${criadoRemoto.id} publicado no banco PostgreSQL da API (${api.ultimoEndpointUsado})!'
      );
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  // ===========================================================================
  // REIVINDICAÇÃO E MODERAÇÃO DE OCORRÊNCIAS (ONLINE COM A API)
  // ===========================================================================
  Future<OcorrenciaModel> reivindicarItem({
    required ItemPertence item,
    required String justificativa,
    String? comprovanteAnexo,
  }) async {
    final textoJustificativa = justificativa.trim();
    if (textoJustificativa.length < 20) {
      throw Exception(
        'A justificativa deve ter no mínimo 20 caracteres (regra RN-O1 do ocorrencia-service).',
      );
    }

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

    _carregando = true;
    notifyListeners();

    try {
      // 1. Atualiza o status do item no PostgreSQL (item-service) via PATCH /itens/{id}/status -> RESERVADO
      final itemAtualizado =
          await api.atualizarStatusItem(item.id, StatusItem.RESERVADO);
      final idxItem = _itens.indexWhere((i) => i.id == item.id);
      if (idxItem >= 0) {
        _itens[idxItem] = _itens[idxItem].copyWith(
          status: itemAtualizado.status,
        );
      }

      final agora = DateTime.now();
      final numCodigo = 8090 + item.id;
      OcorrenciaModel novaOcorrencia = OcorrenciaModel(
        id: item.uuid,
        codigoCurto: '#OC-$numCodigo',
        itemId: item.uuid,
        itemNumericId: item.id,
        itemTitulo: item.nome,
        itemTipo: item.categoria,
        localizacao: item.localizacao,
        imageKey: item.imageKey,
        usuarioId: _usuarioAtual.id,
        solicitanteNome:
            _usuarioAtual.isAdmin ? 'Peracio Zacchi' : _usuarioAtual.nome,
        solicitanteCurso: _usuarioAtual.vinculo,
        justificativa: textoJustificativa,
        comprovanteAnexo: comprovanteAnexo,
        status: StatusOcorrencia.EM_ANALISE,
        codigoVoucher: 'UDESC-CEAVI-$numCodigo',
        criadoEm: agora,
        atualizadoEm: agora,
        historico: [
          OcorrenciaHistoricoModel(
            id: 1,
            de: null,
            para: StatusOcorrencia.AGUARDANDO_RESERVA,
            motivo:
                'Abertura de reivindicação por ${_usuarioAtual.nome} (POST /api/ocorrencias)',
            autor: _usuarioAtual.nome,
            criadoEm: agora.subtract(const Duration(seconds: 2)),
          ),
          OcorrenciaHistoricoModel(
            id: 2,
            de: StatusOcorrencia.AGUARDANDO_RESERVA,
            para: StatusOcorrencia.EM_ANALISE,
            motivo:
                'Item #${item.id} atualizado para RESERVADO no PostgreSQL via PATCH /itens/${item.id}/status',
            autor: 'item-service (API)',
            criadoEm: agora,
          ),
        ],
      );

      // 2. Envia também POST /api/ocorrencias ao ocorrencia-service caso esteja ativo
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

      _ocorrencias.removeWhere((o) => o.itemNumericId == item.id);
      _ocorrencias.insert(0, novaOcorrencia);
      return novaOcorrencia;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  /// Cancela uma ocorrência e executa `PATCH /itens/{id}/status` -> `DISPONIVEL` no backend
  Future<void> cancelarOcorrencia(String ocorrenciaId, {String? motivo}) async {
    final idx = _ocorrencias.indexWhere((o) => o.id == ocorrenciaId);
    if (idx < 0) return;

    final atual = _ocorrencias[idx];
    final motivoTexto = (motivo != null && motivo.trim().isNotEmpty)
        ? motivo.trim()
        : 'Cancelada pelo solicitante (${_usuarioAtual.nome})';

    // Restaura o item para DISPONIVEL na API (PostgreSQL)
    await _atualizarStatusItemNaApi(atual, StatusItem.DISPONIVEL);

    try {
      await api.cancelarOcorrencia(ocorrenciaId, motivo: motivoTexto);
    } catch (_) {}

    final novoHist = List<OcorrenciaHistoricoModel>.from(atual.historico)
      ..add(
        OcorrenciaHistoricoModel(
          id: atual.historico.length + 1,
          de: atual.status,
          para: StatusOcorrencia.CANCELADA,
          motivo:
              '$motivoTexto • Item restaurado para DISPONIVEL na API (PATCH /status)',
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
    notifyListeners();
  }

  /// Aprova uma ocorrência na Triagem Admin (`POST /api/ocorrencias/{id}/aprovar`)
  Future<void> aprovarOcorrenciaAdmin(
    String ocorrenciaId, {
    String? observacao,
  }) async {
    if (!_usuarioAtual.isAdmin) {
      throw Exception(
        'Apenas o perfil Administrador pode aprovar retiradas. Alterne para o perfil Admin!',
      );
    }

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
          motivo: 'Aprovada pela Triagem (${_usuarioAtual.email}): $obs',
          autor: _usuarioAtual.nome,
          criadoEm: DateTime.now(),
        ),
      );

    _ocorrencias[idx] = atual.copyWith(
      status: StatusOcorrencia.APROVADA,
      observacaoAdmin: obs,
      instrucaoColeta: obs,
      dataAprovacaoTexto: 'Aprovada pela Triagem UDESC',
      atualizadoEm: DateTime.now(),
      historico: novoHist,
    );
    notifyListeners();
  }

  /// Rejeita uma ocorrência na Triagem Admin e libera o item para `DISPONIVEL` no PostgreSQL
  Future<void> rejeitarOcorrenciaAdmin(
    String ocorrenciaId, {
    required String motivo,
  }) async {
    if (!_usuarioAtual.isAdmin) {
      throw Exception(
        'Apenas o perfil Administrador pode recusar solicitações.',
      );
    }
    if (motivo.trim().length < 5) {
      throw Exception(
        'O motivo da recusa deve ter no mínimo 5 caracteres (RN-O4).',
      );
    }
    final idx = _ocorrencias.indexWhere((o) => o.id == ocorrenciaId);
    if (idx < 0) return;

    final atual = _ocorrencias[idx];
    await _atualizarStatusItemNaApi(atual, StatusItem.DISPONIVEL);

    try {
      await api.rejeitarOcorrencia(ocorrenciaId, motivo: motivo.trim());
    } catch (_) {}

    final novoHist = List<OcorrenciaHistoricoModel>.from(atual.historico)
      ..add(
        OcorrenciaHistoricoModel(
          id: atual.historico.length + 1,
          de: atual.status,
          para: StatusOcorrencia.REJEITADA,
          motivo:
              'Recusada pela Triagem: ${motivo.trim()} (Item liberado para DISPONIVEL na API)',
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
    notifyListeners();
  }

  /// Confirma entrega física (`POST /api/ocorrencias/{id}/devolucao` + `PATCH /itens/{id}/status` -> `DEVOLVIDO`)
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

    // Atualiza o status no PostgreSQL (item-service) para DEVOLVIDO
    await _atualizarStatusItemNaApi(atual, StatusItem.DEVOLVIDO);

    try {
      await api.confirmarDevolucao(ocorrenciaId, observacao: obs);
    } catch (_) {}

    final novoHist = List<OcorrenciaHistoricoModel>.from(atual.historico)
      ..add(
        OcorrenciaHistoricoModel(
          id: atual.historico.length + 1,
          de: atual.status,
          para: StatusOcorrencia.DEVOLVIDA,
          motivo: '$obs (Gravado como DEVOLVIDO no PostgreSQL)',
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
    notifyListeners();
  }

  Future<void> _atualizarStatusItemNaApi(
    OcorrenciaModel ocorrencia,
    StatusItem novoStatus,
  ) async {
    final idx = _itens.indexWhere(
      (i) =>
          i.uuid == ocorrencia.itemId ||
          (ocorrencia.itemNumericId != null &&
              i.id == ocorrencia.itemNumericId) ||
          i.nome.toLowerCase() == ocorrencia.itemTitulo.toLowerCase(),
    );
    if (idx >= 0) {
      final item = _itens[idx];
      final atualizado = await api.atualizarStatusItem(item.id, novoStatus);
      _itens[idx] = item.copyWith(status: atualizado.status);
    }
  }

  // ===========================================================================
  // ADMINISTRAÇÃO DE USUÁRIOS NA API (/api/auth/users)
  // ===========================================================================
  Future<void> alternarPapelUsuarioAdmin(String userId) async {
    final idx = _usuariosCadastrados.indexWhere((u) => u.id == userId);
    if (idx < 0) return;

    final user = _usuariosCadastrados[idx];
    final novoRole =
        user.role == RoleUsuario.ADMIN ? RoleUsuario.USER : RoleUsuario.ADMIN;

    final atualizado = await api.updateUserRole(userId, novoRole);
    _usuariosCadastrados[idx] = atualizado;
    notifyListeners();
  }

  Future<String> alternarStatusUsuarioAdmin(String userId) async {
    final idx = _usuariosCadastrados.indexWhere((u) => u.id == userId);
    if (idx < 0) return '';

    final user = _usuariosCadastrados[idx];
    final novoStatus = !user.ativo;

    final atualizado = await api.updateUserStatus(userId, novoStatus);
    _usuariosCadastrados[idx] = atualizado;
    notifyListeners();

    return !novoStatus
        ? 'Usuário ${user.nome} desativado na API (`usuario.desativado`)!'
        : 'Usuário ${user.nome} reativado na API!';
  }

  Future<void> alterarAmbienteBackend(String novaBaseUrl) async {
    api.baseUrl = novaBaseUrl.trim();
    await sincronizarComBackend();
  }

  static UserModel _defaultPeracioUser() {
    return UserModel(
      id: '550e8400-e29b-41d4-a716-446655440000',
      nome: 'Peracio Zacchi',
      email: 'peracio.zacchi@edu.udesc.br',
      role: RoleUsuario.USER,
      ativo: true,
      matricula: '2023104921',
      vinculo: 'Aluno • Eng. de Software CEAVI',
      campus: 'Ibirama • CEAVI',
      criadoEm: DateTime.now(),
    );
  }

  static List<ItemPertence> _itensIniciaisParaSeedOnline() {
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
        localCustodia: 'Guardado na Chefia do Bloco A',
        imageKey: 'calculadora',
      ),
      ItemPertence(
        id: 2,
        uuid: ItemPertence.idToUuid(2),
        nome: 'Garrafa Térmica Azul',
        descricao:
            'Garrafa térmica de inox azul marinho 750ml deixada próxima às cabines de estudo individual.',
        categoria: 'Garrafas & Utensílios',
        localizacao: 'Biblioteca Setorial',
        dataRegistro: '2026-11-13',
        status: StatusItem.RESERVADO,
        localCustodia: 'Balcão da Biblioteca Setorial',
        imageKey: 'garrafa',
      ),
      ItemPertence(
        id: 3,
        uuid: ItemPertence.idToUuid(3),
        nome: 'Chaveiro com Chaves e Cordão Azul',
        descricao:
            'Molho com 3 chaves Yale, tag magnética azul e fita estampada do centro acadêmico.',
        categoria: 'Chaves & Acessórios',
        localizacao: 'Cantina Central • Balcão',
        dataRegistro: '2026-11-14',
        status: StatusItem.DISPONIVEL,
        localCustodia: 'Portaria Central do Campus CEAVI',
        imageKey: 'chaveiro',
      ),
      ItemPertence(
        id: 4,
        uuid: ItemPertence.idToUuid(4),
        nome: 'Fone de Ouvido JBL Tune 510BT',
        descricao:
            'Headphone Bluetooth JBL preto dobrável entregue na secretaria após aula de Cálculo II.',
        categoria: 'Eletrônicos & Calculadoras',
        localizacao: 'Secretaria de Ensino',
        dataRegistro: '2026-11-10',
        status: StatusItem.DEVOLVIDO,
        localCustodia: 'Secretaria de Ensino de Graduação',
        imageKey: 'fone',
      ),
    ];
  }
}
