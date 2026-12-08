# Sub-fase 1.2b — Esperas para eventos de negócio (delayed deal automations)

Plano (antes de codar). Base canônica: **`eixoot/main`**. Depende de 1.1
(`dc6d4a6dc`, `33749d241`) e 1.2a (`4ade47db5`, `23720275b`), já commitadas em
`feat/pipeline-automation`.

## Objetivo

Permitir que uma regra de negócio (`deal_created`, `deal_stage_changed`,
`deal_closed`) tenha um **atraso** (`execution_delay`) e execute suas ações
N minutos depois — ex.: "2 dias após entrar em Negociação, enviar mensagem".

Hoje a 1.1 **rejeita** `execution_delay` em regras de negócio, porque o motor de
execução adiada (`AutomationRulePendingExecution`) é **indexado por conversa** e
reavalia condições de **conversa**. A 1.2b torna o motor capaz de agendar e
reavaliar **negócios**.

## Motor existente (fatos verificados)

- Tabela `automation_rule_pending_executions`: `conversation_id NOT NULL`,
  `episode_key` (string), `due_at`, `status` (pending/processing/executed/skipped/executing),
  `message_id`, `skip_reason`. Índice único `(automation_rule_id, conversation_id, episode_key)`.
- `AutomationRulePendingExecution.schedule(rule:, conversation:, message:)` — deriva
  `episode_key` e `anchor` do estado da conversa.
- `TriggerPendingExecutionsJob` (sweep ~5 min): purga terminais, pega `sweepable`
  (pending vencidas + processing zumbis), enfileira `ProcessPendingExecutionJob`.
- `ProcessPendingExecutionJob`: claim atômico → `skip_reason_for` (expired/rule_inactive/
  conversation_gone/episode_moved/conditions_changed) → `execute` (marca `executing`
  antes de agir, para nunca repetir ações voltadas ao cliente).
- Guards: `DUE_WINDOW` (3 dias), `STALE_PROCESSING_TIMEOUT` (15 min), `RETENTION_WINDOW` (30 dias),
  reschedule em pause/resume, `for_enabled_accounts` (flag `delayed_automations`).

## Decisão de arquitetura (PRINCIPAL PONTO A CONFIRMAR)

Duas opções para dar suporte a negócio:

### Opção A — Motor dedicado a negócio (tabela própria) — RECOMENDADA
Nova tabela `deal_automation_pending_executions` com semântica **própria e simples**
de episódio, espelhando os guards do motor de conversa (claim atômico, due window,
sweep, purge), mas sem a complexidade de reply-chase/awaiting-agent que só faz
sentido para conversa.

- `deal_id NOT NULL`, `episode_key`, `due_at`, `status`, `skip_reason`, `account_id`,
  `automation_rule_id`. Índice único `(automation_rule_id, deal_id, episode_key)`.
- `episode_key` = identidade do estado do negócio que a regra espera:
  - `deal_stage_changed` → `"stage:#{pipeline_stage_id}"`
  - `deal_created` → `"created:#{created_at microssegundos}"`
  - `deal_closed` → `"closed:#{status}:#{last_activity_at microssegundos}"`
  - Anchor = momento do evento (`last_activity_at`/`created_at`), para um dispatch
    atrasado não deslocar o relógio.
- Promove um job/sweep próprios OU parametriza os jobs existentes por "assunto".
- **Prós:** não toca no índice único nem na semântica do motor de conversa (risco
  de produção muito menor); cada motor fica legível; deploy independente.
- **Contras:** alguma duplicação de código de sweep/claim/purge.

### Opção B — Motor polimórfico (conversa OU negócio na mesma tabela) — NÃO recomendada
Adicionar `deal_id`, tornar `conversation_id` nulo, índice único parcial por sujeito,
e ramificar toda a lógica de episódio/ânon/reavaliação/ação.

- **Prós:** um só sweep/purge.
- **Contras:** mexe no índice único de uma tabela em produção potencialmente grande
  (precisa índice concorrente + backfill), e mistura duas semânticas de episódio
  muito diferentes (conversa tem estados temporais ricos; negócio não). Maior risco
  de regressão no motor de conversa já maduro.

