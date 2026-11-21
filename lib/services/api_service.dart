import 'dart:convert';
import 'package:http/http.dart' as http;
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
      name: 'Docker Compose Local (Gateway :8080 + Itens :8081)',
      gatewayBaseUrl: 'http://localhost:8080',
      itemDirectUrl: 'http://localhost:8081',
      ocorrenciaDirectUrl: 'http://localhost:8082',
      authCloudDevUrl: 'https://auth-service-dev-4ru3.onrender.com',
    ),
    BackendEnvironment(
      name: 'Android Emulador (10.0.2.2:8080 + 10.0.2.2:8081)',
      gatewayBaseUrl: 'http://10.0.2.2:8080',
      itemDirectUrl: 'http://10.0.2.2:8081',
      ocorrenciaDirectUrl: 'http://10.0.2.2:8082',
      authCloudDevUrl: 'https://auth-service-dev-4ru3.onrender.com',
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

class ApiService {
  String baseUrl;
  String itemServiceDirectUrl;
  String ocorrenciaServiceDirectUrl;
  String authRenderFallbackUrl;
  String adminKey;
  String? jwtToken;
  UserModel? currentUser;
  String ultimoEndpointUsado = 'http://localhost:8080';

  final http.Client _client;

  ApiService({
    this.baseUrl = 'http://localhost:8080',
    this.itemServiceDirectUrl = 'http://localhost:8081',
    this.ocorrenciaServiceDirectUrl = 'http://localhost:8082',
    this.authRenderFallbackUrl = 'https://auth-service-dev-4ru3.onrender.com',
    this.adminKey = 'admin-dev-key',
    this.jwtToken,
    this.currentUser,
    http.Client? client,
  }) : _client = client ?? http.Client();

  void aplicarPreset(BackendEnvironment env) {
    baseUrl = env.gatewayBaseUrl;
    itemServiceDirectUrl = env.itemDirectUrl;
    ocorrenciaServiceDirectUrl = env.ocorrenciaDirectUrl;
    authRenderFallbackUrl = env.authCloudDevUrl;
    adminKey = env.adminKey;
  }

  Map<String, String> _headers({bool includeAdminKey = false}) {
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
    };
    if (jwtToken != null && jwtToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $jwtToken';
    }
    if (currentUser != null) {
      headers['X-User-Id'] = currentUser!.id;
      headers['X-User-Roles'] = currentUser!.role.name;
    }
    if (includeAdminKey) {
      headers['X-Admin-Key'] = adminKey;
    }
    return headers;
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
      final res = await _client
          .get(Uri.parse('$baseUrl/actuator/health'), headers: _headers())
          .timeout(const Duration(seconds: 4));
      gatewayUp = res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {}

    try {
      final res = await _client
          .get(Uri.parse('$itemServiceDirectUrl/actuator/health'))
          .timeout(const Duration(seconds: 3));
      itemUp = res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {}

    if (gatewayUp) {
      authUp = true;
      await _garantirRotaItensNoGateway();
    } else {
      try {
        final res = await _client
            .get(Uri.parse('$authRenderFallbackUrl/actuator/health'))
            .timeout(const Duration(seconds: 6));
        authUp = res.statusCode >= 200 && res.statusCode < 300;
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
  /// Gateway via `PUT /gateway/admin/routes/{id}` para que `/api/itens` funcione pelo Gateway!
  Future<void> _garantirRotaItensNoGateway() async {
    try {
      final rotas = await listarRotasGateway();
      for (final r in rotas) {
        if (r.name == 'itens' && !r.stripPrefix) {
          final target = r.targetUrl.endsWith('/itens')
              ? r.targetUrl
              : '${r.targetUrl}/itens';
          await _client
              .put(
                Uri.parse('$baseUrl/gateway/admin/routes/${r.id}'),
                headers: _headers(includeAdminKey: true),
                body: jsonEncode({
                  'name': 'itens',
                  'pathPrefix': '/api/itens',
                  'targetUrl': target,
                  'stripPrefix': true,
                  'requiresAuth': r.requiresAuth,
                  'requiredRole': r.requiredRole,
                  'rateLimitPerMinute': r.rateLimitPerMinute,
                  'enabled': true,
                }),
              )
              .timeout(const Duration(seconds: 3));
        }
      }
    } catch (_) {}
  }

  // ===========================================================================
  // 2. AUTH SERVICE (/api/auth/...) - 100% ONLINE (Gateway Local ou Render Cloud)
  // ===========================================================================
  List<String> get _authBaseUrls {
    final list = <String>[baseUrl];
    if (baseUrl != authRenderFallbackUrl) {
      list.add(authRenderFallbackUrl);
    }
    return list;
  }

  Future<({String token, UserModel user, String endpoint})> login(
    String email,
    String senha,
  ) async {
    Exception? lastError;

    for (final authBase in _authBaseUrls) {
      final uri = Uri.parse('$authBase/api/auth/login');
      try {
        final res = await _client
            .post(
              uri,
              headers: _headers(),
              body: jsonEncode({'email': email.trim(), 'senha': senha}),
            )
            .timeout(const Duration(seconds: 10));

        if (res.statusCode == 200) {
          final data =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final token = (data['accessToken'] ?? '').toString();
          final userMap =
              Map<String, dynamic>.from(data['user'] as Map? ?? {});
          final user = UserModel.fromJson(userMap);
          jwtToken = token;
          currentUser = user;
          ultimoEndpointUsado = authBase;
          return (token: token, user: user, endpoint: authBase);
        } else {
          lastError = Exception(
            _extractErrorMessage(res, 'Credenciais inválidas em $authBase'),
          );
          // Se o servidor respondeu 401/403/423, não é erro de rede
          throw lastError;
        }
      } on http.ClientException catch (e) {
        lastError = Exception('Sem conexão com $authBase (${e.message})');
      } catch (e) {
        if (e.toString().contains('HTTP 4')) rethrow;
        lastError = Exception('Falha ao conectar em $authBase: $e');
      }
    }

    throw lastError ??
        Exception(
          'Não foi possível conectar ao auth-service em $baseUrl nem no Render.',
        );
  }

  Future<UserModel> register({
    required String nome,
    required String email,
    required String senha,
  }) async {
    Exception? lastError;

    for (final authBase in _authBaseUrls) {
      final uri = Uri.parse('$authBase/api/auth/register');
      try {
        final res = await _client
            .post(
              uri,
              headers: _headers(),
              body: jsonEncode({
                'nome': nome.trim(),
                'email': email.trim(),
                'senha': senha,
              }),
            )
            .timeout(const Duration(seconds: 10));

        if (res.statusCode == 201 || res.statusCode == 200) {
          final data =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          ultimoEndpointUsado = authBase;
          return UserModel.fromJson(data);
        } else {
          throw Exception(
            _extractErrorMessage(res, 'Erro ao cadastrar usuário'),
          );
        }
      } catch (e) {
        if (e.toString().contains('HTTP 4')) rethrow;
        lastError = Exception(e.toString());
      }
    }
    throw lastError ?? Exception('Erro ao conectar ao auth-service');
  }

  /// Faz login como o Aluno **Peracio Zacchi** (`peracio.zacchi@edu.udesc.br`).
  /// Caso o banco do `auth-service` tenha acabado de subir e ainda não possua o registro
  /// de Peracio Zacchi, executa `POST /api/auth/register` automaticamente na API e em seguida
  /// `POST /api/auth/login` para obter o JWT oficial assinado pelo backend!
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
        vinculo: 'Aluno • Eng. de Software CCT',
      );
      currentUser = userComVinculo;
      return (
        token: res.token,
        user: userComVinculo,
        endpoint: res.endpoint,
      );
    } catch (_) {
      // Cadastra Peracio Zacchi no auth-service e faz login em seguida
      await register(nome: nome, email: email, senha: senha);
      final res = await login(email, senha);
      final userComVinculo = res.user.copyWith(
        nome: nome,
        matricula: '2023104921',
        vinculo: 'Aluno • Eng. de Software CCT',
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
        final uri = Uri.parse('$authBase/api/auth/me');
        final res = await _client
            .get(uri, headers: _headers())
            .timeout(const Duration(seconds: 6));

        if (res.statusCode == 200) {
          final data =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          return UserModel.fromJson(data);
        }
      } catch (_) {}
    }
    throw Exception('Não foi possível obter perfil em /api/auth/me');
  }

  Future<List<UserModel>> listUsersAdmin({int page = 0, int size = 20}) async {
    for (final authBase in _authBaseUrls) {
      try {
        final uri = Uri.parse('$authBase/api/auth/users?page=$page&size=$size');
        final res = await _client
            .get(uri, headers: _headers())
            .timeout(const Duration(seconds: 6));

        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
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
        final uri = Uri.parse('$authBase/api/auth/users/$userId/role');
        final res = await _client
            .patch(
              uri,
              headers: _headers(),
              body: jsonEncode({'role': role.name}),
            )
            .timeout(const Duration(seconds: 6));

        if (res.statusCode == 200) {
          final data =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          return UserModel.fromJson(data);
        }
      } catch (_) {}
    }
    throw Exception('Erro ao atualizar papel do usuário na API');
  }

  Future<UserModel> updateUserStatus(String userId, bool ativo) async {
    for (final authBase in _authBaseUrls) {
      try {
        final uri = Uri.parse('$authBase/api/auth/users/$userId/status');
        final res = await _client
            .patch(
              uri,
              headers: _headers(),
              body: jsonEncode({'ativo': ativo}),
            )
            .timeout(const Duration(seconds: 6));

        if (res.statusCode == 200) {
          final data =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          return UserModel.fromJson(data);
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
        final res = await _client
            .get(Uri.parse(url), headers: _headers())
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          ultimoEndpointUsado = url;
          final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
          return list
              .map((e) => ItemPertence.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }
    throw Exception(
      'Não foi possível buscar itens em $baseUrl/api/itens nem em $itemServiceDirectUrl/itens. Verifique se o container item-service / postgres está rodando.',
    );
  }

  Future<ItemPertence> cadastrarItem(ItemPertence item) async {
    await _garantirRotaItensNoGateway();

    for (final url in _itemEndpoints) {
      try {
        final res = await _client
            .post(
              Uri.parse(url),
              headers: _headers(),
              body: jsonEncode(item.toBackendJson()),
            )
            .timeout(const Duration(seconds: 6));
        if (res.statusCode == 201 || res.statusCode == 200) {
          ultimoEndpointUsado = url;
          final map =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          return ItemPertence.fromJson(map).copyWith(
            tipoRegistro: item.tipoRegistro,
            localCustodia: item.localCustodia,
            imageKey: item.imageKey,
          );
        }
      } catch (_) {}
    }
    throw Exception(
      'Falha ao enviar POST para o item-service ($baseUrl/api/itens | $itemServiceDirectUrl/itens).',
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
        final res = await _client
            .patch(
              Uri.parse(url),
              headers: _headers(),
              body: jsonEncode(novoStatus.name),
            )
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          ultimoEndpointUsado = url;
          final map =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          return ItemPertence.fromJson(map);
        }
      } catch (_) {}
    }
    throw Exception('Falha ao atualizar status do item #$id na API');
  }

  // ===========================================================================
  // 4. OCORRÊNCIA SERVICE (/api/ocorrencias)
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
        final res = await _client
            .post(
              Uri.parse(url),
              headers: _headers(),
              body: jsonEncode({
                'itemId': itemUuid,
                'justificativa': justificativa,
              }),
            )
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 201 || res.statusCode == 200) {
          final map =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          return OcorrenciaModel.fromJson(map);
        } else {
          lastErr = Exception(_extractErrorMessage(res, 'Erro na ocorrência'));
        }
      } catch (e) {
        lastErr = Exception(e.toString());
      }
    }
    throw lastErr ?? Exception('Serviço de ocorrências indisponível');
  }

  Future<List<OcorrenciaModel>> listarMinhasOcorrencias({
    StatusOcorrencia? status,
  }) async {
    final query = status != null
        ? '?status=${status.name}&page=0&size=50'
        : '?page=0&size=50';
    final urls = [
      '$baseUrl/api/ocorrencias/meus$query',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias/meus$query',
    ];

    for (final url in urls) {
      try {
        final res = await _client
            .get(Uri.parse(url), headers: _headers())
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          final data =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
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
    final query = status != null
        ? '?status=${status.name}&page=0&size=50'
        : '?page=0&size=50';
    final urls = [
      '$baseUrl/api/ocorrencias$query',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias$query',
    ];

    for (final url in urls) {
      try {
        final res = await _client
            .get(Uri.parse(url), headers: _headers())
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          final data =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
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
        final res = await _client
            .get(Uri.parse(url), headers: _headers())
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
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
        final res = await _client
            .post(
              Uri.parse(url),
              headers: _headers(),
              body: jsonEncode({
                'observacao': observacao ?? 'Aprovada pela triagem UDESC',
              }),
            )
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          return OcorrenciaModel.fromJson(
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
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
        final res = await _client
            .post(
              Uri.parse(url),
              headers: _headers(),
              body: jsonEncode({'motivo': motivo}),
            )
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          return OcorrenciaModel.fromJson(
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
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
        final res = await _client
            .post(
              Uri.parse(url),
              headers: _headers(),
              body: jsonEncode({
                'observacao':
                    observacao ?? 'Entregue presencialmente mediante documento',
              }),
            )
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          return OcorrenciaModel.fromJson(
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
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
        final res = await _client
            .post(
              Uri.parse(url),
              headers: _headers(),
              body: jsonEncode({
                'motivo': motivo ?? 'Cancelado pelo solicitante',
              }),
            )
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          return OcorrenciaModel.fromJson(
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }
    throw Exception('Falha ao cancelar ocorrência na API');
  }

  // ===========================================================================
  // 5. API GATEWAY ADMIN (/gateway/admin/routes e /gateway/admin/logs)
  // ===========================================================================
  Future<List<GatewayRouteModel>> listarRotasGateway() async {
    final uri = Uri.parse('$baseUrl/gateway/admin/routes');
    final res = await _client
        .get(uri, headers: _headers(includeAdminKey: true))
        .timeout(const Duration(seconds: 4));
    if (res.statusCode == 200) {
      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
      return list
          .map((e) => GatewayRouteModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw Exception('Gateway Admin indisponível em $baseUrl');
  }

  Future<List<GatewayLogModel>> listarLogsGateway({
    int page = 0,
    int size = 15,
  }) async {
    final uri = Uri.parse('$baseUrl/gateway/admin/logs?page=$page&size=$size');
    final res = await _client
        .get(uri, headers: _headers(includeAdminKey: true))
        .timeout(const Duration(seconds: 4));
    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final List content = data is Map
          ? (data['content'] as List? ?? [])
          : (data as List? ?? []);
      return content
          .map((e) => GatewayLogModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw Exception('Logs do Gateway indisponíveis em $baseUrl');
  }

  String _extractErrorMessage(http.Response res, String fallback) {
    try {
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      if (body is Map) {
        return '${body['message'] ?? body['error'] ?? fallback} (HTTP ${res.statusCode})';
      }
    } catch (_) {}
    return '$fallback (HTTP ${res.statusCode})';
  }
}
