# Sistema de Achados e Perdidos (UDESC CEAVI) — Aplicativo Mobile Flutter (100% Online)

Aplicativo multiplataforma desenvolvido em **Flutter (Dart)** utilizando o cliente HTTP **`dio` (`package:dio/dio.dart`)** com `InterceptorsWrapper` para integração **100% online** via REST/JSON ao ecossistema de microsserviços do repositório [`maddumuller/achados-perdidos`](https://github.com/maddumuller/achados-perdidos).

---

## 1. Perfis de Acesso no Login (`LoginScreen`)

O aplicativo inicia em uma **Tela de Login dedicada** ([login_screen.dart](lib/screens/login_screen.dart)) que diferencia claramente os dois perfis de uso na API (`auth-service`):

1. **Perfil Aluno (`USER`) — Peracio Zacchi**:
   - **Nome**: `Peracio Zacchi`
   - **E-mail**: `peracio.zacchi@edu.udesc.br` (Senha: `Peracio@1234`)
   - **Matrícula**: `2023104921 • Eng. de Software CEAVI`
   - **Como funciona na API**: Ao clicar em **"Entrar como Aluno (Peracio Zacchi)"**, o app autentica em `POST /api/auth/login` (ou registra automaticamente a conta em `POST /api/auth/register` caso o banco H2 do `auth-service` tenha acabado de subir limpo) e recebe o token **JWT** assinado.
   - **Permissões**: Consultar o catálogo (`GET /api/itens`), cadastrar pertences encontrados/perdidos (`POST /api/itens`), reivindicar posse (`POST /api/ocorrencias` + `PATCH /itens/{id}/status`) e emitir o Voucher de retirada com QR Code.

2. **Perfil Administrador (`ADMIN`) — Triagem UDESC**:
   - **Nome**: `Administrador UDESC (Triagem)`
   - **E-mail**: `admin@achados.local` (Senha padrão do seed: `Admin@1234`)
   - **Como funciona na API**: Autentica em `POST /api/auth/login` no `auth-service` e recebe o JWT com papel `ADMIN`.
   - **Permissões**: Avaliar as solicitações de retirada em **Aprovações Pendentes (Triagem)**, podendo **Aprovar Retirada** (`POST /api/ocorrencias/{id}/aprovar`), **Recusar** (`POST /api/ocorrencias/{id}/rejeitar` + liberação do item para `DISPONIVEL`), **Confirmar Entrega Física** (`POST /api/ocorrencias/{id}/devolucao` + `PATCH /itens/{id}/status` para `DEVOLVIDO`), além de gerenciar usuários (`GET /api/auth/users`) e rotas/logs do `api-gateway` (`/gateway/admin/routes` e `/gateway/admin/logs`).

---

## 2. Onde Estão as Informações no Backend (`achados-perdidos`)?

Todas as informações exibidas e alteradas pelo aplicativo vêm diretamente dos **4 microsserviços** do repositório [`maddumuller/achados-perdidos`](https://github.com/maddumuller/achados-perdidos):

| Microsserviço | Porta / URL | Banco de Dados | Endpoints Consumidos pelo App Flutter |
| :--- | :--- | :--- | :--- |
| **`api-gateway`** | `http://localhost:8080` | H2 (`/data/gatewaydb`) | Roteia `/api/auth/**`, `/api/itens/**`, `/api/ocorrencias/**`, valida JWT e expõe `/gateway/admin/routes` e `/gateway/admin/logs` (`X-Admin-Key: admin-dev-key`). |
| **`auth-service`** | `http://localhost:8080/api/auth` ou Render `https://auth-service-dev-4ru3.onrender.com` | H2 (`/data/authdb`) | `POST /api/auth/login`, `POST /api/auth/register`, `GET /api/auth/me`, `GET /api/auth/users`, `PATCH /api/auth/users/{id}/role` e `PATCH /api/auth/users/{id}/status`. |
| **`item-service`** | `http://localhost:8080/api/itens` e `http://localhost:8081/itens` | **PostgreSQL 17** (`itens_db` na porta `5433`) | `GET /itens` (lista catálogo), `POST /itens` (cadastra pertence), `GET /itens/{id}` e `PATCH /itens/{id}/status` (`DISPONIVEL`, `RESERVADO`, `DEVOLVIDO`). |
| **`ocorrencia-service`** | `http://localhost:8080/api/ocorrencias` e `http://localhost:8082/api/ocorrencias` | H2 (`/data/ocorrenciadb`) + **RabbitMQ** (`achados.events`) | `POST /api/ocorrencias`, `GET /api/ocorrencias/meus`, `GET /api/ocorrencias`, `GET /api/ocorrencias/{id}/historico`, `/aprovar`, `/rejeitar`, `/devolucao` e `/cancelar`. |

---

## 3. Requisitos Funcionais (RF)

- **RF01 — Login e Troca de Perfil JWT Online**: Autenticação real com token Bearer JWT diferenciando visualmente **Aluno (`Peracio Zacchi`)** e **Administrador (`admin@achados.local`)**.
- **RF02 — Catálogo de Pertences Online (`ListView`)**: Consulta em tempo real os itens persistidos no PostgreSQL do `item-service`, com busca textual e filtros por status (`Todos`, `Disponíveis`, `Reservados`, `Devolvidos`) e categoria.
- **RF03 — Cadastro Online de Pertences**: Envia `POST /api/itens` diretamente para o `item-service` com nome, categoria acadêmica, localização, data (`DatePicker`), foto/ilustração e descrição.
- **RF04 — Detalhes do Item e Local de Custódia**: Exibe foto original ampliada, descrição completa, setor de custódia e formulário de reivindicação.
- **RF05 — Reivindicação de Posse e Reserva Online**: Registra a solicitação com justificativa validada (mín. 20 caracteres conforme `RN-O1`) e reserva o item no banco PostgreSQL (`PATCH /itens/{id}/status` → `RESERVADO`).
- **RF06 — Acompanhamento de Ocorrências com Stepper**: Exibe etapas (`Solicitado` → `Em Análise` → `Pronto`), permite cancelamento (restaurando o item para `DISPONIVEL`) e emissão de Voucher QR Code.
- **RF07 — Triagem Administrativa (`ADMIN`)**: Permite ao Administrador aprovar ou recusar solicitações de retirada feitas pelo aluno **Peracio Zacchi** e confirmar a entrega presencial (`DEVOLVIDO`).

---

## 4. Como Executar

1. Suba o backend do repositório `achados-perdidos` com Docker Compose:
   ```bash
   docker compose up -d --build
   ```
2. Execute o aplicativo Flutter:
   ```bash
   flutter pub get
   flutter run
   ```
