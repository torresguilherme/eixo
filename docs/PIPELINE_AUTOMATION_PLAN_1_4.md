# Plano — Frente 1.4: ramos condicionais (if/else) no Salesbot

Continuação da 1.3 (builder linear de passos). A 1.4 adiciona **desvio
condicional** ao fluxo: um passo `if` que avalia condições de negócio e segue
por um caminho `then` ou `else`.

## Decisões confirmadas com o usuário

1. **Modelo de dados:** passo `if` com ramos **aninhados no payload**
   (`{ conditions, then: [...steps], else: [...steps] }`). Reusa a tabela
   `automation_flow_steps` sem migração estrutural; os passos dos ramos vivem
   dentro do JSON do `if`.
2. **Profundidade:** **um nível de if, sem aninhar** — os ramos contêm apenas
   ações e esperas (não outros `if`).
3. **Condições:** as **mesmas condições de deal do gatilho**
   (`CrmPipeline::Deals::AutomationConditionService`: deal_value, stage,
   pipeline, currency, assignee, status).

## Modelo

### Passo `if`
- Novo `kind`: `if` (além de `action` e `wait`).
- `payload` do `if`:
  ```json
  {
    "conditions": [
      { "attribute_key": "deal_value", "filter_operator": "is_greater_than",
        "query_operator": "AND", "values": ["1000"] }
    ],
    "then": [ { "kind": "action", "payload": {...} }, { "kind": "wait", "payload": {...} } ],
    "else": [ ... ]
  }
  ```
- `then` e `else` são listas de passos **apenas** `action`/`wait` (sem `if`).
- Validação: `conditions` não vazia; `then`/`else` podem ser vazias (ramo
  vazio é um no-op); nenhum passo de ramo pode ser `if`; ações dos ramos
  passam pela mesma validação das ações do topo (`UNSUPPORTED_ACTIONS`,
  vocabulário de `AutomationRule`).

### Persistência
- `AutomationFlowStep::KINDS` passa a `%w[action wait if]`.
- O `payload` aninhado é jsonb — não há coluna nova nem tabela nova.
- `ordered_steps=` continua recebendo a lista de topo; o normalizador dos
  serviços precisa **sanitizar os ramos** (permitir só `kind`/`payload`).

## Runtime

`AutomationFlows::RunService` deixa de ser um "walk linear simples" e passa a
**percorrer uma pilha de listas de passos**, para que um `if` empilhe o ramo
escolhido:

- Estado persistido: `next_position` (posição na lista **atual**) já existe.
  Para ramos, adiciona-se o **caminho do ramo** ao run, ex.:
  `branch_path` = `[{ "step_position": 2, "branch": "then", "position": 0 }]`.
  Simples e serializável em jsonb.
- Ao encontrar um passo `if`:
  1. Avalia `conditions` com `CrmPipeline::Deals::AutomationConditionService`
     (reusando o `automation_flow` como fonte de condições — mesmo padrão do
     `TriggerService`).
  2. Empilha o ramo (`then`/`else`) e continua a execução a partir do índice 0
     daquele ramo; ao esgotar o ramo, **desempilha** e retoma o topo após o
     `if`.
- `wait` dentro de um ramo: suspende normalmente, guardando o `branch_path` +
  `position` do ramo no run (retomável, idempotente — mesmas garantias da 1.3).
- Guardas: `flow_inactive`, `subject_gone`, e `send_attachment` continuam fora.

### Por que `branch_path` e não só `next_position`
Um `wait` pode estar dentro de um ramo; o run precisa saber em qual lista
estava e em que ponto retomar. O `branch_path` é a pilha de "onde estou",
persistida como jsonb (mesma abordagem de payload do passo).

## Frontend

- **Editor de passos** (`FlowStepsEditor`/`FlowStepRow`): além de "Adicionar
  ação" e "Adicionar espera", um botão **"Adicionar condição"** cria um passo
  `if`.
- **Editor do `if`** (`FlowIfStep.vue`, novo): lista de condições (reusa
  `ConditionRow` + `useAutomationValues`/`getConditionDropdownValues` como no
  gatilho) + dois blocos de passos (`then`/`else`) que reusam o mesmo editor de
  passos (ações/esperas, sem `if`).
- Reuso do `AutomationInstantTrigger`/`ConditionRow` já existentes para a
  edição de condições.
- i18n `CRM.AUTOMATIONS.IF.*` em `en/crm.json`.
- Renderização: ramos mostrados indentados com rótulos "Se / Senão".

## Testes

- Modelo: validação do payload do `if` (condições obrigatórias, ramos só com
  action/wait, rejeição de `if` aninhado e de `send_attachment` no ramo).
- Runtime: escolha do ramo por condição (then/else), ramo vazio, `wait` dentro
  do ramo (suspende e retoma), fluxo sem `if` inalterado.
- Serviços/Create/Update: sanitização dos ramos aninhados.
- Controller: aceitar `steps` com payload aninhado (permit).
- Frontend: editor do `if` (adicionar/remover condições e passos de ramo),
  payload helper do `if`.
- Regressão: 1.3 + motor plano.

## Riscos de produção
- **Payload aninhado profundo:** embora só um nível, o jsonb aninhado precisa de
  validação estrita para não aceitar lixo arbitrário.
- **Retomada com pilha:** um `wait` no ramo precisa persistir o `branch_path`
  corretamente e não replays (mesmo claim atômico da 1.3).
- **Fanout:** inalterado (um run por fluxo/assunto).

## Fora de escopo (confirmado)
- Ifs aninhados (recursivo).
- Condições de conversa/contato no `if` (só deal, alinhado ao gatilho).
