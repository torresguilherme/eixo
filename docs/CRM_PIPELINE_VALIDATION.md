# CRM Pipeline — Relatório de Validação Técnica

| Campo | Valor |
|---|---|
| Produto | Chatwoot **4.20.2** — Enterprise Edition |
| Escopo | CRM Pipeline, **Fases 1, 2 e 3** (não inclui Fase 4) |
| Data da validação | 30/11/2026 |
| Ambiente | WSL2 (Ubuntu 26.04) + Docker Desktop; PostgreSQL 16 (pgvector) + Redis + Sidekiq |
| Resultado global | **APROVADO** (com as limitações declaradas na seção 9) |
| Git | Nenhum commit/push realizado durante esta validação |

Documento complementar: [`CRM_PIPELINE_ARCHITECTURE.md`](./CRM_PIPELINE_ARCHITECTURE.md).

> **Natureza deste documento.** Os números de teste (seções 6 e 8) foram obtidos de execuções reais em
> containers. A validação das migrations (seção 8) usou o **caminho realista de upgrade** em banco
> descartável, pois o *replay do zero* está bloqueado por uma migration upstream (ver seção 9).

---

## 1. Escopo validado

- Fase 1 — Pipelines e estágios.
- Fase 2 — Deals e ciclo de vida (`create`, `move`, `close`, `reopen`, `update`, `destroy`).
- Fase 3 — Histórico de estágios, motivos de perda, vínculo com conversas e dashboard (Overview).

Fora de escopo por decisão do projeto: **Fase 4** (não iniciada) e qualquer funcionalidade além do CRM.

---

## 2. Arquitetura implementada

Resumo (detalhes em [`CRM_PIPELINE_ARCHITECTURE.md`](./CRM_PIPELINE_ARCHITECTURE.md)):

- Implementação no núcleo (`app/`: models, services, controllers, policies, views), disponível em
  toda instalação self-hosted, com ou sem `enterprise/`. Cada módulo é ligado por conta pela feature flag.
- Associações nos models do núcleo via concerns (`AccountBusinessModules`, `ContactBusinessModules`,
  `UserBusinessModules`) e diretamente em `Company` e `Conversation`.
- Até a versão 0.3.0 o código ficava sob `enterprise/`; ele foi movido para o núcleo (ver CHANGELOG).
- Rotas dentro de `if ChatwootApp.enterprise?` em `config/routes.rb`.
- Frontend Vue 3 sob `app/javascript/dashboard/{api,stores,helper,composables,routes}/crm`.
- Atrás da feature flag de conta `crm_pipeline` (`config/features.yml`, `column: feature_flags_ext_1`).

---

## 3. Modelagem e relacionamentos

Seis tabelas novas (todas com `account_id` para isolamento). Sem chaves estrangeiras no banco — a
integridade referencial é garantida pelas **validações de modelo** (decisão de projeto explícita).

### `pipelines`
- Colunas: `name` (not null), `description`, `is_default` (default `false`), `position` (default `0`),
  `account_id` (not null), timestamps.
- Índices: `(account_id, name)` **UNIQUE**, `(account_id, position)`.
- `has_many :pipeline_stages, dependent: :destroy_async`; `has_many :deals, dependent: nil`
  (deals nunca são removidos ao excluir o pipeline; um `before_destroy :ensure_no_deals` aborta a exclusão
  enquanto houver deals).

### `pipeline_stages`
- Colunas: `account_id`, `pipeline_id` (not null), `name` (not null), `position` (default `0`),
  `stage_type` (int, default `0` = `open`; `won=1`, `lost=2`), `probability` (int, 0–100, opcional), `color`.
- Índices: `(pipeline_id, position)`, `(account_id, stage_type)`.
- `has_many :deals, dependent: nil` + `before_destroy :ensure_no_deals`.
- Validações: nome, probedade numérica 0–100, e `pipeline_belongs_to_account`. `#deal_status` deriva o
  status do deal a partir do tipo do estágio.

### `deals`
- Colunas: `account_id`, `pipeline_id`, `pipeline_stage_id` (not null), `contact_id`, `company_id`,
  `assignee_id`, `lost_reason_id`, `name` (not null), `value` (`decimal(14,2)`, default 0, not null),
  `currency`, `probability`, `expected_close_date` (date), `status` (int, default `0`; `open=0`,`won=1`,
  `lost=2`), `loss_note`, `position` (default 0), `source`, `custom_attributes` (jsonb, default `{}`),
  `last_activity_at`.
