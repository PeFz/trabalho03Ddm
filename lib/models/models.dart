// ignore_for_file: constant_identifier_names

/// Status do Item conforme `br.edu.udesc.item.model.StatusItem` no item-service
enum StatusItem {
  DISPONIVEL,
  RESERVADO,
  DEVOLVIDO;

  String get label {
    switch (this) {
      case StatusItem.DISPONIVEL:
        return 'Disponível';
      case StatusItem.RESERVADO:
        return 'Reservado';
      case StatusItem.DEVOLVIDO:
        return 'Devolvido';
    }
  }

  static StatusItem fromString(String? value) {
    switch (value?.toUpperCase()) {
      case 'RESERVADO':
        return StatusItem.RESERVADO;
      case 'DEVOLVIDO':
        return StatusItem.DEVOLVIDO;
      case 'ABERTO':
      case 'DISPONIVEL':
      default:
        return StatusItem.DISPONIVEL;
    }
  }
}

/// Tipo de registro no formulário de cadastro (Encontrei vs Perdi)
enum TipoRegistroItem {
  ENCONTREI,
  PERDI;

  String get label =>
      this == TipoRegistroItem.ENCONTREI ? 'Encontrei' : 'Perdi';
}

/// Modelo de Pertence integrado com `br.edu.udesc.item.model.Item` (item-service)
class ItemPertence {
  final int id;
  final String uuid; // Mapeamento determinístico para o ocorrencia-service (UUID)
  final String nome;
  final String descricao;
  final String categoria;
  final String localizacao;
  final String dataRegistro; // YYYY-MM-DD (LocalDate do backend)
  final StatusItem status;
  final TipoRegistroItem tipoRegistro;
  final String localCustodia;
  final String horarioRetirada;
  final String imageKey;
  final String? usuarioId;

  const ItemPertence({
    required this.id,
    required this.uuid,
    required this.nome,
    required this.descricao,
    required this.categoria,
    required this.localizacao,
    required this.dataRegistro,
    required this.status,
    this.tipoRegistro = TipoRegistroItem.ENCONTREI,
    this.localCustodia = 'Guardado na Chefia do Bloco A',
    this.horarioRetirada = 'Retirada disponível das 08h às 21h',
    this.imageKey = 'calculadora',
    this.usuarioId,
  });

  /// Converte ID numérico do `item-service` em UUID determinístico para o `ocorrencia-service`
  static String idToUuid(int id) {
    final hex = id.toRadixString(16).padLeft(12, '0');
    return '00000000-0000-4000-8000-$hex';
  }

  ItemPertence copyWith({
    int? id,
    String? uuid,
    String? nome,
    String? descricao,
    String? categoria,
    String? localizacao,
    String? dataRegistro,
    StatusItem? status,
    TipoRegistroItem? tipoRegistro,
    String? localCustodia,
    String? horarioRetirada,
    String? imageKey,
    String? usuarioId,
  }) {
    return ItemPertence(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      nome: nome ?? this.nome,
      descricao: descricao ?? this.descricao,
      categoria: categoria ?? this.categoria,
      localizacao: localizacao ?? this.localizacao,
      dataRegistro: dataRegistro ?? this.dataRegistro,
      status: status ?? this.status,
      tipoRegistro: tipoRegistro ?? this.tipoRegistro,
      localCustodia: localCustodia ?? this.localCustodia,
      horarioRetirada: horarioRetirada ?? this.horarioRetirada,
      imageKey: imageKey ?? this.imageKey,
      usuarioId: usuarioId ?? this.usuarioId,
    );
  }

  /// Payload enviado para `POST /api/itens` ou `POST /itens` no `item-service`
  Map<String, dynamic> toBackendJson() {
    return {
      'nome': nome,
      'descricao': descricao,
      'categoria': categoria,
      'localizacao': localizacao,
      'dataRegistro': dataRegistro,
      'status': status.name,
    };
  }

  factory ItemPertence.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ??
            DateTime.now().millisecondsSinceEpoch % 100000;
    final nome = (json['nome'] ?? json['titulo'] ?? 'Item sem nome').toString();
    final categoria = (json['categoria'] ?? 'Acadêmico').toString();
    final localizacao =
        (json['localizacao'] ?? 'Campus UDESC Ibirama • CEAVI').toString();

