# Sub-fase 1.2 — Ações de fluxo (tarefas e esperas)

Plano (antes de codar). Base canônica: **`eixoot/main`** (o ambiente que roda no
container `chatwoot-sidekiq-1`). A Sub-fase 1.1 já está commitada em
`feat/pipeline-automation` (`dc6d4a6dc`, `33749d241`).

## Objetivo

Fechar a lacuna do Kommo em "ações de fluxo":

1. **Criar tarefa** — quando um negócio dispara uma regra, gerar uma tarefa
   atribuída a um usuário, com prazo, para o vendedor agir.
2. **Esperas encadeadas** — permitir adiar a execução de ações relativas a um
   evento de negócio (ex.: "2 dias após entrar em Negociação, enviar mensagem").

Hoje o EIXO **já tem** um motor de execução adiada maduro para regras de
**conversa** (`delayed_automations`), mas ele é indexado por conversa e a 1.1
deliberadamente **rejeita** `execution_delay` em regras de negócio. A 1.2 é o que
torna esperas possíveis para negócios.

## Decisão de escopo

A 1.2 fica dividida em duas entregas independentes, para não misturar um recurso
novo (tarefas) com uma mudança no motor de agendamento existente:

- **1.2a — Ação `create_task`** (recomendada primeiro: autocontida, alto valor,
  sem tocar no motor de delay).
- **1.2b — Esperas para eventos de negócio** (mexe no motor
  `AutomationRulePendingExecution`, exige migração e cuidado com produção).

As duas podem ser PRs separados.

---

## 1.2a — Ação `create_task`

### Estado atual (fatos verificados)

- **Não existe** modelo de tarefa no CRM. O que existe `captain/tasks` é execução
  do Captain (IA), não uma tarefa de vendedor — não reutilizável.
- Eventos/ações de negócio já existem (1.1): `deal_created`,
  `deal_stage_changed`, `deal_closed`; ações `move_deal_stage`, `close_deal`,
  `assign_deal`, além de `send_message`, `add_private_note`, `add_label`.
- O `CrmPipeline::Deals::AutomationActionService` (1.1) já é o ponto único onde as
  ações de negócio são executadas, com guard anti-loop (`Current.executed_by`).
- Modelos CRM existentes: `Deal`, `Pipeline`, `PipelineStage`, `DealConversation`,
  `DealLossReason`, `DealStageChange` — todos com `account_id`.

### Modelo de dados proposto

Nova tabela `tasks` (Enterprise, dentro do domínio CRM), escopada por conta e
ligada opcionalmente a um negócio e a uma conversa:

```
create_table :tasks
  account_id   bigint not null
  deal_id      bigint          # negócio de origem (quando a tarefa nasce de automação de deal)
  conversation_id bigint       # conversa de origem (quando nasce de automação de conversa)
  assignee_id  bigint          # responsável; pode ser nulo (fila sem dono)
  created_by_id bigint         # autor (nil quando criada por automação)
  automation_rule_id bigint    # rastro de automação, quando aplicável
  title        string not null
  notes        text
  due_at       datetime
  status       integer default(open) not null   # open/done/cancelled
  completed_at datetime
  timestamps
```

Índices: `account_id`; `(account_id, assignee_id, status)`; `(account_id, due_at)`;
`deal_id`; `conversation_id`.

- Chaves estrangeiras **não** são adicionadas (seguindo a regra do repositório:
  só com necessidade demonstrada); o escopo por conta é garantido por validação
  de modelo, como em `Deal`.
- Enum `status` com `validate: true`; `title` obrigatório (máx. 255); normalização
  de `completed_at` ao concluir; `due_at` opcional.

### Backend

**`enterprise/app/models/task.rb`** (novo)
- `belongs_to :account`, `:deal (optional)`, `:conversation (optional)`,
  `:assignee (User, optional)`, `:created_by (User, optional)`,
  `:automation_rule (optional)`.
- Validações: `account` presente; `title` presente; responsável pertence à conta;
  negócio/conversa pertencem à conta (mesmo padrão de `associations_must_belong_to_account`
  em `Deal`).
- Enum `status` com `validate: true`.

**`enterprise/app/services/crm_pipeline/deals/automation_action_service.rb`** (modificar)
- Adicionar `create_task(params)`: cria uma tarefa no negócio usando o responsável
  informado na regra (ou o responsável do negócio quando vazio), com prazo relativo
  opcional. Delega para um serviço de domínio novo (abaixo) para manter o padrão.