**Recomendação: Opção A.** Isola o risco, mantém o motor de conversa intocado e
produz duas unidades legíveis. A pequena duplicação de sweep/claim/purge pode ser
resolvida com um `concern` compartilhado se valer a pena.

## Desenho da Opção A

### Migração
`create_deal_automation_pending_executions`:
```
account_id         bigint not null
automation_rule_id bigint not null
deal_id            bigint not null
episode_key        string not null
due_at             datetime not null
status             integer default(0) not null  # pending/processing/executed/skipped/executing
skip_reason        string
timestamps
índices: account_id; automation_rule_id; deal_id; (status, due_at); (status, updated_at)
único:   (automation_rule_id, deal_id, episode_key)
```

### Modelo `DealAutomationPendingExecution`
Espelha `AutomationRulePendingExecution`, com:
- Constantes `DUE_WINDOW`/`STALE_PROCESSING_TIMEOUT`/`RETENTION_WINDOW` (reusadas do
  motor de conversa se fizer sentido).
- `schedule(rule:, deal:, event:)` → calcula `episode_key` e `anchor` a partir de
  `deal` + nome do evento.
- `claim!`, `stale_processing?`, `terminal?`, scopes `sweepable`/`abandoned`/`armored`/`for_enabled_accounts`.
- `episode_current?` → recalcula `episode_key` do negócio atual e compara.

### Jobs
- `AutomationRules::TriggerPendingExecutionsJob` passa a varrer **também** os
  negócios (ou um `DealAutomationPendingExecutions` sweep próprio, se preferirmos
  isolamento). **A decidir:** estender o sweep existente vs job novo.
- `ProcessDealPendingExecutionJob` (novo): claim → skip_reason (expired/rule_inactive/
  deal_gone/episode_moved/conditions_changed) → reavalia com
  `CrmPipeline::Deals::AutomationConditionService` → executa
  `CrmPipeline::Deals::AutomationActionService`. Reusa a semântica "executing nunca repete".

### Listener (mod Enterprise, 1.1)
`execute_deal_rule` passa a: se `rule.execution_delay.present?` e a conta tem
`delayed_automations`, `DealAutomationPendingExecution.schedule(rule:, deal:, event:)`;
senão, executa imediatamente (como hoje).

### Validação (`Enterprise::AutomationRule`)
- Remover a rejeição de `execution_delay` para `deal_*`.
- Exigir a feature `delayed_automations` para regras `deal_*` com atraso (mesma regra
  da conversa: sem a flag, não arma nem cai para imediato).

### Feature flags
- `delayed_automations`: habilita o agendamento (como para conversa).
- `crm_pipeline`: já gateia a existência de regras de negócio.

### Testes
- Modelo: `schedule` (episódio/âncora por evento), dedupe pelo índice único, scopes.
- Job: claim, skip reasons (expired, rule_inactive, deal_gone, episode_moved,
  conditions_changed), execução real, "executing nunca repete".
- Sweep: pega linhas vencidas e zumbis; respeita `for_enabled_accounts`; purga.
- Listener: agenda quando há atraso + flag; executa imediato quando não há.
- Validação: aceita atraso em negócio com `delayed_automations`; rejeita/valida sem.
- Regressão do motor de conversa: nenhuma mudança de comportamento.

## Riscos de produção
- **Sweep compartilhado:** se estendermos o sweep existente, o `sweep_limit` passa a
  ser dividido entre conversas e negócios; medir escala e considerar limite separado.
- **Backlog após downtime:** DUE_WINDOW evita disparar atrasados antigos.
- **Ordem de deploy:** migração → deploy do código → só então permitir salvar atraso
  em regra de negócio (validação nova). Como a validação nova libera o campo, um
  deploy fora de ordem apenas mantém o campo rejeitado (comportamento atual), o que
  é seguro.
- **Índice único em tabela nova:** pequena no início; `add_index` normal é suficiente
  (não precisa concorrente numa tabela recém-criada).

