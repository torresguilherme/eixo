# Sub-fase 1.3 — Builder visual do Salesbot (fluxos)

Plano (antes de codar). Base canônica: **`eixoot/main`**. Depende de 1.1
(`dc6d4a6dc`, `33749d241`), 1.2a (`4ade47db5`, `23720275b`) e 1.2b
(`a9ae1f0f9`, `1153023d5`), já commitadas em `feat/pipeline-automation`.

## Objetivo

Dar ao EIXO uma experiência de construção de automação **visual**, próxima do
"Salesbot" do Kommo: o administrador monta um fluxo (gatilho → passos) arrastando
ações, em vez de preencher um formulário plano de condições + ações.

Hoje a UI de automação é um **form plano** (um evento, uma lista de condições, uma
lista de ações, opcionalmente um único atraso). A 1.3 entrega a camada visual.

## Ponto de partida verificado

- `AutomationRule` é **plano**: `event_name` (um), `conditions` (jsonb, lista),
  `actions` (jsonb, lista), `execution_delay` (um inteiro, minutos). Não há noção
  de **passos ordenados** nem de ramificação.
- A UI atual vive em
  `app/javascript/dashboard/routes/dashboard/settings/automation/` e renderiza o
  form por metadados de `constants.js` (`AUTOMATION_RULE_EVENTS`,
  `AUTOMATION_ACTION_TYPES`, `AUTOMATIONS[evento]`). Componentes: `AutomationRuleForm`,
  `AutomationInstantTrigger`, `AutomationWaitCondition`, `AutomationRunTypeSelector`,
  `AutomationActions`, `AutomationActionInput`, `ConditionRow`, `FilterSelect`,
  `DurationInput`.
- No frontend **não há biblioteca de grafo de nós** (só `vuedraggable` para listas).
- O CRM tem espaço de rotas próprio:
  `/crm/overview`, `/crm/pipeline`, `/crm/deals`, `/crm/settings`
  (`routes/dashboard/crm/crm.routes.js`), gate `FEATURE_FLAGS.CRM_PIPELINE`.

## Decisão de arquitetura (PRINCIPAL PONTO A CONFIRMAR)

O escopo "builder visual em nós com passos `wait` intermediários e ramificação"
exige decidir **o que é o fluxo** e **como ele é persistido**. Três caminhos:

### Opção A — Builder linear de passos (recomendada)
Um fluxo é uma **sequência ordenada de passos** disparada por um evento:
`gatilho → [passo, passo, …]`, onde cada passo é uma **ação** ou uma **espera**
(`wait` por duração) ou um **filtro** (condição que segmenta o fluxo). Sem ramos
múltiplos (sem "if/else" gráfico) nesta sub-fase.

- **Persistência:** nova tabela `automation_flows` + `automation_flow_steps`
  (ordenadas), OU estender `AutomationRule` com um jsonb `steps`. Recomendação:
  **tabela própria** (`automation_flows`/`automation_flow_steps`) para não
  sobrecarregar `AutomationRule` nem o motor de execução atual, e um **runtime**
  que converte um fluxo em uma sequência de `AutomationRule`/jobs ou executa os
  passos diretamente.
- **UI:** lista de passos **arrastável** (`vuedraggable` já disponível), cada passo
  reusando os inputs existentes (`AutomationActionInput`, condição, `DurationInput`).
  Sem canvas de grafo, sem dependência nova.
- **Execução:** para overrides → reusar o motor de espera da 1.2b (deal) e da
  conversa; um passo `wait` agenda a continuação do fluxo.
- **Prós:** sem dependência nova; reaproveita o máximo do que já existe; entrega
  valor real (montar/ordenar passos visualmente); testável.
- **Contras:** não é um grafo livre com ramos; é linear.

### Opção B — Builder de grafo de nós (canvas com ramos)
Canvas com nós conectáveis, ramos condicionais, etc. (estilo Kommo/n8n).

- **Persistência:** tabela de nós + arestas (`automation_flow_nodes`,
  `automation_flow_edges`) e um motor de grafo.
- **UI:** precisa de uma biblioteca de grafo (ex.: Vue Flow / `@vue-flow/core`) —
  **dependência nova**, com auditoria de manutenção/segurança/licença exigida pelas
  regras do repo, ou um canvas próprio (muito código, alto risco).
- **Prós:** paridade total com o Kommo.
- **Contras:** grande; nova dependência de UI; motor de grafo e semântica de ramos
  são complexos; o risco e a superfície de teste crescem muito numa sub-fase.

### Opção C — Só reformular a UI atual (sem novo modelo)
Manter o `AutomationRule` plano e apenas **melhorar a apresentação** (ex.: cards,
pré-visualização do fluxo), sem passos múltiplos.

- **Prós:** menor esforço.
- **Contras:** não entrega o "builder visual em passos" prometido; fica aquém do
  Kommo.

**Recomendação: Opção A.** Entrega um builder visual de passos com execução real,
sem dependência nova e sem reescrever o motor de automação. Ramos gráficos ficam
para uma 1.4, se necessários.

## Desenho da Opção A (se aprovada)

### Dados
- `automation_flows` (account_id, name, active, event_name, conditions jsonb,
  trigger config) — o "gatilho" do fluxo.
- `automation_flow_steps` (flow_id, position, kind [action|wait], payload jsonb) —
  um passo por linha, ordenado por `position`.
- Migração gerada via `rails g migration`.

### Runtime
- `AutomationFlows::RunService` — dispara doravante os passos em ordem; passo
  `action` delega ao mesmo `AutomationActionService` (conversa) ou
  `CrmPipeline::Deals::AutomationActionService` (negócio); passo `wait` agenda a
  continuação (reusando o motor de espera da 1.2b para negócios e o de conversa
  para conversas).
