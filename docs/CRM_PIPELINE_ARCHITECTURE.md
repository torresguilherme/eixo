# CRM Pipeline — Arquitetura

Documento de referência da implementação do **CRM Pipeline** (Fases 1–3) do Chatwoot 4.20.2 — **Enterprise Edition**.
Descreve a organização das camadas, os fluxos de dados e os pontos de integração com o núcleo do Chatwoot.
Para resultados de teste e histórico de validação, ver [`CRM_PIPELINE_VALIDATION.md`](./CRM_PIPELINE_VALIDATION.md).

---

## 1. Visão geral

O CRM Pipeline adiciona gestão de oportunidades de venda ao Chatwoot, reaproveitando integralmente os
modelos nativos de **Contact**, **Company**, **Conversation** e **User** — sem duplicar cadastros e sem
introduzir ORM/framework paralelo (permanece Rails + Vue 3).

Conceitos do domínio:

| Entidade | Papel |
|---|---|
| `Pipeline` | Conjunto de estágios de um funil de vendas, por conta. |
| `PipelineStage` | Estágio de um pipeline, com tipo (`open`/`won`/`lost`) e probabilidade. |
| `Deal` | Oportunidade dentro de um pipeline/estágio, opcionalmente ligada a contato, empresa, responsável e conversas. |
| `DealStageChange` | Registro histórico (append-only) de cada mudança de estágio/status. |
| `DealLossReason` | Motivo de perda reutilizável por conta (obrigatório ao marcar como perdido). |
| `DealConversation` | Vínculo N:N entre Deals e Conversations. |

Todo o recurso é **Enterprise** e fica atrás da feature flag de conta `crm_pipeline`.

---

## 2. Organização das camadas Rails

O código do recurso vive em `enterprise/`, isolado do núcleo Community, e é ligado ao núcleo por
*extension points* oficiais do Chatwoot.

```
enterprise/
├─ app/
│  ├─ models/                     # Deal, Pipeline, PipelineStage, DealStageChange,
│  │                              #   DealLossReason, DealConversation
│  ├─ services/crm_pipeline/deals # Create, Update, MoveStage, Close, Reopen,
│  │                              #   Summary, Reorder,
│  │                              #   AssociateConversation, DissociateConversation
│  ├─ controllers/
│  │  ├─ api/v1/accounts/         # deals_controller, pipelines_controller,
│  │  │                           #   deal_loss_reasons_controller
│  │  ├─ api/v1/accounts/pipelines/pipeline_stages_controller
│  │  ├─ api/v1/accounts/deals/deal_conversations_controller
│  │  ├─ api/v1/accounts/deals/deal_stage_changes_controller
│  │  └─ concerns/                # crm_pipeline_feature_gate, crm_pipeline_error_handler
│  ├─ policies/                   # Deal, Pipeline, PipelineStage, DealConversation,
│  │                              #   DealLossReason, DealStageChange
│  └─ views/api/v1/              # jbuilder: accounts/{deals,pipelines,deal_loss_reasons} + models/_*
└─ app/models/enterprise/concerns # Account/Company/Contact/Conversation overlays
```

**Ligação com o núcleo (Community → Enterprise):** os modelos nativos já expõem *hooks* de extensão e os
carregam de acordo com `ChatwootApp.extensions` (ver `config/initializers/01_inject_enterprise_edition_module.rb`):

- `app/models/account.rb` → `Account.include_mod_with('Concerns::Account')`
- `app/models/contact.rb` → `Contact.include_mod_with('Concerns::Contact')`
- `app/models/company.rb` → `Company.include_mod_with('Concerns::Company')`
- `app/models/conversation.rb` → `Conversation.include_mod_with('Concerns::Conversation')`

Em edição Enterprise, esses *hooks* resolvem para `Enterprise::Concerns::*`, que adicionam apenas as
associações do CRM (nenhuma coluna/alteração de comportamento no núcleo). Esses quatro *concerns* são os
únicos arquivos de modelo do núcleo tocados pela feature.

**Rotas:** definidas em `config/routes.rb` (linhas 193–210), dentro do bloco `if ChatwootApp.enterprise?`
(aberto na linha 59). Os controllers herdam de
`Api::V1::Accounts::EnterpriseAccountsController`, o que também restringe o recurso à edição Enterprise.

---

## 3. Organização do frontend (Vue 3)