## Pontos a confirmar
1. **Motor dedicado (Opção A) vs polimórfico (Opção B)** — recomendo A.
2. **Sweep:** estender `TriggerPendingExecutionsJob` para varrer negócios também, ou
   um job/sweep separado? (recomendo estender, com quisquilharia no limite).
3. **Ações permitidas com atraso:** todas as de negócio (`move_deal_stage`, `close_deal`,
   `assign_deal`, `create_task`, + conversa) ou restringir? (recomendo todas).

---

## Status de implementação

### 1.2b — Esperas para eventos de negócio — IMPLEMENTADO

Decisões confirmadas com o usuário:
1. **Motor dedicado a negócio** (Opção A): tabela própria, sem tocar no motor de conversa.
2. **Estender o sweep existente** com um limite próprio para negócios.
3. **Todas as ações** podem ser adiadas em regras de negócio.

Backend:
- `db/migrate/20261207201823_create_deal_automation_pending_executions.rb` + tabela
  `deal_automation_pending_executions` (`deal_id NOT NULL`, `episode_key`, `due_at`,
  `status`, `skip_reason`; índices `(status,due_at)`, `(status,updated_at)`;
  único `(automation_rule_id, deal_id, episode_key)`).
- `DealAutomationPendingExecution`: espelha os guards do motor de conversa
  (`DUE_WINDOW`/`STALE_PROCESSING_TIMEOUT`/`RETENTION_WINDOW`, `claim!` atômico,
  scopes `sweepable`/`abandoned`/`for_enabled_accounts`, `purge_terminal!`,
  `reschedule_paused`). `schedule(rule:, deal:, event:)` deriva `episode_key` e
  `anchor` do evento (`created`/`stage:<id>`/`closed:<status>`); a âncora é o
  momento do evento, não a execução do listener (dispatch atrasado não desloca o relógio).
- `AutomationRules::ProcessDealPendingExecutionJob`: claim → skip
  (`expired`/`rule_inactive`/`deal_gone`/`episode_moved`/`conditions_changed`) →
  executa `CrmPipeline::Deals::AutomationActionService`; marca `executing` antes das
  ações para nunca repetir envio ao cliente.
- Sweep: `AutomationRules::TriggerPendingExecutionsJob` ganhou um prepend Enterprise
  que varre também os negócios, com limite próprio
  (`DEAL_AUTOMATION_PENDING_EXECUTIONS_SWEEP_LIMIT`, default 1000).
- Listener Enterprise: `execute_deal_rule` agenda quando a regra tem atraso e a conta
  tem `delayed_automations`; senão executa imediato. Sem a flag, não arma nem cai
  para imediato.
- Validação: `validate_deal_event` passa a **permitir** atraso em regra de negócio
  (exige `delayed_automations`); `execution_delay_supported_event` (restrição de
  condições de conversa) deixa de valer para eventos `deal_*`.
- `create_task` do deal action service passa a aceitar o título como string simples
  (além do hash estruturado).
- Associações: `Account`/`Deal`/`AutomationRule` `has_many :deal_automation_pending_executions`.

Frontend:
- `DEAL_EVENT_KEYS` exportado em `constants.js` (compartilhado).
- `AutomationWaitCondition.vue`: ramo de negócio — mantém o evento e as condições do
  negócio, esconde os presets de conversa (gatilho/status/inbox) e mostra só a duração
  + o construtor de condições de negócio; explicação e rodapé próprios.
- `AutomationRuleForm.vue`: não troca de rascunho de gatilho para evento de negócio.
- `create_task` adicionado a `AUTOMATION_ACTION_TYPES`/`DEAL_ACTIONS`/`dealActions` +
  i18n `CREATE_TASK`.
- i18n: `WAIT.DEAL_EXPLANATION.*` e `WAIT.DEAL_FOOTNOTE`; label `CREATE_TASK`; rótulos.

Validação: RSpec 1.2b **37 exemplos, 0 falhas**; regressão ampla (motor de conversa
+ automação + CRM + 1.2a) **395 exemplos, 0 falhas**; RuboCop 0 offenses; ESLint 0
erros; Vitest **114 testes** (automation + CRM) passando.
