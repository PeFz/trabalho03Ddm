import 'package:dio/dio.dart';
import '../models/models.dart';

/// Ambientes disponíveis do repositório https://github.com/maddumuller/achados-perdidos
class BackendEnvironment {
  final String name;
  final String gatewayBaseUrl;
  final String itemDirectUrl;
  final String ocorrenciaDirectUrl;
  final String authCloudDevUrl;
  final String adminKey;

  const BackendEnvironment({
    required this.name,
    required this.gatewayBaseUrl,
    required this.itemDirectUrl,
    required this.ocorrenciaDirectUrl,
    this.authCloudDevUrl = 'https://auth-service-dev-4ru3.onrender.com',
    this.adminKey = 'admin-dev-key',
  });

  static const List<BackendEnvironment> presets = [
    BackendEnvironment(
      name: 'Docker Compose Local (Gateway [::1]:8080 / :8088 + Itens :8081)',
      gatewayBaseUrl: 'http://[::1]:8080',
      itemDirectUrl: 'http://localhost:8081',
      ocorrenciaDirectUrl: 'http://localhost:8082',
      authCloudDevUrl: 'http://localhost:8083',
    ),
    BackendEnvironment(
      name: 'Android Emulador (10.0.2.2:8088 + 10.0.2.2:8081)',
      gatewayBaseUrl: 'http://10.0.2.2:8088',
      itemDirectUrl: 'http://10.0.2.2:8081',
      ocorrenciaDirectUrl: 'http://10.0.2.2:8082',
      authCloudDevUrl: 'http://10.0.2.2:8083',
    ),
    BackendEnvironment(
      name: 'Cloud Render DEV (auth-service-dev-4ru3.onrender.com)',
      gatewayBaseUrl: 'https://auth-service-dev-4ru3.onrender.com',
      itemDirectUrl: 'http://localhost:8081',
      ocorrenciaDirectUrl: 'http://localhost:8082',
      authCloudDevUrl: 'https://auth-service-dev-4ru3.onrender.com',
    ),
    BackendEnvironment(
      name: 'Cloud Render HOMOL (auth-service-homol-1hvy.onrender.com)',
      gatewayBaseUrl: 'https://auth-service-homol-1hvy.onrender.com',
      itemDirectUrl: 'http://localhost:8081',
      ocorrenciaDirectUrl: 'http://localhost:8082',
      authCloudDevUrl: 'https://auth-service-homol-1hvy.onrender.com',
    ),
  ];
}

/// Serviço HTTP REST 100% Online utilizando o pacote `dio` (`package:dio/dio.dart`)
/// com `BaseOptions` e `InterceptorsWrapper` para injeção automática de JWT e headers.
class ApiService {
  String baseUrl;
  String itemServiceDirectUrl;
  String ocorrenciaServiceDirectUrl;
  String authRenderFallbackUrl;
  String adminKey;
  String? jwtToken;
  UserModel? currentUser;
  String ultimoEndpointUsado = 'http://[::1]:8080';

  late final Dio _dio;

