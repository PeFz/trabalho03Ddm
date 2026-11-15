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
      name: 'Docker Compose Local (Gateway :8080)',
      gatewayBaseUrl: 'http://localhost:8080',
      itemDirectUrl: 'http://localhost:8081',
      ocorrenciaDirectUrl: 'http://localhost:8082',
    ),
    BackendEnvironment(
      name: 'Android Emulador (10.0.2.2:8080)',
      gatewayBaseUrl: 'http://10.0.2.2:8080',
      itemDirectUrl: 'http://10.0.2.2:8081',
      ocorrenciaDirectUrl: 'http://10.0.2.2:8082',
    ),
    BackendEnvironment(
      name: 'Cloud Render DEV (auth-service-dev-4ru3)',
      gatewayBaseUrl: 'https://auth-service-dev-4ru3.onrender.com',
      itemDirectUrl: 'http://localhost:8081',
      ocorrenciaDirectUrl: 'http://localhost:8082',
    ),
    BackendEnvironment(
      name: 'Cloud Render HOMOL (auth-service-homol-1hvy)',
      gatewayBaseUrl: 'https://auth-service-homol-1hvy.onrender.com',
      itemDirectUrl: 'http://localhost:8081',
      ocorrenciaDirectUrl: 'http://localhost:8082',
    ),
  ];
}

class ApiService {
  String baseUrl;
  String itemServiceDirectUrl;
  String ocorrenciaServiceDirectUrl;
  String adminKey;
  String? jwtToken;
  UserModel? currentUser;

  final http.Client _client;

  ApiService({
    this.baseUrl = 'http://localhost:8080',
    this.itemServiceDirectUrl = 'http://localhost:8081',
    this.ocorrenciaServiceDirectUrl = 'http://localhost:8082',
    this.adminKey = 'admin-dev-key',
    this.jwtToken,
    this.currentUser,
    http.Client? client,
  }) : _client = client ?? http.Client();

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
  // 1. HEALTH CHECK (/actuator/health)
  // ===========================================================================
  Future<bool> checkHealth() async {
    try {
      final uri = Uri.parse('$baseUrl/actuator/health');
      final res = await _client
          .get(uri, headers: _headers())
          .timeout(const Duration(seconds: 4));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      // Tenta também o item-service direto se o gateway não responder
      try {
        final uri = Uri.parse('$itemServiceDirectUrl/actuator/health');
        final res = await _client
            .get(uri)
            .timeout(const Duration(seconds: 3));
        return res.statusCode >= 200 && res.statusCode < 300;
      } catch (_) {
        return false;
      }
    }
  }