Código sob `app/javascript/dashboard/`, seguindo os padrões do dashboard (Vue 3 `<script setup>`, Pinia,
Tailwind, i18n).

```
app/javascript/dashboard/
├─ api/crm/                     # deals.js, pipelines.js, pipelineStages.js,
│                               #   dealConversations.js, dealStageChanges.js,
│                               #   dealLossReasons.js  (ApiClient + axios)
├─ stores/crm/                  # Pinia: deals.js, pipelines.js, dealLossReasons.js
├─ helper/crm/                  # constants.js, dealFormatters.js, dealPayload.js
├─ composables/crm/             # useCrmRelationOptions.js (contatos/empresas/responsáveis),
│                               #   useCrmRefreshOnFocus.js (refresh ao voltar para a aba)
├─ i18n/locale/en/crm.json      # strings do módulo
└─ routes/dashboard/crm/
   ├─ crm.routes.js             # rotas + meta (permission/featureFlag/installationType)
   ├─ pages/                    # OverviewPage, PipelinePage, DealsPage, DealDetailPage, SettingsPage
   └─ components/               # KanbanBoard, KanbanColumn, DealCard, DealForm, DealsTable,
                                #   DealFilters, MetricCard, RelationSelect, deal-detail/*, settings/*
```

**Integração com a navegação/roteamento do núcleo:**

- `featureFlags.js` → `FEATURE_FLAGS.CRM_PIPELINE = 'crm_pipeline'`.
- `components-next/sidebar/Sidebar.vue` → seção “CRM” (Overview, Pipeline, Deals, Settings).
- `routes/dashboard/dashboard.routes.js` → importa e espalha `crmRoutes` (`...crmRoutes`).
- `crm.routes.js` → `meta` define `permissions: ['administrator','agent']`,
  `featureFlag: FEATURE_FLAGS.CRM_PIPELINE` e `installationTypes: [CLOUD, ENTERPRISE]`; a rota
  `/crm/settings` usa `adminMeta` (`permissions: ['administrator']`).

**Camadas de dados (frontend):**
`page/component → store Pinia → api/crm/* → ApiClient (axios)`. Os stores normalizam respostas com
`camelcase-keys` (preservando `custom_attributes`) e centralizam os `uiFlags` de carregamento.
Os helpers `dealPayload.js` montam o corpo exato esperado pela API. As métricas do dashboard são
agregadas no servidor (`GET /deals/summary`, `SummaryService`) e consumidas pelo `deals` store; o board
carrega todas as páginas do pipeline (`fetchAll`, limitado por `CRM_DEALS_MAX_PAGES`).

---

## 4. Fluxo de criação e movimentação de Deals

### 4.1 Criação (`POST /deals`)

```
Controller (deals#create)
  └─ CrmPipeline::Deals::CreateService.new(account:, params:).perform
       ├─ account.deals.new(attributes)
       │    ├─ pipeline        = account.pipelines.find(pipeline_id)
       │    ├─ pipeline_stage  = pipeline.pipeline_stages.find(pipeline_stage_id)
       │    ├─ status          = pipeline_stage.deal_status   # derivado do tipo do estágio
       │    ├─ probability     = params || pipeline_stage.probability
       │    └─ contact/company/assignee/lost_reason (opcionais, escopados pela conta)
       └─ deal.save!  → validações (mesma conta, estágio pertence ao pipeline, lost exige motivo)
```

- O status inicial e a probabilidade seguem o **estágio escolhido** — um deal nunca nasce `open` num estágio
  `won`/`lost`.
- Todos os lookups passam por `account.<associação>.find(...)`; ids de outra conta levantam
  `ActiveRecord::RecordNotFound` (→ 404), impedindo vínculo cross-tenant.

### 4.2 Movimentação de estágio (`POST /deals/:id/move`)

```
CrmPipeline::Deals::MoveStageService.new(deal:, stage_id:, user:, note:, lost_reason_id:).perform
  ├─ target_stage = deal.pipeline.pipeline_stages.find(stage_id)   # precisa ser do MESMO pipeline
  ├─ deal.with_lock do                                             # lock de linha + transação
  │    ├─ ensure_open            → se o deal estiver fechado: CustomExceptions::Deal::InvalidOperation
  │    ├─ apply_stage(stage)     → pipeline_stage, status (= stage.deal_status),
  │    │                           probability (se o estágio tiver), lost_reason (se lost)
  │    ├─ deal.save!             → validações
  │    └─ record_change(...)     → cria DealStageChange (from/to stage+status, changed_by, note)
```