**`enterprise/app/services/crm_pipeline/tasks/create_service.rb`** (novo)
- `pattr_initialize [:account!, :deal, :conversation, :assignee, :title!, :due_at, :notes, { user: nil }]`.
- Resolve responsável pela conta e cria a tarefa; grava `automation_rule_id` via
  `Current.executed_by` quando a origem é automação (mesmo mecanismo anti-loop da 1.1).

**`app/models/automation_rule.rb`** (modificar)
- Adicionar `create_task` em `actions_attributes`.
- `create_task` só é válido para eventos `deal_*` (validação no mod Enterprise, como
  já feito para `validate_deal_event`).

**`enterprise/app/models/enterprise/automation_rule.rb`** (modificar)
- Estender a validação de deal para aceitar `create_task` como ação de negócio
  (e, quando útil, exigir `title`).

### Frontend

- `constants.js`: nova ação `CREATE_TASK` em `DEAL_ACTIONS`, com `inputType`
  apropriado (título + prazo relativo + responsável).
- `helper/automationHelper.js`: opção e ícone (`i-lucide-list-todo`).
- `constants/automation.js`: default da ação de negócio continua `move_deal_stage`;
  `getActionOptions` ganha o caso de `create_task` (reaproveita `stages`/agentes).
- `AutomationRuleForm.vue`: renderizar os campos da tarefa (título, prazo relativo,
  responsável) reaproveitando `DurationInput` e os seletores de agente já existentes.
- `i18n/locale/en/automation.json`: rótulos.
- Testes Vitest para opção, default e campos.

### Testes

- Modelo `Task`: validações, escopo por conta, enum.
- Serviço `CreateService`: cria com responsável, cria sem responsável, atribui
  `automation_rule_id` quando `Current.executed_by` é uma regra.
- Ação `create_task` no `AutomationActionService`: sucesso e captura de erro.
- API/política (se exposta) e specs de i18n/frontend.