  // ===========================================================================
  // 2. AUTH SERVICE (/api/auth/...)
  // ===========================================================================
  Future<({String token, UserModel user})> login(
    String email,
    String senha,
  ) async {
    final uri = Uri.parse('$baseUrl/api/auth/login');
    final res = await _client
        .post(
          uri,
          headers: _headers(),
          body: jsonEncode({'email': email.trim(), 'senha': senha}),
        )
        .timeout(const Duration(seconds: 6));

    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final token = (data['accessToken'] ?? '').toString();
      final userMap = Map<String, dynamic>.from(data['user'] as Map? ?? {});
      final user = UserModel.fromJson(userMap);
      jwtToken = token;
      currentUser = user;
      return (token: token, user: user);
    }
    throw Exception(_extractErrorMessage(res, 'Falha na autenticação'));
  }

  Future<UserModel> register({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final uri = Uri.parse('$baseUrl/api/auth/register');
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
        .timeout(const Duration(seconds: 6));

    if (res.statusCode == 201 || res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return UserModel.fromJson(data);
    }
    throw Exception(_extractErrorMessage(res, 'Erro ao cadastrar usuário'));
  }

  Future<UserModel> getMe() async {
    final uri = Uri.parse('$baseUrl/api/auth/me');
    final res = await _client
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 5));

    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return UserModel.fromJson(data);
    }
    throw Exception(_extractErrorMessage(res, 'Não foi possível obter perfil'));
  }

  Future<void> changePassword({
    required String senhaAtual,
    required String novaSenha,
  }) async {
    final uri = Uri.parse('$baseUrl/api/auth/me/password');
    final res = await _client
        .put(
          uri,
          headers: _headers(),
          body: jsonEncode({
            'senhaAtual': senhaAtual,
            'novaSenha': novaSenha,
          }),
        )
        .timeout(const Duration(seconds: 5));

    if (res.statusCode != 204 && res.statusCode != 200) {
      throw Exception(_extractErrorMessage(res, 'Erro ao alterar senha'));
    }
  }

  Future<List<UserModel>> listUsersAdmin({int page = 0, int size = 20}) async {
    final uri = Uri.parse('$baseUrl/api/auth/users?page=$page&size=$size');
    final res = await _client
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 5));

    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final List content = data is Map ? (data['content'] as List? ?? []) : (data as List? ?? []);
      return content
          .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw Exception(_extractErrorMessage(res, 'Erro ao listar usuários'));
  }

  Future<UserModel> updateUserRole(String userId, RoleUsuario role) async {
    final uri = Uri.parse('$baseUrl/api/auth/users/$userId/role');
    final res = await _client
        .patch(
          uri,
          headers: _headers(),
          body: jsonEncode({'role': role.name}),
        )
        .timeout(const Duration(seconds: 5));

    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return UserModel.fromJson(data);
    }
    throw Exception(_extractErrorMessage(res, 'Erro ao atualizar papel'));
  }

  Future<UserModel> updateUserStatus(String userId, bool ativo) async {
    final uri = Uri.parse('$baseUrl/api/auth/users/$userId/status');
    final res = await _client
        .patch(
          uri,
          headers: _headers(),
          body: jsonEncode({'ativo': ativo}),
        )
        .timeout(const Duration(seconds: 5));

    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return UserModel.fromJson(data);
    }
    throw Exception(_extractErrorMessage(res, 'Erro ao atualizar status'));
  }

  // ===========================================================================
  // 3. ITEM SERVICE (/api/itens no Gateway ou /itens no item-service :8081)
  // ===========================================================================
  Future<List<ItemPertence>> listarItens() async {
    // Tenta via Gateway (/api/itens) e faz fallback automático para item-service (:8081/itens)
    final urls = [
      '$baseUrl/api/itens',
      '$itemServiceDirectUrl/itens',
    ];

    for (final url in urls) {
      try {
        final res = await _client
            .get(Uri.parse(url), headers: _headers())
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
          return list
              .map((e) => ItemPertence.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {
        // Tenta o próximo endpoint
      }
    }
    throw Exception('Serviço de itens offline');
  }

  Future<ItemPertence> cadastrarItem(ItemPertence item) async {
    final urls = [
      '$baseUrl/api/itens',
      '$itemServiceDirectUrl/itens',
    ];

    for (final url in urls) {
      try {
        final res = await _client
            .post(
              Uri.parse(url),
              headers: _headers(),
              body: jsonEncode(item.toBackendJson()),
            )
            .timeout(const Duration(seconds: 5));
        if (res.statusCode == 201 || res.statusCode == 200) {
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
    throw Exception('Não foi possível publicar no servidor');
  }

  Future<ItemPertence> atualizarStatusItem(int id, StatusItem novoStatus) async {
    final urls = [
      '$baseUrl/api/itens/$id/status',
      '$itemServiceDirectUrl/itens/$id/status',
    ];

    for (final url in urls) {
      try {
        final res = await _client
            .patch(
              Uri.parse(url),
              headers: _headers(),
              body: jsonEncode(novoStatus.name),
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final map =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          return ItemPertence.fromJson(map);
        }
      } catch (_) {}
    }
    throw Exception('Falha ao atualizar status do item');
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
        }
      } catch (_) {}
    }
    throw Exception('Serviço de ocorrências indisponível');
  }

  Future<List<OcorrenciaModel>> listarMinhasOcorrencias({
    StatusOcorrencia? status,
  }) async {
    final query = status != null ? '?status=${status.name}&page=0&size=50' : '?page=0&size=50';
    final urls = [
      '$baseUrl/api/ocorrencias/meus$query',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias/meus$query',
    ];

    for (final url in urls) {
      try {
        final res = await _client
            .get(Uri.parse(url), headers: _headers())
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final content = data['content'] as List? ?? [];
          return content
              .map((e) => OcorrenciaModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }
    throw Exception('Serviço de ocorrências offline');
  }

  Future<List<OcorrenciaModel>> listarTodasOcorrenciasAdmin({
    StatusOcorrencia? status,
  }) async {
    final query = status != null ? '?status=${status.name}&page=0&size=50' : '?page=0&size=50';
    final urls = [
      '$baseUrl/api/ocorrencias$query',
      '$ocorrenciaServiceDirectUrl/api/ocorrencias$query',
    ];

    for (final url in urls) {
      try {
        final res = await _client
            .get(Uri.parse(url), headers: _headers())
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final content = data['content'] as List? ?? [];
          return content
              .map((e) => OcorrenciaModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }
    throw Exception('Serviço de ocorrências offline');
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
              .map((e) => OcorrenciaHistoricoModel.fromJson(
                  Map<String, dynamic>.from(e)))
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
              body: jsonEncode({'observacao': observacao ?? 'Aprovada pela triagem UDESC'}),
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          return OcorrenciaModel.fromJson(
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }
    throw Exception('Servidor offline ao aprovar');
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
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          return OcorrenciaModel.fromJson(
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }
    throw Exception('Servidor offline ao rejeitar');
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
                'observacao': observacao ?? 'Entregue presencialmente mediante documento',
              }),
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          return OcorrenciaModel.fromJson(
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }
    throw Exception('Servidor offline ao confirmar devolução');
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
              body: jsonEncode({'motivo': motivo ?? 'Cancelado pelo solicitante'}),
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          return OcorrenciaModel.fromJson(
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }
    throw Exception('Servidor offline ao cancelar');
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
    throw Exception('Gateway Admin indisponível');
  }

  Future<List<GatewayLogModel>> listarLogsGateway({int page = 0, int size = 15}) async {
    final uri = Uri.parse('$baseUrl/gateway/admin/logs?page=$page&size=$size');
    final res = await _client
        .get(uri, headers: _headers(includeAdminKey: true))
        .timeout(const Duration(seconds: 4));
    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final List content = data is Map ? (data['content'] as List? ?? []) : (data as List? ?? []);
      return content
          .map((e) => GatewayLogModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw Exception('Logs do Gateway indisponíveis');
  }

  String _extractErrorMessage(http.Response res, String fallback) {
    try {
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      if (body is Map) {
        return (body['message'] ?? body['error'] ?? fallback).toString();
      }
    } catch (_) {}
    return '$fallback (HTTP ${res.statusCode})';
  }
}