    return ItemPertence(
      id: parsedId,
      uuid: (json['uuid'] ?? idToUuid(parsedId)).toString(),
      nome: nome,
      descricao: (json['descricao'] ?? 'Sem descrição adicional.').toString(),
      categoria: categoria,
      localizacao: localizacao,
      dataRegistro:
          (json['dataRegistro'] ?? '2026-11-15').toString().split('T').first,
      status: StatusItem.fromString(json['status']?.toString()),
      tipoRegistro: json['tipoRegistro'] == 'PERDI'
          ? TipoRegistroItem.PERDI
          : TipoRegistroItem.ENCONTREI,
      localCustodia:
          (json['localCustodia'] ?? _inferCustodiaFromLocation(localizacao))
              .toString(),
      horarioRetirada:
          (json['horarioRetirada'] ?? 'Retirada disponível das 08h às 21h')
              .toString(),
      imageKey: (json['imageKey'] ?? inferImageKey(nome, categoria)).toString(),
      usuarioId: json['usuarioId']?.toString(),
    );
  }

  static String _inferCustodiaFromLocation(String loc) {
    final lower = loc.toLowerCase();
    if (lower.contains('bloco a')) return 'Guardado na Chefia do Bloco A';
    if (lower.contains('bloco b') || lower.contains('bloco f')) {
      return 'Guardado na Portaria do Bloco B';
    }
    if (lower.contains('biblioteca')) {
      return 'Balcão de Atendimento da Biblioteca Setorial';
    }
    if (lower.contains('cantina')) return 'Administração da Cantina Central';
    return 'Secretaria de Ensino • Bloco Central';
  }

  static String inferImageKey(String nome, String categoria) {
    final text = '$nome $categoria'.toLowerCase();
    if (text.contains('calculadora') || text.contains('casio')) {
      return 'calculadora';
    }
    if (text.contains('garrafa') ||
        text.contains('térmica') ||
        text.contains('termica')) {
      return 'garrafa';
    }
    if (text.contains('chave')) return 'chaveiro';
    if (text.contains('fone') ||
        text.contains('jbl') ||
        text.contains('headphone')) {
      return 'fone';
    }
    if (text.contains('mochila') ||
        text.contains('dell') ||
        text.contains('bolsa')) {
      return 'mochila';
    }
    if (text.contains('guarda-chuva') || text.contains('chuva')) {
      return 'guardachuva';
    }
    if (text.contains('caderno') ||
        text.contains('livro') ||
        text.contains('apostila')) {
      return 'caderno';
    }
    if (text.contains('óculos') || text.contains('oculos')) return 'oculos';
    if (text.contains('carteira') ||
        text.contains('documento') ||
        text.contains('crachá')) {
      return 'documento';
    }
    return 'eletronico';
  }
}

/// Status da Ocorrência conforme `br.udesc.achados.ocorrencia.domain.StatusOcorrencia`
enum StatusOcorrencia {
  AGUARDANDO_RESERVA,
  EM_ANALISE,
  APROVADA,
  DEVOLVIDA,
  REJEITADA,
  CANCELADA;

  bool get isAtiva =>
      this == StatusOcorrencia.AGUARDANDO_RESERVA ||
      this == StatusOcorrencia.EM_ANALISE ||
      this == StatusOcorrencia.APROVADA;

  bool get ativa => isAtiva;

  String get badgeLabel {
    switch (this) {
      case StatusOcorrencia.AGUARDANDO_RESERVA:
        return 'Aguardando Reserva';
      case StatusOcorrencia.EM_ANALISE:
        return 'Em Análise';
      case StatusOcorrencia.APROVADA:
        return 'Pronta para Retirada';
      case StatusOcorrencia.DEVOLVIDA:
        return 'Devolvida';
      case StatusOcorrencia.REJEITADA:
        return 'Recusada';
      case StatusOcorrencia.CANCELADA:
        return 'Cancelada';
    }
  }

  static StatusOcorrencia fromString(String? value) {
    switch (value?.toUpperCase()) {
      case 'AGUARDANDO_RESERVA':
        return StatusOcorrencia.AGUARDANDO_RESERVA;
      case 'EM_ANALISE':
        return StatusOcorrencia.EM_ANALISE;
      case 'APROVADA':
        return StatusOcorrencia.APROVADA;
      case 'DEVOLVIDA':
        return StatusOcorrencia.DEVOLVIDA;
      case 'REJEITADA':
        return StatusOcorrencia.REJEITADA;
      case 'CANCELADA':
        return StatusOcorrencia.CANCELADA;
      default:
        return StatusOcorrencia.EM_ANALISE;
    }
  }
}