- A operação inteira roda em `with_lock` + transação: uma movimentação rejeitada não altera o deal **nem**
  o histórico.
- Fechar não é uma movimentação: usa `CloseService` (somente status). Reabrir usa `ReopenService`.

### 4.3 Fechar / Reabrir

- **Close** (`POST /deals/:id/close`, `CloseService`): aceita `status` ∈ {`won`,`lost`}; exige motivo quando
  `lost`. Registra `DealStageChange` com `from_stage == to_stage` (mudança apenas de status).
- **Reopen** (`POST /deals/:id/reopen`, `ReopenService`): só para deals fechados. Sem estágio alvo, volta ao
  **primeiro estágio aberto** do pipeline, limpa `lost_reason`/`loss_note` e registra histórico.
- A `UpdateService` **deliberadamente não** aceita `status`, `pipeline_id` ou `pipeline_stage_id`: essas
  mudanças só ocorrem por `move`/`close`/`reopen`, garantindo histórico consistente.

### 4.4 Índice e filtros

`index.json.jbuilder` retorna `{ meta: { count, current_page }, payload: [deals…] }`. O controller pagina com
`RESULTS_PER_PAGE = 25` e aplica filtros opcionais (`pipeline_id`, `pipeline_stage_id`, `status`,
`assignee_id`, `contact_id`) via `FILTERABLE_PARAMS`, sempre a partir de `Current.account.deals`. A busca
livre (`q`) usa `ILIKE` sobre o nome do deal, do contato e da empresa; o período (`from`/`to`) filtra por
`created_at` com limites de dia inclusivos e datas inválidas retornam 422.

### 4.5 Métricas e reordenação

- **Summary** (`GET /deals/summary`, `SummaryService`): agrega contagens, valores, taxa de conversão, valor
  ponderado e breakdowns por estágio/responsável com queries de banco (sem percorrer a lista paginada no
  cliente). Os valores nunca somam moedas diferentes: o escopo é sempre uma moeda (`currency` explícita ou
  a dominante) e `mixed_currency`/`available_currencies` avisam o cliente.
- **Reorder** (`POST /deals/reorder`, `ReorderService`): grava a ordem manual dos cards dentro de um estágio
  (`pipeline_stage_id` + `deal_ids`). Usa `update_column`, então a reordenação **não** conta como atividade
  do deal.
- O `Deal` atualiza `last_activity_at` em toda gravação (criação, edição, move, close, reopen); a
  reordenação é a única operação que não o altera.
- Cada conta mantém **um único pipeline padrão**: ao marcar `is_default`, o anterior é rebaixado.

---

## 5. Relacionamento com Contacts, Companies e Conversations

O CRM **referencia** os modelos existentes; não os reimplementa.

```
Account 1─* Pipeline 1─* PipelineStage
Account 1─* Deal *─1 PipelineStage
              │  *─1 Pipeline
              │  *─0..1 Contact     (belongs_to :contact, optional)
              │  *─0..1 Company     (belongs_to :company, optional)
              │  *─0..1 User        (assignee, optional)
              │  *─0..1 DealLossReason (lost_reason, optional)
              └─* DealConversation *─1 Conversation
```

- **Contact / Company:** associações opcionais no `Deal`. Company é *nullified* ao excluir a empresa
  (`has_many :deals, dependent: :nullify` em `Enterprise::Concerns::Company`); Contact usa
  `dependent: :destroy_async` (via `Enterprise::Concerns::Contact`).
- **User (assignee):** opcional; validado como pertencente à conta.
- **Conversation:** ligação N:N via `DealConversation`, com `has_many :conversations, through:` em ambos os
  lados (`Deal` e `Enterprise::Concerns::Conversation`). O `DealConversation` valida que deal e conversa
  pertencem à mesma conta e que, quando ambos têm contato, os contatos coincidem.
- **Isolamento de contas em cada vínculo:** todas as validações de associação conferem `account_id`
  (`associations_must_belong_to_account`), inclusive `assignee` (verificado contra `account.users`).

---

## 6. Feature flag Enterprise

- Flag: `crm_pipeline`, definida em `config/features.yml` com `column: feature_flags_ext_1` e
  `premium: true` (habilitada por padrão apenas quando ligada na conta).
