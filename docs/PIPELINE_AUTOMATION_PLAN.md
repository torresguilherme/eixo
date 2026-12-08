# Plano de Implementação — Automação de Pipeline (Sub-fase 1.1)

> **Status:** plano para aprovação. Nada foi codado.
> **Frente:** Paridade de automação com o Kommo (Salesbot), começando pelo
> que o Kommo chama de "automação de pipeline".
> **Objetivo:** permitir que regras de automação disparem a partir de eventos de
> negócio (deal) e executem ações sobre negócios — hoje inexistente.

---

## 1. Problema e objetivo

Hoje o EIXO tem dois sistemas que **não conversam**:

- **Automações** (`AutomationRule`): regras planas (evento + condições + ações)
  que operam **apenas sobre conversas**. Eventos: `conversation_created`,
  `conversation_updated`, `conversation_opened`, `conversation_resolved`,
  `message_created`, `monitor_matched`.
- **CRM Pipeline** (`Deal`, `Pipeline`, `PipelineStage`): negócios com estágios,
  valor, responsável e histórico — mas **não dispara automação nenhuma**.

No Kommo, mover um lead de etapa pode criar tarefas, enviar mensagem, atribuir
responsável etc. (Pipeline Automation). O objetivo desta sub-fase é **fechar essa
lacuna**: deals passam a ser gatilho e alvo de automações.

**Resultado esperado:** um administrador pode criar uma regra como
"Quando um negócio entra no estágio *Proposta enviada*, enviar mensagem ao
contato e atribuir ao responsável".

---

## 2. Escopo

### Dentro do escopo
- Novos **gatilhos** (eventos) de negócio:
  - `deal_created` — negócio criado
  - `deal_stage_changed` — negócio movido de estágio
  - `deal_closed` — negócio fechado como ganho ou perdido
- Novas **ações** sobre negócios:
  - `move_deal_stage` — mover o negócio do evento para um estágio
  - `close_deal` — fechar o negócio (won/lost)
  - `assign_deal` — definir o responsável do negócio
  - (ações de conversa reaproveitadas no contexto do negócio vinculado:
    `send_message`, `add_private_note`, `add_label`)
- **Condições** de negócio disponíveis nas regras (ex.: valor, estágio, pipeline,
  moeda, responsável).
- Integração backend: eventos de `Deal` → `AutomationRuleListener` →
  `ActionService`.
- UI: estender o **form de automação existente** para listar os novos
  gatilhos/ações/condições (sem builder visual).
- Cobertura de testes (RSpec + Vitest) e i18n (`en.json`).

### Fora do escopo (sub-fases seguintes)
- Builder visual em nós (1.3).
- Passos com `wait` intermediário e ramificação (1.2 / 1.3).
- Ação `create_task` (1.2).
- Ação `create_deal` (criar negócio a partir de uma conversa) — não cabe em um
  evento de negócio e ainda não tem UI.
- Execução com atraso (`execution_delay`) para eventos de negócio — a fila de
  atraso é indexada por estado da conversa, que um deal não carrega. A validação
  rejeita o atraso em regras de deal em vez de ignorá-lo silenciosamente.
- Fluxos multi-etapa.

---

## 3. Decisões de arquitetura

1. **Reusar o pipeline existente.** Nada de modelo novo: estendemos
   `AutomationRule` (`event_name`, `conditions`, `actions`) e o listener.
2. **Estratégia Enterprise-first.** Os eventos/ações de deal são
   Enterprise (o CRM vive em `enterprise/`). A extensão de `AutomationRule` e do
   listener será feita via `include_mod_with`/`prepend_mod_with`, seguindo o
   padrão já usado (`enterprise/app/models/enterprise/automation_rule.rb`).
3. **Sem FK novas.** Reusar `deals`/`automation_rules` existentes.
4. **Autorização:** criar/editar regras continua exigindo o que já exige hoje
   (admin). As ações de deal respeitam a account do deal.
5. **Eventos publicados pelo modelo `Deal`.** Ações já passam por
   `CrmPipeline::Deals::*Service`; os eventos serão publicados após commit
   (evitar disparar em transações revertidas).

---

## 4. Modelo de dados

**Nenhuma migração obrigatória.** `AutomationRule` já usa `event_name` (string) e
`conditions`/`actions` (jsonb). Os novos valores são dados, não schema.

Opcional (avaliar no PR): índice em `deals(account_id, status)` já existe o
suficiente para as consultas de listener.

---

## 5. Backend — arquivos e mudanças

### 5.1 Publicação de eventos pelo `Deal`

**`enterprise/app/models/deal.rb`** (modificar)
- Após commit, publicar eventos no barramento (`Rails.configuration.dispatcher`)
  seguindo o padrão de `Conversation`:
  - `DEAL_CREATED` em `after_create_commit`
  - `DEAL_UPDATED` em `after_update_commit` quando `pipeline_stage_id`/`status`
    mudarem
- Reutilizar o helper de evento existente; **não** criar barramento novo.
- **Cuidado:** não publicar quando a mudança veio da própria automação
  (`Current.executed_by`), para evitar loop — mesmo padrão de
  `performed_by_automation?` do listener de conversa.

### 5.2 Listener

**`app/listeners/automation_rule_listener.rb`** (modificar via `prepend_mod_with`)
- Novos métodos `deal_created(event)`, `deal_updated(event)` que:
  - resolvem `deal.account`, `deal.contact`, `deal.conversation` (via
    `deal_conversations`),
  - filtram regras por `event_name` correspondente,
  - rodam `ConditionsFilterService`,
  - executam `AutomationRules::ActionService`.
- Manter o guard `performed_by_automation?` estendido para `AutomationRule`.