/// Histórico de Transição da Ocorrência (`OcorrenciaHistoricoResponse` do backend)
class OcorrenciaHistoricoModel {
  final int id;
  final StatusOcorrencia? de;
  final StatusOcorrencia para;
  final String motivo;
  final String autor;
  final DateTime criadoEm;

  const OcorrenciaHistoricoModel({
    required this.id,
    this.de,
    required this.para,
    required this.motivo,
    required this.autor,
    required this.criadoEm,
  });

  factory OcorrenciaHistoricoModel.fromJson(Map<String, dynamic> json) {
    return OcorrenciaHistoricoModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '1') ?? 1,
      de: json['de'] != null
          ? StatusOcorrencia.fromString(json['de'].toString())
          : null,
      para: StatusOcorrencia.fromString(json['para']?.toString()),
      motivo: (json['motivo'] ?? 'Transição de estado').toString(),
      autor: (json['autor'] ?? 'sistema').toString(),
      criadoEm: DateTime.tryParse(json['criadoEm']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Modelo de Ocorrência / Reivindicação (`OcorrenciaResponse` do `ocorrencia-service`)
class OcorrenciaModel {
  final String id; // UUID no backend
  final String codigoCurto; // Ex: #OC-8092
  final String itemId; // UUID
  final int? itemNumericId;
  final String itemTitulo;
  final String itemTipo;
  final String localizacao;
  final String imageKey;
  final String usuarioId;
  final String solicitanteNome;
  final String solicitanteCurso;
  final String justificativa;
  final String? comprovanteAnexo;
  final StatusOcorrencia status;
  final String? observacaoAdmin;
  final String? motivoFinal;
  final String? instrucaoColeta;
  final String? dataAprovacaoTexto;
  final String codigoVoucher;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final List<OcorrenciaHistoricoModel> historico;

  const OcorrenciaModel({
    required this.id,
    required this.codigoCurto,
    required this.itemId,
    this.itemNumericId,
    required this.itemTitulo,
    required this.itemTipo,
    required this.localizacao,
    required this.imageKey,
    required this.usuarioId,
    this.solicitanteNome = 'Peracio Zacchi',
    this.solicitanteCurso = 'Eng. de Software • CEAVI',
    required this.justificativa,
    this.comprovanteAnexo,
    required this.status,
    this.observacaoAdmin,
    this.motivoFinal,
    this.instrucaoColeta,
    this.dataAprovacaoTexto,
    required this.codigoVoucher,
    required this.criadoEm,
    required this.atualizadoEm,
    this.historico = const [],
  });

  OcorrenciaModel copyWith({
    String? id,
    String? codigoCurto,
    String? itemId,
    int? itemNumericId,
    String? itemTitulo,
    String? itemTipo,
    String? localizacao,
    String? imageKey,
    String? usuarioId,
    String? solicitanteNome,
    String? solicitanteCurso,
    String? justificativa,
    String? comprovanteAnexo,
    StatusOcorrencia? status,
    String? observacaoAdmin,
    String? motivoFinal,
    String? instrucaoColeta,
    String? dataAprovacaoTexto,
    String? codigoVoucher,
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    List<OcorrenciaHistoricoModel>? historico,
  }) {
    return OcorrenciaModel(
      id: id ?? this.id,
      codigoCurto: codigoCurto ?? this.codigoCurto,
      itemId: itemId ?? this.itemId,
      itemNumericId: itemNumericId ?? this.itemNumericId,
      itemTitulo: itemTitulo ?? this.itemTitulo,
      itemTipo: itemTipo ?? this.itemTipo,
      localizacao: localizacao ?? this.localizacao,
      imageKey: imageKey ?? this.imageKey,
      usuarioId: usuarioId ?? this.usuarioId,
      solicitanteNome: solicitanteNome ?? this.solicitanteNome,
      solicitanteCurso: solicitanteCurso ?? this.solicitanteCurso,
      justificativa: justificativa ?? this.justificativa,
      comprovanteAnexo: comprovanteAnexo ?? this.comprovanteAnexo,
      status: status ?? this.status,
      observacaoAdmin: observacaoAdmin ?? this.observacaoAdmin,
      motivoFinal: motivoFinal ?? this.motivoFinal,
      instrucaoColeta: instrucaoColeta ?? this.instrucaoColeta,
      dataAprovacaoTexto: dataAprovacaoTexto ?? this.dataAprovacaoTexto,
      codigoVoucher: codigoVoucher ?? this.codigoVoucher,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      historico: historico ?? this.historico,
    );
  }

  factory OcorrenciaModel.fromJson(Map<String, dynamic> json) {
    final rawId =
        (json['id'] ?? '00000000-0000-0000-0000-000000008092').toString();
    final titulo = (json['itemTitulo'] ?? 'Pertence Acadêmico').toString();
    final tipo = (json['itemTipo'] ?? 'Acadêmico').toString();
    final histList = (json['historico'] as List?)
            ?.map((e) =>
                OcorrenciaHistoricoModel.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        [];

    return OcorrenciaModel(
      id: rawId,
      codigoCurto: (json['codigoCurto'] ??
              '#OC-${rawId.replaceAll('-', '').substring(0, 4).toUpperCase()}')
          .toString(),
      itemId: (json['itemId'] ?? '').toString(),
      itemNumericId: json['itemNumericId'] is int
          ? json['itemNumericId'] as int
          : int.tryParse(json['itemNumericId']?.toString() ?? ''),
      itemTitulo: titulo,
      itemTipo: tipo,
      localizacao: (json['localizacao'] ?? 'Bloco A • Sala 204').toString(),
      imageKey:
          (json['imageKey'] ?? ItemPertence.inferImageKey(titulo, tipo))
              .toString(),
      usuarioId: (json['usuarioId'] ?? '').toString(),
      solicitanteNome: (json['solicitanteNome'] ?? 'Peracio Zacchi').toString(),
      solicitanteCurso:
          (json['solicitanteCurso'] ?? 'Eng. de Software • CEAVI').toString(),
      justificativa: (json['justificativa'] ?? '').toString(),
      comprovanteAnexo: json['comprovanteAnexo']?.toString(),
      status: StatusOcorrencia.fromString(json['status']?.toString()),
      observacaoAdmin: json['observacaoAdmin']?.toString(),
      motivoFinal: json['motivoFinal']?.toString(),
      instrucaoColeta: json['instrucaoColeta']?.toString(),
      dataAprovacaoTexto: json['dataAprovacaoTexto']?.toString(),
      codigoVoucher: (json['codigoVoucher'] ??
              'UDESC-CEAVI-${rawId.substring(0, 4).toUpperCase()}')
          .toString(),
      criadoEm: DateTime.tryParse(json['criadoEm']?.toString() ?? '') ??
          DateTime.now(),
      atualizadoEm: DateTime.tryParse(json['atualizadoEm']?.toString() ?? '') ??
          DateTime.now(),
      historico: histList,
    );
  }
}

/// Papel do usuário conforme `br.udesc.achados.auth.domain.Role`
enum RoleUsuario {
  USER,
  ADMIN;

  String get label =>
      this == RoleUsuario.ADMIN ? 'Administrador (Triagem)' : 'Aluno (UDESC)';

  static RoleUsuario fromString(String? value) {
    return value?.toUpperCase() == 'ADMIN'
        ? RoleUsuario.ADMIN
        : RoleUsuario.USER;
  }
}

/// Usuário autenticado conforme `br.udesc.achados.auth.web.dto.UserResponse`
class UserModel {
  final String id;
  final String nome;
  final String email;
  final RoleUsuario role;
  final bool ativo;
  final String matricula;
  final String vinculo;
  final String campus;
  final DateTime criadoEm;

  const UserModel({
    required this.id,
    required this.nome,
    required this.email,
    required this.role,
    this.ativo = true,
    this.matricula = '2023104921',
    this.vinculo = 'Aluno • Eng. de Software CEAVI',
    this.campus = 'Ibirama • CEAVI',
    required this.criadoEm,
  });

  bool get isAdmin => role == RoleUsuario.ADMIN;

  String get iniciais {
    final parts = nome.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'PZ';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length.clamp(1, 2))
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserModel copyWith({
    String? id,
    String? nome,
    String? email,
    RoleUsuario? role,
    bool? ativo,
    String? matricula,
    String? vinculo,
    String? campus,
  }) {
    return UserModel(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      email: email ?? this.email,
      role: role ?? this.role,
      ativo: ativo ?? this.ativo,
      matricula: matricula ?? this.matricula,
      vinculo: vinculo ?? this.vinculo,
      campus: campus ?? this.campus,
      criadoEm: criadoEm,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final role = RoleUsuario.fromString(json['role']?.toString());
    final email = (json['email'] ?? 'peracio.zacchi@edu.udesc.br').toString();
    final isAdminRole = role == RoleUsuario.ADMIN;
    return UserModel(
      id: (json['id'] ?? '550e8400-e29b-41d4-a716-446655440000').toString(),
      nome: (json['nome'] ??
              (isAdminRole ? 'Administrador UDESC' : 'Peracio Zacchi'))
          .toString(),
      email: email,
      role: role,
      ativo: json['ativo'] is bool ? json['ativo'] as bool : true,
      matricula:
          (json['matricula'] ?? (isAdminRole ? 'ADM-0001' : '2023104921'))
              .toString(),
      vinculo: (json['vinculo'] ??
              (isAdminRole
                  ? 'Servidor Triagem CEAVI (ADMIN)'
                  : 'Aluno • Eng. de Software CEAVI'))
          .toString(),
      campus: (json['campus'] ?? 'Ibirama • CEAVI').toString(),
      criadoEm: DateTime.tryParse(json['criadoEm']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Modelo de Rota do API Gateway (`RouteResponse` em `services/api-gateway`)
class GatewayRouteModel {
  final int id;
  final String name;
  final String pathPrefix;
  final String targetUrl;
  final bool stripPrefix;
  final bool requiresAuth;
  final String? requiredRole;
  final int rateLimitPerMinute;
  final bool enabled;

  const GatewayRouteModel({
    required this.id,
    required this.name,
    required this.pathPrefix,
    required this.targetUrl,
    required this.stripPrefix,
    required this.requiresAuth,
    this.requiredRole,
    required this.rateLimitPerMinute,
    required this.enabled,
  });

  factory GatewayRouteModel.fromJson(Map<String, dynamic> json) {
    return GatewayRouteModel(
      id: json['id'] is int ? json['id'] as int : 1,
      name: (json['name'] ?? '').toString(),
      pathPrefix: (json['pathPrefix'] ?? '').toString(),
      targetUrl: (json['targetUrl'] ?? '').toString(),
      stripPrefix: json['stripPrefix'] == true,
      requiresAuth: json['requiresAuth'] == true,
      requiredRole: json['requiredRole']?.toString(),
      rateLimitPerMinute: json['rateLimitPerMinute'] is int
          ? json['rateLimitPerMinute'] as int
          : 60,
      enabled: json['enabled'] != false,
    );
  }
}

/// Modelo de Log de Auditoria do API Gateway (`RequestLogResponse` em `services/api-gateway`)
class GatewayLogModel {
  final int id;
  final String method;
  final String path;
  final String? routeName;
  final int statusCode;
  final int durationMs;
  final String? clientId;
  final String correlationId;
  final DateTime timestamp;

  const GatewayLogModel({
    required this.id,
    required this.method,
    required this.path,
    this.routeName,
    required this.statusCode,
    required this.durationMs,
    this.clientId,
    required this.correlationId,
    required this.timestamp,
  });

  factory GatewayLogModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['statusCode'] ?? json['status'];
    final rawClient = json['clientId'] ?? json['userId'] ?? json['clientIp'];
    final rawTime = json['timestamp'] ?? json['createdAt'];
    return GatewayLogModel(
      id: json['id'] is int ? json['id'] as int : 1,
      method: (json['method'] ?? 'GET').toString(),
      path: (json['path'] ?? '/api/itens').toString(),
      routeName: json['routeName']?.toString(),
      statusCode: rawStatus is int ? rawStatus : 200,
      durationMs: json['durationMs'] is int ? json['durationMs'] as int : 12,
      clientId: rawClient?.toString(),
      correlationId: (json['correlationId'] ?? 'cid-udesc').toString(),
      timestamp: DateTime.tryParse(rawTime?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