- Índices: `account_id`; `(account_id, status)`; `(account_id, assignee_id)`; `(account_id, contact_id)`;
  `(account_id, expected_close_date)`; **`(account_id, pipeline_id, pipeline_stage_id, position)`**
  (composto, para ordenação do Kanban); `assignee_id`; `company_id`; `contact_id`; `lost_reason_id`;
  `pipeline_id`; `pipeline_stage_id`.
- Validações: nome; `value` ≥ 0; `probability` 0–100; associações na mesma conta;
  estágio pertencente ao mesmo pipeline do deal; **`lost_reason` obrigatório quando `status = lost`**.

### `deal_stage_changes` (histórico append-only)
- Colunas: `account_id`, `deal_id` (not null), `from_stage_id`, `to_stage_id`, `changed_by_id`,
  `from_status`, `to_status`, `note`, `changed_at` (not null).
- Índice: `(account_id, deal_id, changed_at)`.
- `scope :chronological`. Apenas validação de mesma conta.

### `deal_loss_reasons`
- Colunas: `account_id`, `name` (not null), `position` (default 0).
- Índice: `(account_id, name)` **UNIQUE**.
- `has_many :deals, dependent: :nullify, foreign_key: :lost_reason_id`.

### `deal_conversations`
- Colunas: `account_id`, `deal_id`, `conversation_id` (not null).
- Índice: `(deal_id, conversation_id)` **UNIQUE**.
- Validação de mesma conta e de contato coincidente (quando ambos existem).

---

## 4. APIs e serviços

### Serviços (`app/services/crm_pipeline/deals/`)

| Serviço | Responsabilidade |
|---|---|
| `CreateService` | Cria o deal; deriva `status`/`probability` do estágio; escopa todos os lookups pela conta. |
| `UpdateService` | Atualiza apenas campos de conteúdo (exclui `status`/`pipeline`/`stage`, que só mudam por `move`/`close`/`reopen`). |
| `MoveStageService` | Move entre estágios (mesmo pipeline) dentro de `with_lock`; atualiza status/probabilidade e grava `DealStageChange`. |
| `CloseService` | Fecha como `won`/`lost` (lost exige motivo); grava histórico de mudança de status. |
| `ReopenService` | Reabre deal fechado (estágio alvo ou primeiro estágio aberto); limpa motivo de perda; grava histórico. |
| `AssociateConversationService` | Cria o vínculo `DealConversation` (conversa escopada pela conta). |
| `DissociateConversationService` | Remove o vínculo. |

### Endpoints

Ver a tabela completa em
[`CRM_PIPELINE_ARCHITECTURE.md#8-mapa-de-endpoints`](./CRM_PIPELINE_ARCHITECTURE.md).
Resumo: CRUD de `pipelines`, `pipeline_stages`, `deals`; ações `move`/`close`/`reopen`; vínculo de
`deal_conversations`; `deal_loss_reasons#index`.

### Códigos de status mapeados (verificados em execução real via HTTP)

| Situação | Status |
|---|---|
| Feature flag desligada | 401 |
| Sem permissão (ex.: agente criando pipeline) | 401 |
| Recurso inexistente / de outra conta | 404 |
| Payload inválido (JSON malformado, param ausente) | 422 |
| Regra de negócio violada (`lost` sem motivo, mover deal fechado, excluir pipeline com deals) | 422 |
| Operação válida | 200 |

---

## 5. Políticas de autorização e isolamento multi-tenant

- **Pundit:** `DealPolicy` (index/show/create/update/move/close/reopen = *member*; `destroy` = admin),
  `PipelinePolicy` e `PipelineStagePolicy` (leitura = *member*; escrita = **admin**),
  `DealConversationPolicy` (member), `DealLossReasonPolicy` (index = member).
- **Feature gate:** `Concerns::CrmPipelineFeatureGate` → 401 quando a flag está desligada.
- **Isolamento:** escopo por `Current.account` em todas as queries; validações
  `associations_must_belong_to_account` em `Deal`, `DealStageChange` e `DealConversation`; lookups sempre
  via `account.<assoc>.find` (ids de outra conta → 404).
- **Verificado:** acesso a deal de outra conta → 404; criação referenciando pipeline/estágio/contato de
  outra conta → 404; listagem na conta errada → 200 vazio. Agente não cria pipeline/estágio e não exclui
  deal/pipeline (401); admin exclui.