- Listener: eventos de deal/conversa passam a procurar também **fluxos** ativos
  pelo `event_name` e iniciá-los.
- Guard anti-loop e feature gates: `crm_pipeline`/`delayed_automations`, idênticos
  à 1.1/1.2.

### Frontend
- Rota nova em `/crm/automations` (ou item de menu "Salesbot"), gate `crm_pipeline`.
- Editor de fluxo: seleção de gatilho + lista arrastável de passos; cada passo
  reusa os inputs existentes; salvar/criar/editar via API nova.
- Pré-visualização linear do fluxo (não-canvas).
- i18n em `en/` (frontend) e `en.yml` (backend).

### Testes
- Backend: modelo de passos, runtime (ordem, espera, ação de negócio), listener,
  validações, feature gates, anti-loop.
- Frontend: editor de passos (montar, reordenar, remover, salvar), gatilho,
  render dos inputs.
- Regressão: motor de automação atual (form plano) inalterado.

## Riscos de produção
- **Dois motores convivendo:** fluxos novos não devem regredir o motor plano atual;
  manter `AutomationRule` intacto e adicionar o runtime de fluxos ao lado.
- **Espera encadeada:** um `wait` no meio do fluxo precisa persistir o "onde parou"
  (passo atual) e ser retomável após downtime/restart; reusar a semântica da 1.2b.
- **Fanout:** cada passo `wait` gera trabalho agendado; medir limite/expiração.
- **Ordem de deploy:** migração → backend do runtime → UI.

## Pontos a confirmar
1. **Escopo do builder:** linear (Opção A, recomendada) vs grafo de nós (Opção B)
   vs só reformular (Opção C)?
2. **Persistência:** tabela própria (`automation_flows`/`automation_flow_steps`,
   recomendada) vs reusar `AutomationRule` com um jsonb `steps`?
3. **Onde vive na UI:** rota/submenu novo "Salesbot" em `/crm/automations`
   (recomendado) vs embutir no form de automação atual?
4. **Ramos/if:** ficam fora da 1.3 (linear puro) — confirmar.

---

## Referência: o que o Kommo chama de Salesbot
- Fluxo visual com gatilho e blocos encadeáveis (mensagem, espera, condição,
  alteração de campo/etapa, tarefa), montados arrastando blocos.
- Execução por etapa, com esperas intermediárias e desvios condicionais.
- É a referência de produto; a Opção A entrega o núcleo (blocos encadeáveis +
  esperas), deixando os desvios gráficos para depois, se necessário.

---

## Decisões confirmadas com o usuário

1. **Escopo:** Opção A — builder **linear de passos** (sem grafo/ramos nesta sub-fase).
2. **Persistência:** **tabelas próprias** utomation_flows + utomation_flow_steps.
3. **UI:** novo espaço **/crm/automations** (Salesbot), gate crm_pipeline.
4. Ramos/if ficam fora da 1.3 (linear puro).


---

## Status de implementação (concluído)

### Backend
- Migração `db/migrate/20261207204341_create_automation_flows.rb`: tabelas
  `automation_flows`, `automation_flow_steps`, `automation_flow_runs`.
- Modelos: `AutomationFlow`, `AutomationFlowStep`, `AutomationFlowRun`.
- Serviços: `AutomationFlows::{CreateService, UpdateService, TriggerService,
  RunService}`; job `AutomationFlows::ResumeJob`.
- Runtime: `perform_action(action)` extraído em
  `AutomationRules::ActionService` e
  `CrmPipeline::Deals::AutomationActionService` (comportamento preservado);
  `RunService` executa passo a passo e agenda `wait` via `ResumeJob`, com
  `Current.reset` entre passos.
- `send_attachment` fica **fora** do vocabulário de passos de fluxo
  (`AutomationFlowStep::UNSUPPORTED_ACTIONS`), pois fluxos não têm file store.
- Hooks nos listeners (conversa e negócio) iniciam fluxos ativos pelo `event_name`.
- API CRUD: `Api::V1::Accounts::AutomationFlowsController` + policy + views jbuilder.
- `AutomationRule::EVENTS` e `DEAL_EVENTS` definem os gatilhos aceitos.

### Frontend
- Rota `crm_automations_index` em `/crm/automations` (gate `crm_pipeline`,
  meta admin) e item de menu "Salesbot".
- Página `AutomationsPage.vue` (lista + criar/editar/ativar/excluir).
- `FlowFormDialog.vue` (nome, gatilho, passos, ativo) e `FlowStepsEditor.vue`
  (lista arrastável via `vuedraggable` + mover/remover) com `FlowStepRow.vue`
  (ação reusando `AutomationActionInput`, ou espera).
- API/store/helper: `api/crm/automationFlows.js`, `stores/crm/automationFlows.js`,
  `helper/crm/automationFlowPayload.js`.
- i18n `CRM.AUTOMATIONS.*` e `CRM.NAV.AUTOMATIONS` em `en/crm.json`.

### Testes
- Backend: 31 exemplos (modelos, serviços, job, controller) — 0 falhas;
  regressão 206 exemplos do motor de automação (conversa + 1.1/1.2) — 0 falhas.
- Frontend: 20 testes Vitest (payload, store, editor de passos) — 0 falhas.
- RuboCop e ESLint sem offenses (um aviso de chave i18n dinâmica, padrão já usado
  em `AutomationRuleForm.vue`).

### Fora do escopo da 1.3 (conforme decidido)
- Ramos/condições gráficas (if/branch) — próxima sub-fase.
- Edição de condições do gatilho na UI (o backend aceita `conditions`).