### Fora do escopo 1.2a
- UI de listagem/gestão de tarefas (isso vira uma frente própria de "Central de
  Tarefas"; a 1.2a só cria a tarefa e a persiste). **Ponto de decisão com o
  usuário:** a tarefa fica visível em algum lugar já? Se não, 1.2a ganha pouco
  valor de produto sem a central. Podemos incluir uma listagem mínima em 1.2a ou
  tratar a central como Sub-fase 1.2c.

---

## 1.2b — Esperas para eventos de negócio

### Estado atual (fatos verificados)

- Motor de delay: `AutomationRulePendingExecution` + `AutomationRules::ProcessPendingExecutionJob`
  + `AutomationRules::TriggerPendingExecutionsJob`.
- A tabela é **indexada por conversa** (`conversation_id NOT NULL`, `episode_key`,
  índice único `(automation_rule_id, conversation_id, episode_key)`).
- O `ProcessPendingExecutionJob` executa reavaliando condições via
  `ConditionsFilterService` **de conversa** e chamando `ActionService` de conversa.
- Regras de delay só aceitam `message_created` ou eventos de conversa com condições
  `status`/`inbox_id` (`execution_delay_supported_event`, `execution_delay_supported_conditions`).
- A 1.1 **rejeita** `execution_delay` em regras `deal_*` porque a fila não carrega estado
  de negócio.

### Desenho proposto

Tornar a fila de execução adiada **polimórfica por sujeito** (conversa ou negócio),
preservando o comportamento atual de conversa:

- **Migração:** adicionar `subject_type`/`subject_id`? Ou manter `conversation_id`
  e adicionar `deal_id` nullable + tornar `conversation_id` nullable? A opção com
  menos risco de produção é **adicionar `deal_id` nullable** e ajustar o índice
  único para incluir o sujeito ativo — porém o índice único atual
  `(automation_rule_id, conversation_id, episode_key)` precisa conviver com nulos.
  Avaliar: um índice único parcial por `conversation_id` e outro por `deal_id`.
- **Episódio:** para negócio, o `episode_key` deriva do evento+estágio (ex.:
  `"stage#{stage_id}"`), ancorando `due_at` no `last_activity_at`/`Time.current`.
- **Job:** `ProcessPendingExecutionJob` precisa executar tanto `ActionService` de
  conversa quanto `CrmPipeline::Deals::AutomationActionService` conforme o sujeito,
  e reavaliar condições com o `ConditionsFilterService` de negócio (1.1) quando for deal.
- **Listener (1.1 mod):** passar a agendar em vez de executar direto quando
  `rule.execution_delay.present?` (espelhar o `AutomationRuleListener` de conversa).
- **Validação (`Enterprise::AutomationRule`):** remover a rejeição de `execution_delay`
  para `deal_*` e impor as mesmas restrições de condição que valem para conversa.
- **Feature flag:** reaproveitar `delayed_automations`; gating do CRM já é
  `crm_pipeline`.

### Riscos de produção
- Índice único e concorrência do "claim": reusar o `claim!` atômico.
- Replay após downtime: manter `DUE_WINDOW` (3 dias) e `RETENTION_WINDOW` (30 dias).
- Migração com backfill: colunas novas são nulláveis; o índice único precisa ser
  criado **concurrente** (fora de transação) em tabela potencialmente grande.
- Ordem de deploy: migrar → deploy do código → só então permitir salvar delays de negócio.

### Testes
- Agendamento, claim concorrente, skip por regra inativa/negócio fechado/mudança de
  estágio, reavaliação de condições de negócio, e não-firing após negócio fechado.
- Migração verificada separadamente (segurança operacional).

---

## Resumo de arquivos

### 1.2a
- `db/migrate/..._create_tasks.rb` (gerada via `rails g migration`)
- `enterprise/app/models/task.rb` (novo)
- `enterprise/app/services/crm_pipeline/tasks/create_service.rb` (novo)
- `enterprise/app/services/crm_pipeline/deals/automation_action_service.rb` (mod)
- `app/models/automation_rule.rb`, `enterprise/app/models/enterprise/automation_rule.rb` (mod)
- Frontend: `constants.js`, `automationHelper.js`, `constants/automation.js`,
  `AutomationRuleForm.vue`, `automation.json`
- Specs: model, service, action, frontend

### 1.2b
- `db/migrate/..._add_deal_to_automation_rule_pending_executions.rb` (+ índices)
- `app/models/automation_rule_pending_execution.rb` (mod)
- `app/jobs/automation_rules/process_pending_execution_job.rb` (mod)
- `app/listeners/automation_rule_listener.rb` e mod Enterprise (mod)
- `app/models/automation_rule.rb`, `enterprise/.../automation_rule.rb` (mod)
- Specs: fila, jobs, listener, validações, migração

## Pontos de decisão com o usuário
1. **Central de Tarefas:** incluímos uma listagem mínima na 1.2a ou a tarefa só é
   criada (sem UI) e a central vira 1.2c?
2. **Ordem:** começamos por 1.2a (recomendado) ou por 1.2b?
3. **Tarefa vinculada a negócio e/ou conversa?** Proposta: ambos opcionais, negócio
   como caso primário.

---

## Status de implementação

### 1.2a — Ação `create_task` + central mínima — IMPLEMENTADO

Decisões confirmadas com o usuário:
1. Central de Tarefas: **listagem mínima incluída** na 1.2a (aba "Tarefas" no
   detalhe do negócio).
2. Ordem: **1.2a primeiro**.
3. Vínculo: **`deal_id` e `conversation_id` opcionais**, negócio como caso primário.

Backend:
- `db/migrate/20261207200539_create_tasks.rb` + tabela `tasks` (escopo por conta,
  `deal_id`/`conversation_id`/`assignee_id`/`created_by_id`/`automation_rule_id`
  opcionais, `status` enum open/done/cancelled, `due_at`, `completed_at`).
- `enterprise/app/models/task.rb`: validações de conta/título, escopo de associações,
  enum, `completed_at` sincronizado com o status.
- `enterprise/app/services/crm_pipeline/tasks/create_service.rb`: ponto único de
  criação; responsável default = dono do negócio; carimba `automation_rule_id` via
  `Current.executed_by`.
- `CrmPipeline::Deals::AutomationActionService#create_task`: ação de automação que
  cria a tarefa (título, notas, responsável, prazo em minutos).
- `app/models/automation_rule.rb`: `create_task` em `actions_attributes`.
- `TasksController` (nested em `deals`): index/create/update/complete/reopen, gate
  `crm_pipeline`, `TaskPolicy`, views jbuilder.
- Rotas + associações (`Account has_many :tasks`, `Deal has_many :tasks`).
- i18n backend: `crm_pipeline.tasks.default_title`.

Frontend:
- `api/crm/tasks.js` (nested em deals).
- `components/deal-detail/TasksTab.vue`: lista + criação (título, notas, prazo via
  `DurationInput`, responsável) + concluir/reabrir.
- Aba "Tarefas" no `DealDetailPage.vue`; i18n em `en/crm.json`.

Validação: RSpec 28 exemplos dos specs novos (0 falhas); regressão ampla sem novas
falhas; RuboCop 0 offenses; ESLint 0 erros; Vitest 85 testes de CRM passando.

### 1.2b — Esperas para eventos de negócio — PENDENTE