- **Backend:** o concern `Concerns::CrmPipelineFeatureGate` adiciona, em cada controller do CRM, um
  `before_action :ensure_crm_pipeline_feature_enabled` que levanta `Pundit::NotAuthorizedError` (→ **401**)
  quando `Current.account.feature_enabled?('crm_pipeline')` é falso.
- **Frontend:** `meta.featureFlag = FEATURE_FLAGS.CRM_PIPELINE` nas rotas e a seção “CRM” na Sidebar só
  aparece para contas com a flag ativa.
- Habilitar em uma conta (console Rails ou Super Admin): `account.enable_features!('crm_pipeline')`.

---

## 7. Isolamento entre Accounts (multi-tenant)

O isolamento é garantido em **quatro camadas independentes**:

1. **Escopo de query:** toda leitura parte de `Current.account.<associação>` (ex.: `Current.account.deals`,
   `Current.account.pipelines`). Nunca se busca por `id` global.
2. **Feature gate:** conta sem `crm_pipeline` recebe 401 antes de qualquer consulta.
3. **Políticas Pundit:** `DealPolicy`, `PipelinePolicy`, `PipelineStagePolicy`, `DealConversationPolicy`,
   `DealLossReasonPolicy` — `check_authorization` decide por papel
   (`administrator`/`agent`), e criação/edição de pipeline/estágio é exclusiva de administrador.
4. **Validações de modelo:** `associations_must_belong_to_account` em `Deal`, `DealStageChange` e
   `DealConversation` recusa qualquer registro que aponte para outra conta, mesmo em escritas diretas.

Consequência verificada: acessar um deal de outra conta retorna **404**; criar um deal referenciando
pipeline/estágio/contato de outra conta retorna **404**; a listagem pela conta errada vem vazia.

---

## 8. Mapa de endpoints

Todos sob `/api/v1/accounts/:account_id` (namespace Enterprise), autenticados por `api_access_token` ou sessão.

| Método | Rota | Controller#action | Papel |
|---|---|---|---|
| GET | `/pipelines` | pipelines#index | agent/admin |
| POST | `/pipelines` | pipelines#create | admin |
| GET | `/pipelines/:id` | pipelines#show | agent/admin |
| PATCH | `/pipelines/:id` | pipelines#update | admin |
| DELETE | `/pipelines/:id` | pipelines#destroy | admin |
| GET | `/pipelines/:pipeline_id/pipeline_stages` | pipeline_stages#index | agent/admin |
| POST | `/pipelines/:pipeline_id/pipeline_stages` | pipeline_stages#create | admin |
| PATCH | `/pipelines/:pipeline_id/pipeline_stages/:id` | pipeline_stages#update | admin |
| DELETE | `/pipelines/:pipeline_id/pipeline_stages/:id` | pipeline_stages#destroy | admin |
| GET | `/deals` | deals#index | agent/admin |
| POST | `/deals` | deals#create | agent/admin |
| GET | `/deals/:id` | deals#show | agent/admin |
| PATCH | `/deals/:id` | deals#update | agent/admin |
| DELETE | `/deals/:id` | deals#destroy | admin |
| POST | `/deals/:id/move` | deals#move | agent/admin |
| POST | `/deals/:id/close` | deals#close | agent/admin |
| POST | `/deals/:id/reopen` | deals#reopen | agent/admin |
| GET | `/deals/summary` | deals#summary | agent/admin |
| POST | `/deals/reorder` | deals#reorder | agent/admin |
| GET | `/deals/:deal_id/deal_stage_changes` | deal_stage_changes#index | agent/admin |
| GET | `/deals/:deal_id/deal_conversations` | deal_conversations#index | agent/admin |
| POST | `/deals/:deal_id/deal_conversations` | deal_conversations#create | agent/admin |
| DELETE | `/deals/:deal_id/deal_conversations/:id` | deal_conversations#destroy | agent/admin |
| GET | `/deal_loss_reasons` | deal_loss_reasons#index | agent/admin |

Mapeamento de erros: `Pundit::NotAuthorizedError` → 401; `ActiveRecord::RecordNotFound` → 404;
`ParameterMissing`/`RecordInvalid`/`RecordNotDestroyed`/`CustomExceptions::Deal::InvalidOperation` → 422.