O precedente é o listener Enterprise de monitor: ver
`enterprise/app/listeners/captain_listener.rb` e o mod
`enterprise/app/models/enterprise/automation_rule.rb`.

### 5.3 Constantes de eventos/ações

**`app/models/automation_rule.rb`** (modificar)
- Incluir os novos eventos válidos e permitir as novas ações:
  - em `conditions_attributes`: adicionar chaves de negócio
    (`deal_value`, `deal_stage_id`, `deal_pipeline_id`, `deal_currency`,
    `deal_assignee_id`, `deal_status`).
  - em `actions_attributes`: adicionar `move_deal_stage`, `close_deal`,
    `assign_deal`.
  - constante pública `DEAL_EVENTS = %w[deal_created deal_stage_changed deal_closed]`.
- As validações `json_conditions_format` / `json_actions_format` passam a aceitar
  esses valores. Como o CRM é Enterprise, a validação de "evento de negócio só
  existe com o CRM habilitado" fica em uma validação do mod Enterprise.

**`enterprise/app/models/enterprise/automation_rule.rb`** (modificar)
- `validate_deal_event`: eventos `deal_*` exigem
  `account.feature_enabled?('crm_pipeline')` e rejeitam `execution_delay`.

### 5.4 Execução das ações

**`enterprise/app/services/crm_pipeline/deals/automation_action_service.rb`**
(novo). Recebe `rule:`, `account:`, `deal:` e, por ação, delega aos serviços de
domínio, definindo `Current.executed_by = rule` para o guard anti-loop. Define:
- `move_deal_stage(params)` → `CrmPipeline::Deals::MoveStageService`
- `close_deal(params)` → `CrmPipeline::Deals::CloseService`
- `assign_deal(params)` → update do `assignee_id`
- `send_message` / `add_private_note` / `add_label` → operam na conversa
  vinculada do deal (`deal.conversations.first`), se existir.

### 5.5 Condições de negócio

**`enterprise/app/services/crm_pipeline/deals/automation_condition_service.rb`**
(novo). O `ConditionsFilterService` genérico compila condições em SQL de
conversa, que um deal não tem; por isso as condições de deal são avaliadas em
Ruby aqui, sobre o conjunto fixo de atributos de negócio. Combina as condições
da esquerda para a direita usando `query_operator` (`AND` por padrão, `OR`
quando definido). Regra sem condições sempre casa.

---

## 6. Frontend

### 6.1 Constantes
**`app/javascript/dashboard/routes/dashboard/settings/automation/constants.js`**
(modificar)
- Adicionar em `AUTOMATION_RULE_EVENTS`: `DEAL_CREATED`, `DEAL_STAGE_CHANGED`, `DEAL_CLOSED`.
- Adicionar em `AUTOMATION_ACTION_TYPES`: `MOVE_DEAL_STAGE`, `CLOSE_DEAL`, `ASSIGN_DEAL`.
- Adicionar entradas em `AUTOMATIONS` para os novos eventos (condições + ações).

### 6.2 Componentes
- `AutomationActionInput.vue` / `AutomationActions.vue`: suportar os inputs novos
  (selecionar pipeline/estágio/agente — reaproveitar `search_select`).
- Nenhum componente novo grande esperado; o form existente já renderiza por
  metadados de `constants.js`.

### 6.3 i18n
**`app/javascript/dashboard/i18n/locale/en/automation.json`** — rótulos
`DEAL_CREATED`, `MOVE_DEAL_STAGE`, `DEAL_VALUE` etc.

---

## 7. Testes

### Backend (`spec/` e `spec/enterprise/`)
- `automation_rule_spec`: validação dos novos eventos/ações.
- Listener: `deal_created` dispara regra compatível; ignora quando
  `Current.executed_by` é uma regra (anti-loop); respeita account.
- Ações: `move_deal_stage`, `close_deal`, `assign_deal`, além das de conversa —
  sucesso e captura de erro.
- Condições de negócio: valor, estágio, pipeline, moeda, responsável, status.

### Frontend (`*.spec.js`)
- `constants` expõe os novos eventos/ações.
- Render do form com gatilho de deal.

---

## 8. Riscos e mitigação

| Risco | Mitigação |
|---|---|
| Loop (automação cria deal que dispara automação) | Guard `Current.executed_by` / `performed_by_automation?` |
| Evento publicado em transação revertida | Publicar só em `after_*_commit` |
| Regra de deal sem CRM habilitado | Validação Enterprise + feature gate |
| Ação de deal sem deal vinculado à conversa | Falha silenciosa registrada (padrão do ActionService) + condição explícita |
| Duplicação de lógica | Reusar `CrmPipeline::Deals::*Service`, não reimplementar |

---

## 9. Ordem de implementação sugerida

1. Constantes backend (`automation_rule.rb` + mod Enterprise).
2. Publicação de eventos no `Deal`.
3. Listener (prepend mod).
4. Condições (`filter_keys.yml` + filter service).
5. Ações (delegando aos services existentes).
6. Constantes + UI (constants.js, i18n).
7. Testes RSpec + Vitest.
8. Lint (`rubocop`, `eslint`).

---

## 10. Como validar

```bash
# Backend
RAILS_ENV=test bundle exec rspec spec/enterprise/<automation specs>
bundle exec rubocop <arquivos alterados>

# Frontend
pnpm exec vitest run app/javascript/dashboard/routes/dashboard/settings/automation
pnpm exec eslint app/javascript/dashboard/routes/dashboard/settings/automation
```

Validação manual (GUI): habilitar `crm_pipeline`, criar regra "deal entra no
estágio X → enviar mensagem", mover um negócio e confirmar a mensagem.
