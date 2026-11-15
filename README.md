# Sistema de Achados e Perdidos (UDESC CCT) — Aplicativo Mobile Flutter

Aplicativo multiplataforma desenvolvido em **Flutter (Dart)** integrado ao ecossistema de microsserviços do repositório [`maddumuller/achados-perdidos`](https://github.com/maddumuller/achados-perdidos) e fielmente baseado nos 5 protótipos de alta fidelidade da UDESC.

---

## 1. Requisitos Funcionais (RF)

| Código | Requisito Funcional | Microsserviço / Persistência |
| :--- | :--- | :--- |
| **RF01** | **Explorar Catálogo de Pertences**: Listar todos os pertences achados e perdidos em `ListView` com foto, status (`Disponível`, `Reservado`, `Devolvido`), data de registro e localização no campus. | `GET /api/itens` (`item-service`) + Cache Local |
| **RF02** | **Busca e Filtragem Multicritério**: Filtrar itens em tempo real por palavra-chave (nome, descrição ou bloco/sala), por chips de status (`Todos`, `Disponíveis`, `Reservados`, `Devolvidos`), categoria acadêmica e tipo (`Encontrei` / `Perdi`). | `CatalogoScreen` |
| **RF03** | **Cadastro de Pertence Encontrado ou Perdido**: Permitir o registro de novos itens com seleção de foto/ilustração, nome, categoria acadêmica, local, data aproximada (`DatePicker`) e detalhes distintivos. | `POST /api/itens` (`item-service`) |
| **RF04** | **Rascunhos Offline e Sincronização em Lote (Offline-First)**: Permitir salvar cadastros como rascunho no dispositivo quando sem rede e sincronizá-los posteriormente com um toque (`Sincronizar Rascunhos Agora`). | `SharedPreferences` + `POST /api/itens` |
| **RF05** | **Visualização de Detalhes e Local de Custódia**: Exibir foto original ampliada, descrição completa, data por extenso e o setor de custódia com horário de atendimento na UDESC. | `GET /api/itens/{id}` (`DetalhesItemScreen`) |
| **RF06** | **Reivindicação de Posse (Abertura de Ocorrência / Saga)**: Permitir que o estudante reivindique um item disponível descrevendo características comprovatórias (mínimo de 20 caracteres conforme `RN-O1`) e anexando comprovante opcional. | `POST /api/ocorrencias` (`ocorrencia-service`) |
| **RF07** | **Acompanhamento de Ocorrências com Stepper de Progresso**: Listar ocorrências separadas em `Em Andamento` e `Concluídas`, exibindo stepper visual (`Solicitado` → `Em Análise` → `Pronto`) e permitindo cancelamento com compensação automática da Saga (`ocorrencia.cancelada`). | `GET /api/ocorrencias/meus` e `POST /api/ocorrencias/{id}/cancelar` |
| **RF08** | **Emissão de Voucher Digital com QR Code e Linha do Tempo da Saga**: Exibir código de retirada (`Voucher`) com QR Code para apresentação na portaria e histórico detalhado de transições (`ocorrencia_historico`). | `GET /api/ocorrencias/{id}/historico` (`VoucherRetiradaScreen`) |
| **RF09** | **Triagem Administrativa (Aprovar, Recusar e Confirmar Devolução)**: Permitir que o perfil de triagem (`ADMIN`) avalie justificativas pendentes, aprove retiradas (`EM_ANALISE → APROVADA`), recuse com motivo (`RN-O4`, liberando o item) ou confirme a devolução física (`APROVADA → DEVOLVIDA`). | `POST /api/ocorrencias/{id}/aprovar`, `/rejeitar` e `/devolucao` |
| **RF10** | **Autenticação JWT, Gestão de Usuários e Monitoramento do API Gateway**: Realizar login/cadastro JWT (`auth-service`), gerenciar papéis (`USER`/`ADMIN`), ativar/desativar contas (bloqueio em cascata via `usuario.desativado`) e consultar rotas/logs do `api-gateway`. | `/api/auth/**` e `/gateway/admin/**` |

---

## 2. Tecnologia de Desenvolvimento

- **Framework**: **Flutter 3 / Dart 3** (Material Design 3 customizado com a identidade visual institucional UDESC `#0038A8`).
- **Comunicação HTTP REST**: Pacote `http` (`lib/services/api_service.dart`) configurado para consumir:
  - **API Gateway Local (`http://localhost:8080` / `http://10.0.2.2:8080`)**
  - **Microsserviços Diretos (`item-service :8081`, `ocorrencia-service :8082`, `auth-service :8081`)**
  - **Ambientes Cloud Render (`https://auth-service-dev-4ru3.onrender.com` e `https://auth-service-homol-1hvy.onrender.com`)**
- **Persistência de Dados Local (Offline-First)**: Pacote `shared_preferences` (`lib/services/app_controller.dart`) garantindo persistência de itens, ocorrências, rascunhos offline, sessão JWT e preferências do usuário.

---

## 3. Estrutura de Telas (7 Telas Implementadas)

1. **`CatalogoScreen` (`lib/screens/catalogo_screen.dart`) — Protótipo 1**:
   - Busca textual, modal de filtros avançados, chips horizontais de status, `ListView.separated` de pertences com pull-to-refresh e `FloatingActionButton` (`+ Cadastrar`).
2. **`CadastrarItemScreen` (`lib/screens/cadastrar_item_screen.dart`) — Protótipo 2**:
   - Seletor `Encontrei` / `Perdi`, galeria de fotos acadêmicas, formulário validado com `DropdownButtonFormField` e `DatePicker`, e chave `Salvar rascunho offline`.
3. **`DetalhesItemScreen` (`lib/screens/detalhes_item_screen.dart`) — Protótipo 3**:
   - Foto em destaque com badges sobrepostos, card `LOCAL DE CUSTÓDIA`, formulário `Este item pertence a você?` com validação `RN-O1` (mín. 20 caracteres) e anexo de comprovante.
4. **`OcorrenciasScreen` (`lib/screens/ocorrencias_screen.dart`) — Protótipo 4**:
   - Abas `Em Andamento` e `Concluídas`, stepper de 3 etapas (`Solicitado` → `Em Análise` → `Pronto`), cancelamento de solicitação e card verde de `Instrução de Coleta`.
5. **`VoucherRetiradaScreen` (`lib/screens/voucher_retirada_screen.dart`) — Tela Extra (Voucher & Saga)**:
   - QR Code digital desenhado via `CustomPainter`, código de retirada, dados do solicitante, confirmação de entrega física e linha do tempo completa do `ocorrencia_historico`.
6. **`AjustesScreen` (`lib/screens/ajustes_screen.dart`) — Protótipo 5**:
   - Perfil do usuário (`Lucas Menezes`), contadores estatísticos (`Cadastrados`, `Em Análise`, `Devoluções`), seção `Sincronização & Offline` com envio de rascunhos, seção `Aprovações Pendentes (Perfil Triagem)` (`Recusar` / `Aprovar Retirada`) e `Preferências` (`Limpar Cache`).
7. **`AuthAdminScreen` (`lib/screens/auth_admin_screen.dart`) — Tela Extra (Auth JWT, Usuários & Gateway)**:
   - Login/Cadastro JWT (`auth-service`), administração de usuários (`PATCH /api/auth/users/{id}/status` com bloqueio em cascata), troca de ambiente (Docker Local vs Render Cloud) e visualização de rotas e logs de auditoria do `api-gateway`.

---

## 4. Como Executar

```bash
flutter pub get
flutter run
```
