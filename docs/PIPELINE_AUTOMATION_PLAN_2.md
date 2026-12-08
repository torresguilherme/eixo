# Plano — Frente 2: IA de vendas (lead scoring + sugestão de campos)

Esta frente adiciona inteligência de vendas ao CRM, aproveitando a
infraestrutura de LLM que o Chatwoot já traz (Captain / `Llm::BaseAiService`
/ `config/llm.yml`). São **dois recursos independentes**, entregues em
sub-fases separadas:

- **2.1 — Lead scoring**: pontuação automática de cada negócio (0–100) com um
  rótulo qualitativo (frio/morno/quente), calculada por IA a partir dos dados
  do negócio, do contato e da conversa associada.
- **2.2 — Sugestão de campos**: a IA lê a conversa (e os dados do negócio) e
  sugere valores para os campos do negócio (valor estimado, data de
  fechamento, probabilidade, campos personalizados), que o agente aceita com
  um clique.

Ambas seguem o mesmo padrão dos geradores existentes (`json_chat` +
`feature` roteada por `config/llm.yml` + `Llm::BaseAiService`), não dependem
de novos provedores e ficam atrás do mesmo gate Enterprise do resto da IA
(`captain_integration`) combinado com `crm_pipeline`.

## Estado atual (o que já existe e vamos reaproveitar)

- **Base de serviço LLM**: `Llm::BaseAiService` (`enterprise/app/services/llm/base_ai_service.rb`)
  expõe `#chat` e `#json_chat`, resolve o modelo por `Llm::FeatureRouter.resolve(feature:, account:)`
  (override da conta → override da instalação → default do `config/llm.yml`).
  Exemplo de gerador JSON: `Captain::Llm::ContactAttributesService`.
- **Roteamento de modelo por feature**: `config/llm.yml` (chaves `providers`,
  `models`, `features`) + `Llm::Models` + `Llm::FeatureRouter`. Já existe o
  modelo padrão `deepseek-ai/DeepSeek-V4.1-Flash` (endpoint compatível com
  OpenAI, configurado via `CAPTAIN_OPEN_AI_ENDPOINT`).
- **Gates**: feature premium `captain_integration` (IA) e `crm_pipeline` (CRM).
  `Account#feature_enabled?`, `crm_pipeline_feature_gate.rb`. Frontend:
  `FEATURE_FLAGS.CAPTAIN` / `FEATURE_FLAGS.CRM_PIPELINE`.
- **Modelo de negócio**: `Deal` (`enterprise/app/models/deal.rb`) com
  `value`, `currency`, `probability`, `expected_close_date`, `status`
  (open/won/lost), `source`, `custom_attributes` (jsonb), `last_activity_at`,
  associações para contato, empresa, responsável, pipeline/estágio, tasks e
  conversas (via `deal_conversations`). Eventos `deal.created`,
  `deal.stage_changed`, `deal.closed` despachados pelo `EventDispatcher`.
- **JSON do negócio**: `enterprise/app/views/api/v1/models/_deal.json.jbuilder`.
- **Frontend do CRM**: `app/javascript/dashboard/routes/dashboard/crm/**`
  (pages, `DealForm.vue`, `DealCard.vue`, `components/deal-detail/*`,
  stores Pinia em `stores/crm/deals.js`, API em `api/crm/deals.js`).
- **Não existe** nada de lead scoring nem de sugestão de campos hoje (grep
  confirmou zero ocorrências).

## Decisões de design (a confirmar com o usuário)

1. **Onde mora o score**: nova coluna no `deals` (ex.: `ai_score integer`,
   `ai_score_band string`, `ai_score_summary text`, `ai_scored_at datetime`,
   `ai_score_model string`) em vez de tabela separada. Rationale: é 1:1 com o
   negócio, lido junto do negócio, sem histórico exigido. Se depois quisermos
   histórico, adicionamos uma tabela `deal_ai_scores` — não agora.
2. **Como o score é disparado**: por evento, de forma assíncrona e debounced,
   não a cada save. Um job enfileirado quando o negócio é criado, muda de
   estágio, é editado (valor/data) ou recebe mensagem na conversa associada.
   Debounce por `deal_id` + timestamp (evita reescorar em rajada). Rationale:
   custo de LLM e ruído; mesmo padrão do `EpisodeKey`/ `due_at` já usado em
   `deal_automation_pending_executions`.
3. **Modelo e feature**: nova feature `deal_lead_scoring` em `config/llm.yml`
   (default `deepseek-ai/DeepSeek-V4.1-Flash`), consumida via
   `Llm::BaseAiService.new(feature: 'deal_lead_scoring', account:)`. Assim o
   Super Admin já pode trocar o modelo sem código.
4. **Sem dependência nova**: reaproveita `Llm::BaseAiService`, o registry
   `config/llm.json` e o gate `captain_integration`.
5. **Sinal determinístico antes do LLM**: o score combina (a) sinais
   objetivos calculados em Ruby (valor, probabilidade do estágio, tempo sem
   atividade, presença de data de fechamento, nº de conversas/tarefas) e
   (b) um resumo/ajuste qualitativo do LLM. O LLM não é a única fonte —
   mantém custo baixo e o resultado explicável. **A confirmar**: quanto peso
   o usuário quer dar ao LLM vs. regras. Proposta: heurística 0–100 em Ruby e
   o LLM produz apenas `summary` + ajuste de faixa (frio/morno/quente) — mais
   barato e auditável.
6. **Gate efetivo**: `crm_pipeline` **e** `captain_integration`. Sem um dos
   dois, nada é escorado e a UI some.