---

## 6. Estratégia de testes (automáticos)

### Backend — RSpec
22 arquivos de especificação dedicados ao CRM:

- **Models (6):** `deal`, `pipeline`, `pipeline_stage`, `deal_stage_change`, `deal_loss_reason`,
  `deal_conversation`.
- **Policies (4):** `deal`, `pipeline`, `pipeline_stage`, `deal_conversation`.
- **Services (7):** `create`, `update`, `move_stage`, `close`, `reopen`, `associate_conversation`,
  `dissociate_conversation`.
- **Controllers (5):** `deals`, `pipelines`, `pipeline_stages`, `deal_conversations`,
  `deal_loss_reasons`.
- **Factories (6):** `pipelines`, `pipeline_stages`, `deals`, `deal_stage_changes`, `deal_loss_reasons`,
  `deal_conversations`.

Cobrem caminho de sucesso, permissões, transições de ciclo de vida, validações de conta e erros.

### Frontend — Vitest
12 arquivos: stores (`pipelines`, `deals`, `dealLossReasons`), helpers (`dealFormatters`, `dealMetrics`,
`dealPayload`) e componentes (`MetricCard`, `KanbanColumn`, `KanbanBoard`, `DealStatusBadge`, `DealForm`,
`DealCard`).

---

## 7. Frontend Vue 3