  ApiService({
    this.baseUrl = 'http://[::1]:8080',
    this.itemServiceDirectUrl = 'http://localhost:8081',
    this.ocorrenciaServiceDirectUrl = 'http://localhost:8082',
    this.authRenderFallbackUrl = 'http://localhost:8083',
    this.adminKey = 'admin-dev-key',
    this.jwtToken,
    this.currentUser,
    Dio? dio,
  }) {
    _dio = dio ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 6),
            receiveTimeout: const Duration(seconds: 8),
            sendTimeout: const Duration(seconds: 6),
            contentType: Headers.jsonContentType,
            responseType: ResponseType.json,
            headers: {
              'Accept': 'application/json',
            },
          ),
        );

    // Interceptor do Dio para injetar automaticamente Token JWT e Headers do Gateway
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (jwtToken != null && jwtToken!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $jwtToken';
          }
          if (currentUser != null) {
            options.headers['X-User-Id'] = currentUser!.id;
            options.headers['X-User-Roles'] = currentUser!.role.name;
          }
          return handler.next(options);
        },
      ),
    );
  }

  Dio get dio => _dio;

  void aplicarPreset(BackendEnvironment env) {
    baseUrl = env.gatewayBaseUrl;
    itemServiceDirectUrl = env.itemDirectUrl;
    ocorrenciaServiceDirectUrl = env.ocorrenciaDirectUrl;
    authRenderFallbackUrl = env.authCloudDevUrl;
    adminKey = env.adminKey;
  }

  Options _options({bool includeAdminKey = false, Duration? timeout}) {
    final extraHeaders = <String, dynamic>{};
    if (includeAdminKey) {
      extraHeaders['X-Admin-Key'] = adminKey;
    }
    return Options(
      headers: extraHeaders.isEmpty ? null : extraHeaders,
      sendTimeout: timeout,
      receiveTimeout: timeout,
    );
  }

  // ===========================================================================
  // 1. HEALTH CHECK & AUTO-CORREÇÃO DE ROTA DO GATEWAY (/actuator/health)
  // ===========================================================================
  Future<({bool gatewayUp, bool itemServiceUp, bool authServiceUp})>
      verificarStatusServicos() async {
    bool gatewayUp = false;
    bool itemUp = false;
    bool authUp = false;

    try {
      final res = await _dio.get(
        '$baseUrl/actuator/health',
        options: _options(timeout: const Duration(seconds: 4)),
      );
      gatewayUp = (res.statusCode ?? 500) >= 200 && (res.statusCode ?? 500) < 300;
    } catch (_) {}

    try {
      final res = await _dio.get(
        '$itemServiceDirectUrl/actuator/health',
        options: _options(timeout: const Duration(seconds: 3)),
      );
      itemUp = (res.statusCode ?? 500) >= 200 && (res.statusCode ?? 500) < 300;
    } catch (_) {}

    if (gatewayUp) {
      authUp = true;
      await _garantirRotaItensNoGateway();
    } else {
      try {
        final res = await _dio.get(
          '$authRenderFallbackUrl/actuator/health',
          options: _options(timeout: const Duration(seconds: 6)),
        );
        authUp = (res.statusCode ?? 500) >= 200 && (res.statusCode ?? 500) < 300;
      } catch (_) {}
    }

    return (
      gatewayUp: gatewayUp,
      itemServiceUp: itemUp || gatewayUp,
      authServiceUp: authUp,
    );
  }

  /// No repositório `achados-perdidos`, o `DataSeeder` do `api-gateway` cria a rota
  /// `/api/itens` com `stripPrefix: false`, enquanto o `ItemController` do `item-service`
  /// mapeia `@RequestMapping("/itens")`. Este método ajusta automaticamente a rota no
  /// Gateway via `PUT /gateway/admin/routes/{id}` usando Dio para que `/api/itens` funcione!
  Future<void> _garantirRotaItensNoGateway() async {
    try {
      final rotas = await listarRotasGateway();
      for (final r in rotas) {
        if (r.name == 'itens' && !r.stripPrefix) {
          final target = r.targetUrl.endsWith('/itens')
              ? r.targetUrl
              : '${r.targetUrl}/itens';
          await _dio.put(
            '$baseUrl/gateway/admin/routes/${r.id}',
            options: _options(
              includeAdminKey: true,
              timeout: const Duration(seconds: 3),
            ),
            data: {
              'name': 'itens',
              'pathPrefix': '/api/itens',
              'targetUrl': target,
              'stripPrefix': true,
              'requiresAuth': r.requiresAuth,
              'requiredRole': r.requiredRole,
              'rateLimitPerMinute': r.rateLimitPerMinute,
              'enabled': true,
            },
          );
        }
      }
    } catch (_) {}
  }

  // ===========================================================================
  // 2. AUTH SERVICE (/api/auth/...) - 100% ONLINE VIA DIO
  // ===========================================================================
  List<String> get _gatewayCandidateUrls {
    final candidates = <String>[
      baseUrl,
      'http://[::1]:8080',
      'http://localhost:8088',
      'http://localhost:8080',
    ];
    final unique = <String>[];
    for (final u in candidates) {
      if (!unique.contains(u)) unique.add(u);
    }
    return unique;
  }

  List<String> get _authBaseUrls {
    final candidates = <String>[
      ..._gatewayCandidateUrls,
      'http://localhost:8083',
      'http://[::1]:8083',
      authRenderFallbackUrl,
    ];
    final unique = <String>[];
    for (final u in candidates) {
      if (!unique.contains(u)) unique.add(u);
    }
    return unique;
  }

  Future<({String token, UserModel user, String endpoint})> login(
    String email,
    String senha,
  ) async {
    Exception? lastError;

    for (final authBase in _authBaseUrls) {
      try {
        final res = await _dio.post(
          '$authBase/api/auth/login',
          data: {'email': email.trim(), 'senha': senha},
          options: _options(timeout: const Duration(seconds: 10)),
        );

        if (res.statusCode == 200 && res.data is Map) {
          final data = Map<String, dynamic>.from(res.data as Map);
          final token = (data['accessToken'] ?? '').toString();
          final userMap =
              Map<String, dynamic>.from(data['user'] as Map? ?? {});
          final user = UserModel.fromJson(userMap);
          jwtToken = token;
          currentUser = user;
          ultimoEndpointUsado = authBase;
          return (token: token, user: user, endpoint: authBase);
        }
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        final isAuthServiceJsonError = e.response?.data is Map &&
            status != null &&
            status != 404 &&
            status >= 400 &&
            status < 500;
        final msg = _extractDioErrorMessage(e, 'Falha na autenticação em $authBase');
        lastError = Exception(msg);
        if (isAuthServiceJsonError) {
          throw lastError;
        }
      } catch (e) {
        lastError = Exception('Falha ao conectar em $authBase: $e');
      }
    }

    throw lastError ??
        Exception(
          'Não foi possível conectar ao auth-service em $baseUrl.',
        );
  }

  Future<UserModel> register({
    required String nome,
    required String email,
    required String senha,
  }) async {
    Exception? lastError;

    for (final authBase in _authBaseUrls) {
      try {
        final res = await _dio.post(
          '$authBase/api/auth/register',
          data: {
            'nome': nome.trim(),
            'email': email.trim(),
            'senha': senha,
          },
          options: _options(timeout: const Duration(seconds: 10)),
        );

        if ((res.statusCode == 201 || res.statusCode == 200) &&
            res.data is Map) {
          ultimoEndpointUsado = authBase;
          return UserModel.fromJson(Map<String, dynamic>.from(res.data as Map));
        }
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        final isAuthServiceJsonError = e.response?.data is Map &&
            status != null &&
            status != 404 &&
            status >= 400 &&
            status < 500;
        lastError = Exception(
          _extractDioErrorMessage(e, 'Erro ao cadastrar usuário'),
        );
        if (isAuthServiceJsonError) {
          throw lastError;
        }
      } catch (e) {
        lastError = Exception(e.toString());
      }
    }
    throw lastError ?? Exception('Erro ao conectar ao auth-service');
  }

  /// Login do Aluno **Peracio Zacchi** (`peracio.zacchi@edu.udesc.br`) via Dio.
  /// Se o banco do `auth-service` estiver limpo e ainda não tiver o usuário,
  /// faz automaticamente `POST /api/auth/register` e em seguida `POST /api/auth/login`.
  Future<({String token, UserModel user, String endpoint})>
      loginOuRegistrarAlunoPeracio({
    String email = 'peracio.zacchi@edu.udesc.br',
    String senha = 'Peracio@1234',
    String nome = 'Peracio Zacchi',
  }) async {
    try {
      final res = await login(email, senha);
      final userComVinculo = res.user.copyWith(
        nome: nome,
        matricula: '2023104921',
        vinculo: 'Aluno • Eng. de Software CEAVI',
      );
      currentUser = userComVinculo;
      return (
        token: res.token,
        user: userComVinculo,
        endpoint: res.endpoint,
      );
    } catch (_) {
      await register(nome: nome, email: email, senha: senha);
      final res = await login(email, senha);
      final userComVinculo = res.user.copyWith(
        nome: nome,
        matricula: '2023104921',
        vinculo: 'Aluno • Eng. de Software CEAVI',
      );
      currentUser = userComVinculo;
      return (
        token: res.token,
        user: userComVinculo,
        endpoint: res.endpoint,
      );
    }
  }

  Future<UserModel> getMe() async {
    for (final authBase in _authBaseUrls) {
      try {
        final res = await _dio.get(
          '$authBase/api/auth/me',
          options: _options(timeout: const Duration(seconds: 6)),
        );
        if (res.statusCode == 200 && res.data != null) {
          return UserModel.fromJson(Map<String, dynamic>.from(res.data as Map));
        }
      } catch (_) {}
    }
    throw Exception('Não foi possível obter perfil em /api/auth/me');
  }

  Future<List<UserModel>> listUsersAdmin({int page = 0, int size = 20}) async {
    for (final authBase in _authBaseUrls) {
      try {
        final res = await _dio.get(
          '$authBase/api/auth/users',
          queryParameters: {'page': page, 'size': size},
          options: _options(timeout: const Duration(seconds: 6)),
        );
        if (res.statusCode == 200 && res.data != null) {
          final data = res.data;
          final List content = data is Map
              ? (data['content'] as List? ?? [])
              : (data as List? ?? []);
          return content
              .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }
    throw Exception('Erro ao listar usuários em /api/auth/users');
  }

  Future<UserModel> updateUserRole(String userId, RoleUsuario role) async {
    for (final authBase in _authBaseUrls) {
      try {
        final res = await _dio.patch(
          '$authBase/api/auth/users/$userId/role',
          data: {'role': role.name},
          options: _options(timeout: const Duration(seconds: 6)),
        );
        if (res.statusCode == 200 && res.data != null) {
          return UserModel.fromJson(Map<String, dynamic>.from(res.data as Map));
        }
      } catch (_) {}
    }
    throw Exception('Erro ao atualizar papel do usuário na API');
  }

  Future<UserModel> updateUserStatus(String userId, bool ativo) async {
    for (final authBase in _authBaseUrls) {
      try {
        final res = await _dio.patch(
          '$authBase/api/auth/users/$userId/status',
          data: {'ativo': ativo},
          options: _options(timeout: const Duration(seconds: 6)),
        );
        if (res.statusCode == 200 && res.data != null) {
          return UserModel.fromJson(Map<String, dynamic>.from(res.data as Map));
        }
      } catch (_) {}
    }
    throw Exception('Erro ao atualizar status do usuário na API');
  }

  // ===========================================================================
  // 3. ITEM SERVICE (/api/itens no Gateway e /itens no item-service :8081)
  // ===========================================================================
  List<String> get _itemEndpoints => [
        '$baseUrl/api/itens',
        '$itemServiceDirectUrl/itens',
        '$baseUrl/itens',
      ];

  Future<List<ItemPertence>> listarItens() async {
    await _garantirRotaItensNoGateway();

    for (final url in _itemEndpoints) {
      try {
        final res = await _dio.get(
          url,
          options: _options(timeout: const Duration(seconds: 5)),
        );
        if (res.statusCode == 200 && res.data is List) {
          ultimoEndpointUsado = url;
          final list = res.data as List;
          return list
              .map((e) => ItemPertence.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }
    throw Exception(
      'Não foi possível buscar itens via Dio em $baseUrl/api/itens nem em $itemServiceDirectUrl/itens. Verifique se o container item-service / postgres está rodando.',
    );
  }

  Future<ItemPertence> cadastrarItem(ItemPertence item) async {
    await _garantirRotaItensNoGateway();

    for (final url in _itemEndpoints) {
      try {
        final res = await _dio.post(
          url,
          data: item.toBackendJson(),
          options: _options(timeout: const Duration(seconds: 6)),
        );
        if ((res.statusCode == 201 || res.statusCode == 200) &&
            res.data != null) {
          ultimoEndpointUsado = url;
          final map = Map<String, dynamic>.from(res.data as Map);
          return ItemPertence.fromJson(map).copyWith(
            tipoRegistro: item.tipoRegistro,
            localCustodia: item.localCustodia,
            imageKey: item.imageKey,
          );
        }
      } catch (_) {}
    }
    throw Exception(
      'Falha ao enviar POST via Dio para o item-service ($baseUrl/api/itens | $itemServiceDirectUrl/itens).',
    );
  }

  Future<ItemPertence> atualizarStatusItem(
    int id,
    StatusItem novoStatus,
  ) async {
    final urls = [
      '$baseUrl/api/itens/$id/status',
      '$itemServiceDirectUrl/itens/$id/status',
      '$baseUrl/itens/$id/status',
    ];

    for (final url in urls) {
      try {
        // O endpoint `@PatchMapping("/{id}/status")` do item-service recebe `@RequestBody StatusItem` (string JSON ex: `"RESERVADO"`)
        final res = await _dio.patch(
          url,
          data: '"${novoStatus.name}"',
          options: _options(timeout: const Duration(seconds: 5)),
        );
        if (res.statusCode == 200 && res.data != null) {
          ultimoEndpointUsado = url;
          final map = Map<String, dynamic>.from(res.data as Map);
          return ItemPertence.fromJson(map);
        }
      } catch (_) {}
    }
    throw Exception('Falha ao atualizar status do item #$id via Dio na API');
  }

  // ===========================================================================
  // 4. OCORRÊNCIA SERVICE (/api/ocorrencias) VIA DIO
  // ===========================================================================
  Future<OcorrenciaModel> criarOcorrencia({
    required String itemUuid,
    required String justificativa,
  }) async {
    final urls = [
      '$baseUrl/api/ocorrencias',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias',
    ];

    Exception? lastErr;
    for (final url in urls) {
      try {
        final res = await _dio.post(
          url,
          data: {
            'itemId': itemUuid,
            'justificativa': justificativa,
          },
          options: _options(timeout: const Duration(seconds: 5)),
        );
        if ((res.statusCode == 201 || res.statusCode == 200) &&
            res.data != null) {
          return OcorrenciaModel.fromJson(
            Map<String, dynamic>.from(res.data as Map),
          );
        }
      } on DioException catch (e) {
        lastErr = Exception(_extractDioErrorMessage(e, 'Erro na ocorrência'));
      } catch (e) {
        lastErr = Exception(e.toString());
      }
    }
    throw lastErr ?? Exception('Serviço de ocorrências indisponível');
  }

  Future<List<OcorrenciaModel>> listarMinhasOcorrencias({
    StatusOcorrencia? status,
  }) async {
    final params = <String, dynamic>{
      'page': 0,
      'size': 50,
      if (status != null) 'status': status.name,
    };
    final urls = [
      '$baseUrl/api/ocorrencias/meus',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias/meus',
    ];

    for (final url in urls) {
      try {
        final res = await _dio.get(
          url,
          queryParameters: params,
          options: _options(timeout: const Duration(seconds: 5)),
        );
        if (res.statusCode == 200 && res.data is Map) {
          final data = Map<String, dynamic>.from(res.data as Map);
          final content = data['content'] as List? ?? [];
          return content
              .map(
                (e) => OcorrenciaModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList();
        }
      } catch (_) {}
    }
    throw Exception('Não foi possível consultar /api/ocorrencias/meus');
  }

  Future<List<OcorrenciaModel>> listarTodasOcorrenciasAdmin({
    StatusOcorrencia? status,
  }) async {
    final params = <String, dynamic>{
      'page': 0,
      'size': 50,
      if (status != null) 'status': status.name,
    };
    final urls = [
      '$baseUrl/api/ocorrencias',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias',
    ];

    for (final url in urls) {
      try {
        final res = await _dio.get(
          url,
          queryParameters: params,
          options: _options(timeout: const Duration(seconds: 5)),
        );
        if (res.statusCode == 200 && res.data is Map) {
          final data = Map<String, dynamic>.from(res.data as Map);
          final content = data['content'] as List? ?? [];
          return content
              .map(
                (e) => OcorrenciaModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList();
        }
      } catch (_) {}
    }
    throw Exception('Não foi possível consultar /api/ocorrencias');
  }

  Future<List<OcorrenciaHistoricoModel>> buscarHistoricoOcorrencia(
    String ocorrenciaId,
  ) async {
    final urls = [
      '$baseUrl/api/ocorrencias/$ocorrenciaId/historico',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias/$ocorrenciaId/historico',
    ];

    for (final url in urls) {
      try {
        final res = await _dio.get(
          url,
          options: _options(timeout: const Duration(seconds: 4)),
        );
        if (res.statusCode == 200 && res.data is List) {
          final list = res.data as List;
          return list
              .map(
                (e) => OcorrenciaHistoricoModel.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList();
        }
      } catch (_) {}
    }
    throw Exception('Histórico indisponível no servidor');
  }

  Future<OcorrenciaModel> aprovarOcorrencia(
    String id, {
    String? observacao,
  }) async {
    final urls = [
      '$baseUrl/api/ocorrencias/$id/aprovar',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias/$id/aprovar',
    ];

    for (final url in urls) {
      try {
        final res = await _dio.post(
          url,
          data: {'observacao': observacao ?? 'Aprovada pela triagem UDESC'},
          options: _options(timeout: const Duration(seconds: 5)),
        );
        if (res.statusCode == 200 && res.data != null) {
          return OcorrenciaModel.fromJson(
            Map<String, dynamic>.from(res.data as Map),
          );
        }
      } catch (_) {}
    }
    throw Exception('Falha ao aprovar ocorrência na API');
  }

  Future<OcorrenciaModel> rejeitarOcorrencia(
    String id, {
    required String motivo,
  }) async {
    final urls = [
      '$baseUrl/api/ocorrencias/$id/rejeitar',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias/$id/rejeitar',
    ];

    for (final url in urls) {
      try {
        final res = await _dio.post(
          url,
          data: {'motivo': motivo},
          options: _options(timeout: const Duration(seconds: 5)),
        );
        if (res.statusCode == 200 && res.data != null) {
          return OcorrenciaModel.fromJson(
            Map<String, dynamic>.from(res.data as Map),
          );
        }
      } catch (_) {}
    }
    throw Exception('Falha ao rejeitar ocorrência na API');
  }

  Future<OcorrenciaModel> confirmarDevolucao(
    String id, {
    String? observacao,
  }) async {
    final urls = [
      '$baseUrl/api/ocorrencias/$id/devolucao',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias/$id/devolucao',
    ];

    for (final url in urls) {
      try {
        final res = await _dio.post(
          url,
          data: {
            'observacao':
                observacao ?? 'Entregue presencialmente mediante documento',
          },
          options: _options(timeout: const Duration(seconds: 5)),
        );
        if (res.statusCode == 200 && res.data != null) {
          return OcorrenciaModel.fromJson(
            Map<String, dynamic>.from(res.data as Map),
          );
        }
      } catch (_) {}
    }
    throw Exception('Falha ao confirmar devolução na API');
  }

  Future<OcorrenciaModel> cancelarOcorrencia(
    String id, {
    String? motivo,
  }) async {
    final urls = [
      '$baseUrl/api/ocorrencias/$id/cancelar',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias/$id/cancelar',
    ];

    for (final url in urls) {
      try {
        final res = await _dio.post(
          url,
          data: {'motivo': motivo ?? 'Cancelado pelo solicitante'},
          options: _options(timeout: const Duration(seconds: 5)),
        );
        if (res.statusCode == 200 && res.data != null) {
          return OcorrenciaModel.fromJson(
            Map<String, dynamic>.from(res.data as Map),
          );
        }
      } catch (_) {}
    }
    throw Exception('Falha ao cancelar ocorrência na API');
  }

  // ===========================================================================
  // 5. API GATEWAY ADMIN (/gateway/admin/routes e /gateway/admin/logs) VIA DIO
  // ===========================================================================
  Future<List<GatewayRouteModel>> listarRotasGateway() async {
    for (final gwUrl in _gatewayCandidateUrls) {
      try {
        final res = await _dio.get(
          '$gwUrl/gateway/admin/routes',
          options: _options(
            includeAdminKey: true,
            timeout: const Duration(seconds: 4),
          ),
        );
        if (res.statusCode == 200 && res.data is List) {
          final list = res.data as List;
          return list
              .map((e) => GatewayRouteModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }
    throw Exception('Gateway Admin indisponível em $baseUrl');
  }

  Future<List<GatewayLogModel>> listarLogsGateway({
    int page = 0,
    int size = 15,
  }) async {
    for (final gwUrl in _gatewayCandidateUrls) {
      try {
        final res = await _dio.get(
          '$gwUrl/gateway/admin/logs',
          queryParameters: {'page': page, 'size': size},
          options: _options(
            includeAdminKey: true,
            timeout: const Duration(seconds: 4),
          ),
        );
        if (res.statusCode == 200 && res.data != null) {
          final data = res.data;
          final List content = data is Map
              ? (data['content'] as List? ?? [])
              : (data as List? ?? []);
          return content
              .map((e) => GatewayLogModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }
    throw Exception('Logs do Gateway indisponíveis em $baseUrl');
  }

  String _extractDioErrorMessage(DioException e, String fallback) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map) {
      final msg = data['message'] ?? data['error'] ?? fallback;
      return '$msg${status != null ? " (HTTP $status)" : ""}';
    }
    if (status != null) {
      return '$fallback (HTTP $status)';
    }
    return '$fallback (${e.message ?? "sem conexão"})';
  }
}