7. **Privacidade/custo**: só roda quando há chave configurada
   (`api_key_configured?` / `Llm::Config`); falha do LLM não quebra o negócio
   (degrada para heurística pura, registrando no `ChatwootExceptionTracker`).

## Sub-fases

### 2.1 — Lead scoring

**Backend**
- Migração: adiciona ao `deals` as colunas `ai_score` (int), `ai_score_band`
  (string), `ai_score_summary` (text), `ai_scored_at` (datetime),
  `ai_score_model` (string). Índice em `(account_id, ai_score)`.
- `CrmPipeline::Deals::LeadScoringService` (novo, em
  `enterprise/app/services/crm_pipeline/deals/`):
  - Heurística determinística: monta as features a partir do deal
    (`DealScoringSignals` — struct/serviço pequeno e testável).
  - Chama o LLM (quando disponível) para `summary` + revisão da faixa.
  - Grava no deal de forma idempotente.
- `CrmPipeline::Deals::Ai::DealScoringService` (nome final a decidir) recebe
  o `deal`, checa gates/chave, monta o contexto (`deal`, contato, última
  atividade, conversas) e faz `json_chat` pedindo JSON
  `{ score, band, summary }`.
- Job `CrmPipeline::Deals::ScoreJob` (debounced por `deal_id`): recebe
  `deal_id`, confere que o negócio ainda deva ser escorado, roda o serviço.
- Listener: reage a `deal.created`, `deal.stage_changed`, `deal.closed` e a
  `message.created` de conversas associadas a negócio — enfileira o job.
  Registrado no listener existente de CRM, atrás de `crm_pipeline`.
- JSON: expõe os campos `ai_score*` no `_deal.json.jbuilder`.
- RuboCop/idioma do repo; sem `Thread.new`.

**Frontend**
- Badge de score + faixa na `DealCard.vue` e no cabeçalho do
  `DealDetailPage.vue`; tooltip com `summary`.
- Filtro por faixa/score no `DealFilters.vue` (morno/quente) — opcional nesta
  sub-fase.
- i18n em `en/crm.json` (`CRM.DEALS.AI_SCORE.*`), sem strings soltas.

**Testes**
- Specs do serviço de sinais (unidades), do serviço de scoring (LLM stubado),
  do job (debounce/idempotência) e do listener.
- Spec de controller/view garantindo que os campos aparecem no JSON.
- Teste de gate: sem `crm_pipeline`/`captain_integration` o job não roda.

### 2.2 — Sugestão de campos

**Backend**
- `CrmPipeline::Deals::FieldSuggestionService`: monta o contexto (conversa
  associada + dados atuais do negócio + estágios/pipelines) e faz `json_chat`
  pedindo JSON `{ suggestions: [{ attribute_key, value, confidence, reason }] }`.
  Campos sugeríveis: `value`, `expected_close_date`, `probability`,
  `source` e chaves de `custom_attributes`.
- Endpoint: `POST /api/v1/accounts/:id/deals/:deal_id/ai_suggestions`
  (não persistente por si só — devolve sugestões para o agente confirmar).
  Reaproveita `crm_pipeline_feature_gate`.
- Ao aceitar, o agente usa o `update` de deal já existente (sem novo caminho
  de escrita).

**Frontend**
- Botão "Sugerir com IA" no `DealForm.vue` / aba de detalhes; lista de
  sugestões com "aceitar"/"descartar"; ao aceitar, preenche o formulário.
- i18n `CRM.DEALS.AI_SUGGESTIONS.*`.

**Testes**
- Spec do serviço (LLM stubado, JSON malformado → lista vazia),
  spec do controller (gate, 422 para negócio inexistente), teste do store.

## Ordem e dependências

- 2.1 primeiro (o score é pré-requisito de valor percebido e não depende da
  2.2). 2.2 é independente e pode vir depois.
- Ambas dependem de: coluna/JSON do deal e do padrão de job debounced.

## Riscos e mitigação

- **Custo de LLM**: debounce + heurística primeiro + só resume com LLM.
- **Saída do LLM malformada**: JSON mode + `sanitize_json_response` + fallback
  para heurística; nunca quebra o request do usuário.
- **Endpoint não compatível com JSON mode** (ex.: endpoint River custom):
  a heurística funciona sem LLM; o LLM só refina. A confirmar com o usuário
  se o endpoint em uso suporta `json_object`.
- **Privacidade**: a sugestão de campos envia trechos da conversa ao LLM —
  alinhado ao que o Captain já faz hoje; documentar e respeitar o gate.

## Decisões confirmadas pelo usuário

1. **Peso do LLM vs. regras**: heurística determinística em Ruby calcula o
   score 0–100 e a faixa; o LLM só escreve o resumo e pode ajustar a faixa em
   casos claros. O LLM nunca é a única fonte.
2. **Faixas**: frio 0–39, morno 40–69, quente 70–100.
3. **Disparo / frequência de reescore**: ao criar, ao mudar de estágio e ao
   editar valor/data, no máximo 1× a cada 30 min por negócio (debounce por
   `deal_id`). Mensagens da conversa associada **não** disparam reescore
   sozinhas.
4. **Escopo da 2.1**: **sem** filtro por score/faixa na lista/kanban nesta
   sub-fase (fica para depois).
5. **Campos sugeríveis na 2.2**: todos — `value`, `expected_close_date`,
   `probability`, `source` e chaves de `custom_attributes`.
6. **Sugestão de campos**: sob demanda (botão "Sugerir com IA"), para
   controlar custo.

## Estado: 2.1 em andamento