Ver [`CRM_PIPELINE_ARCHITECTURE.md`](./CRM_PIPELINE_ARCHITECTURE.md#3-organização-do-frontend-vue-3).
Páginas: Overview, Pipeline (Kanban), Deals (lista + filtros), Deal (detalhe com abas
Details/Conversations/History/Actions) e Settings (pipelines + estágios, admin). Validação de UI real foi
feita com navegador de verdade (login, navegação, renderização do Kanban e listas): **APROVADO**, incluindo
o *gating* de admin (item de Settings oculto para agente e redirecionamento ao acessar a rota direta).

---

## 8. Resultados reais das ferramentas

Todos os comandos foram executados com Rails/RSpec no ambiente `RAILS_ENV=test` (ver aviso na seção 11).

| Ferramenta | Comando (resumo) | Resultado | Status |
|---|---|---|---|
| **RSpec** | `bundle exec rspec <22 specs CRM>` (RAILS_ENV=test) | `191 examples, 0 failures` | **APROVADO** |
| **RuboCop** | `bundle exec rubocop --force-exclusion <app+spec+factories CRM>` | `53 files inspected, no offenses detected` | **APROVADO** |
| **Vitest** | `pnpm exec vitest run <12 specs CRM>` | `Test Files 12 passed (12)` · `Tests 65 passed (65)` | **APROVADO** |
| **ESLint** | `pnpm exec eslint <diretórios CRM>` | exit 0 (0 problemas) | **APROVADO** |

### Validação das seis migrations

Migrations: `20261130133507` … `20261130133512` (pipelines, pipeline_stages, deals, deal_stage_changes,
deal_loss_reasons, deal_conversations).

- **Replay completo a partir do zero:** **NÃO EXECUTADO** — bloqueado por uma migration **upstream não-CRM**
  (`db/migrate/20231211010807_add_cached_labels_list.rb`) que falha com
  `NameError: uninitialized constant ActsAsTaggableOn::Taggable::Cache` (a gem `acts-as-taggable-on 12.0.0`
  expõe apenas `Caching`). Não foi corrigida por estar fora do escopo do CRM.
- **Caminho de upgrade (realista, banco descartável):** partiu-se de uma base carregada por schema **sem** as
  6 tabelas/linhas do CRM; então `db:migrate`:
  - 6/6 migrations executaram de fato (`migrating` → `migrated`), todas `up` no `db:migrate:status`;
  - contagem de tabelas **116 → 122**;
  - **dump final byte-a-byte idêntico** ao `db/schema.rb` do projeto;
  - colunas, defaults e índices conferidos (ex.: `pipelines(account_id,name)` único; composto
    `deals(account_id,pipeline_id,pipeline_stage_id,position)`; `deal_loss_reasons(account_id,name)` único;
    `deal_conversations(deal_id,conversation_id)` único). Apenas PKs, sem FKs — conforme o desenho.

> Observação de ambiente (não-CRM): no Rails 8, `db:migrate` em banco **novo** carrega `db/schema.rb`
> (via `load_schema`) e então não encontra migrations pendentes. Por isso a validação das 6 migrations usou o
> caminho de upgrade sobre uma base existente.

---

## 9. Limitações técnicas conhecidas (declaradas, não ocultadas)

1. **Replay de migrations desde zero impossível neste ambiente** por causa da migration upstream citada
   (seção 8). As migrations do CRM foram validadas pelo caminho de upgrade. *Fora do escopo do CRM.*
2. **`close` altera apenas o status.** Um deal fechado como `won` permanece no **estágio** em que estava
   (podendo ser um estágio aberto). Na UI isso aparece como um card em estágio aberto com o selo “Won”.
3. **`last_activity_at` existe na tabela, mas não é alimentado** pelos serviços do CRM (permanece nulo).
   — **Resolvido na revisão pós-validação (seção 13).**
4. **`DealLossReason` é somente leitura via API** (apenas `index`). A criação de motivos não tem endpoint;
   nos testes, um motivo foi criado diretamente no banco.
5. **Não há endpoint de histórico de `DealStageChange`.** Os registros **são gravados** a cada movimentação,
   mas não há API de consulta. A aba “History” do detalhe exibe apenas marcos derivados do payload do deal
   (criação, estágio atual, última atividade e atualização) e declara essa limitação na própria UI.
   — **Resolvido na revisão pós-validação (seção 13).**
6. **Métricas do Overview são calculadas no cliente** com amostragem limitada a
   `CRM_METRICS_MAX_PAGES = 20` páginas de 25 (`CRM_DEALS_PER_PAGE`); o resultado pode ser parcial e a UI
   sinaliza truncamento (`getMetricsTruncated`).
   — **Resolvido na revisão pós-validação (seção 13).**
7. **O índice de deals não tem filtro server-side de busca textual nem de período.** Os filtros de período
   do dashboard são aplicados no cliente (`filterDealsByPeriod`).
   — **Resolvido na revisão pós-validação (seção 13).**
8. **Sem chaves estrangeiras no banco** (decisão de projeto): a integridade referencial é garantida por
   validações de modelo.
9. **Mailer em desenvolvimento:** o Sidekiq registra `Mail::Sendmail::DeliveryError` para e-mails de
   atribuição de conversa por ausência de SMTP no ambiente — **não é relacionado ao CRM**.

---

## 10. Como executar o projeto localmente

### 10.1 Pré-requisitos
- Ruby na versão de `.ruby-version` (via `rbenv`), Node.js + `pnpm`, PostgreSQL 16 e Redis.
- Ou Docker + Docker Compose (foi o caminho usado nesta validação).

### 10.2 Configuração
```bash
bundle install
pnpm install
cp .env.example .env         # gere um SECRET_KEY_BASE aleatório
```

### 10.3 Banco e execução (caminho nativo)
```bash
bundle exec rails db:prepare
pnpm dev                     # sobe Rails + Vite + Sidekiq (Procfile.dev)
# alternativa: overmind start -f Procfile.dev
```

### 10.4 Execução via Docker Compose (usado na validação)
```bash
docker compose up -d base postgres redis mailhog
docker compose run --rm rails bundle exec rails db:prepare
docker compose up -d rails sidekiq vite
# aplicação em http://localhost:3000
```

> No ambiente de validação, o Postgres foi inicializado por um *override* **externo ao repositório**
> (`POSTGRES_HOST_AUTH_METHOD=trust`, `PGDATA=/data/postgres`), sem editar `docker-compose.yaml`.

### 10.5 Habilitar o CRM em uma conta
```ruby
# console Rails
account = Account.find_by(name: 'Acme Inc')
account.enable_features!('crm_pipeline')
```

### 10.6 Executar os testes
```bash
# Backend (⚠ use RAILS_ENV=test explícito — ver seção 11)
RAILS_ENV=test bundle exec rspec spec/enterprise

# Lint Ruby
bundle exec rubocop <arquivos alterados>

# Frontend
pnpm exec vitest run app/javascript/dashboard/{stores,helper,routes/dashboard}/crm
pnpm exec eslint app/javascript/dashboard/routes/dashboard/crm
```

---

## 11. Aviso operacional importante (armadilha de ambiente)

Ao executar RSpec **dentro de um container já em execução** (`docker compose exec rails …`), o `RAILS_ENV`
herdado é `development`. Como `spec/rails_helper.rb` faz `ENV['RAILS_ENV'] ||= 'test'`, o ambiente **não**
é sobrescrito, o `queue_adapter` vira `Sidekiq` e `perform_enqueued_jobs` deixa de funcionar — o que gera
**falhas fantasma** em testes que dependem de jobs assíncronos (ex.: `dependent: :destroy_async`).

Sempre execute a suíte com o ambiente de teste explícito:
```bash
docker compose run --rm --no-deps -T -e RAILS_ENV=test rails bundle exec rspec <specs>
# ou
RAILS_ENV=test bundle exec rspec <specs>
```

---

## 12. Auditoria final de arquivos

Comparação contra a árvore **upstream** do Chatwoot 4.20.2 (baseline sem o recurso CRM):

| Métrica | Valor |
|---|---|
| Arquivos **novos** (autoria) | **135** |
| Arquivos **modificados** (integração) | **13** |
| **Total autoral** | **148** |
| Arquivos originais **perdidos** | **0** |
| Modificações **acidentais** | **0** |
| Segredos/credenciais de alto sinal | **0** |
| Literais do ambiente de validação no repositório | **0** |

Os 13 arquivos modificados são apenas pontos de integração:

- Frontend: `featureFlags.js`, `components-next/sidebar/Sidebar.vue`,
  `routes/dashboard/dashboard.routes.js`.
- Backend/config: `config/features.yml`, `config/locales/en.yml`, `config/routes.rb`, `db/schema.rb`,
  `enterprise/app/models/enterprise/concerns/{account,company,contact,conversation}.rb`.
- Specs de modelo Enterprise: `spec/enterprise/models/{account_spec,conversation_spec}.rb`.

### Alterações de lint (17 arquivos, apenas estilo/estrutura — sem mudança de comportamento)

- **Ruby produção (3):** `deals_controller.rb` (extração de `FILTERABLE_PARAMS`, refatoração de
  `fetch_deals` em `base_deals`/`filter_deals`, `closable_status?`), `pipeline.rb` e `pipeline_stage.rb`
  (`has_many :deals, dependent: nil`).
- **Ruby specs (6):** `pipeline_spec.rb`, `pipeline_stage_spec.rb` (`described_class`);
  `deal_conversations_controller_spec.rb`, `dissociate_conversation_service_spec.rb` (`let!` → `before`);
  `move_stage_service_spec.rb`, `reopen_service_spec.rb` (exemplos divididos, todas as asserções mantidas).
- **JavaScript (8):** formatação Prettier em `api/crm/pipelineStages.js`, `helper/crm/dealMetrics.js`,
  `helper/crm/specs/dealMetrics.spec.js`, `helper/crm/specs/dealPayload.spec.js`, `stores/crm/deals.js`,
  `stores/crm/pipelines.js`, `stores/crm/specs/deals.spec.js`; remoção do import morto `axios` em
  `api/crm/pipelines.js`.

### Segredos e arquivos sensíveis

- A varredura dos 148 arquivos autorais não encontrou chaves privadas, chaves de nuvem ou tokens de alto
  sinal. As ocorrências genéricas são rótulos de i18n (`Password`, “OpenAI API key is invalid…”), não
  credenciais.
- Nenhum literal do ambiente de validação (senha de teste, e-mail de super admin, `SECRET_KEY_BASE=…`) foi
  encontrado no repositório.
- `.env` está listado no `.gitignore` (linha 31) e **não** é versionável; existe apenas no diretório de
  execução em WSL, não no repositório canônico.
- Logs de execução (`log/*.log`) são artefatos de runtime cobertos pelo `.gitignore`.

---

## 13. Revisão pós-validação — correções aplicadas

Após a validação original, foi feita uma revisão do CRM que corrigiu as limitações 3, 5, 6 e 7 da seção 9
e adicionou persistência de reordenação, validação de moeda e unicidade de pipeline padrão. As seções 1–12
acima permanecem como o **retrato histórico** da validação; esta seção descreve o estado atual.

### Backend

1. **Métricas no servidor.** Novo `CrmPipeline::Deals::SummaryService` e `GET /deals/summary`
   (`deals#summary`, policy `summary?`). Agrega contagens, valores, taxa de conversão, valor ponderado e
   breakdowns por estágio/responsável via queries de banco. O escopo é **sempre uma moeda** (`currency`
   explícita ou a dominante); `mixed_currency`/`available_currencies` avisam o cliente, e valores de moedas
   diferentes nunca são somados. Substitui a agregação por amostragem no cliente (limitação 6).
2. **Busca e período no servidor.** O `deals#index` passa a aceitar `q` (ILIKE case-insensitive sobre
   nome do deal, contato e empresa, com `sanitize_sql_like`) e `from`/`to` (filtro por `created_at`, limites
   de dia inclusivos; datas inválidas → `422`). Os filtros de período do dashboard deixam de ser aplicados
   no cliente (limitação 7).
3. **Histórico de estágios exposto.** Novo `DealStageChangesController#index`,
   `DealStageChangePolicy#index?`, partial `api/v1/models/_deal_stage_change` e rota aninhada
   `GET /deals/:deal_id/deal_stage_changes` (ordem cronológica). Alimenta a aba History com a timeline real
   (limitação 5).
4. **Reordenação persistida.** Novo `CrmPipeline::Deals::ReorderService` e `POST /deals/reorder`
   (`deals#reorder`, policy `reorder?`). Grava a ordem manual dos cards de um estágio com `update_column`,
   então um arraste **não** conta como atividade do deal.
5. **`last_activity_at` alimentado.** `Deal#before_save :mark_last_activity` atualiza o campo em toda
   gravação (criação, edição, move, close, reopen); a reordenação é a única operação que não o altera
   (limitação 3).
6. **Moeda validada e normalizada.** `Deal` valida `/\A[A-Z]{3}\z/` (`allow_blank`) e normaliza
   (strip/upcase/nil) antes de salvar, garantindo valores consumíveis por `Intl.NumberFormat`.
7. **Pipeline padrão único.** `Pipeline#before_save :demote_other_default_pipelines` rebaixa o default
   anterior ao marcar um novo, evitando dois pipelines padrão por conta.

### Frontend

8. **Store `crm/deals`** ganhou `fetchAll` (carrega todas as páginas do pipeline para o board, limitado por
   `CRM_DEALS_MAX_PAGES = 20`), `fetchSummary`, `reorder`/`applyOrder`, estado `summary` e flags
   `fetchingSummary`/`reorderingItem`. Busca e período são enviados como parâmetros server-side
   (`q`, `from`, `to`).
9. **OverviewPage** consome `deals/summary` (KPIs, breakdowns por estágio/responsável), com seletor de
   moeda e período `from`/`to`. Remove a dependência do `helper/crm/dealMetrics.js`, que foi **removido**
   (código morto após a 1).
10. **DealsPage** aplica busca textual (debounce de 300 ms) e período no servidor.
11. **PipelinePage/KanbanBoard** persistem o arraste via `reorder` e reordenam o board localmente
    (rebuild em caso de erro); `HistoryTab` renderiza a timeline real; `DealForm` troca o campo de moeda
    por um `Select` sobre `DEAL_CURRENCIES` (mantendo valores legados visíveis); `DealDetailPage` usa
    `v-show` nas abas para preservar o estado; `useCrmRefreshOnFocus` refaz a busca ao voltar para a aba
    (mitigação de staleness; tempo real via ActionCable permanece como follow-up).

Constantes/i18n: `DEAL_CURRENCIES` e `STAGE_COLOR_FALLBACK` centralizados em `helper/crm/constants.js`;
novas chaves em `config/locales/en.yml` (`deal_ids_required`, `invalid_date_range`) e em
`i18n/locale/en/crm.json` (moeda do Overview, erro de reordenação, rótulos da timeline).

### Cobertura de testes adicionada

- **RSpec:** `summary_service_spec`, `reorder_service_spec`, `deal_stage_change_policy_spec`,
  `deals/deal_stage_changes_controller_spec`, casos novos em `deals_controller_spec` (busca, período,
  summary, reorder), `deal_spec` (moeda + atividade) e `pipeline_spec` (default único).
- **Vitest:** `stores/crm/specs/deals.spec.js` reescrito para o novo contrato (`fetchAll`, `fetchSummary`,
  `reorder`, filtros server-side), mais `HistoryTab.spec.js` e `useCrmRefreshOnFocus.spec.js`. O
  `dealMetrics.spec.js` foi removido junto com a implementação.

> **Não validado nesta revisão.** Os comandos de RSpec/RuboCop/Vitest/ESLint **não** foram executados neste
> ambiente (sem Ruby/bundle, sem `node_modules`/pnpm e sem repositório Git). As mudanças foram revisadas por
> leitura; a execução das suítes (seção 10.6) é necessária para reconfirmar as contagens da seção 8.
