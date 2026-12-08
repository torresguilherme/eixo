# Frente 5 — Salesbot (paridade com o Kommo)

> Estado: **planejamento**. Nada codado. Aguarda aprovação do plano.
> Frentes 1–4 tratam pipeline, IA, canais e Enterprise. Esta frente fecha a lacuna
> mais visível de produto: o **Salesbot**.

## 1. O problema (diagnóstico honesto)

O Kommo vende o **Salesbot** como um **chatbot conversacional de vendas**. Depois de
comparar o produto do Kommo (site, blog de gatilhos e docs de desenvolvedor) com o que
existe no EIXO, a conclusão é que **o que foi construído na Frente 1 não é o mesmo
produto**:

- O EIXO tem `AutomationFlow`: uma **automação de pipeline orientada a eventos** — uma
  lista ordenada de passos (`action`, `wait`, `if/else`) que reage a eventos de regra
  (`conversation_created`, `message_created`, `deal_*`, `monitor_matched`).
- O Salesbot do Kommo é um **bot que conversa**: envia mensagens ricas, **faz perguntas
  e captura a resposta** em campos do lead, decide por **intenção**, tem **horário de
  ativação**, **salta** entre blocos e está **ligado a um canal**.

Ou seja: o EIXO tem uma peça útil (automação de pipeline), mas **não tem chatbot**. A
Frente 5 constrói o chatbot e o integra ao que já existe.

## 2. O que o Kommo Salesbot faz (referência)

Do material oficial:

- **Gatilhos** ("Set up the trigger") em três eixos:
  1. **Quando acontece**: pipeline (entrou/criado em etapa, responsável mudou),
     **agendado** (data/hora, semanal), **por comportamento** (formulário enviado,
     ligação recebida, e-mail) e **conversacional** (conversa iniciada/encerrada,
     nova mensagem, **primeira mensagem do dia em um canal**).
  2. **Para leads com** (filtro opcional: tag, faixa de valor…).
  3. **Horário de ativação** (funciona fora do expediente; pode marcar respostas como
     não atendidas).
- **Blocos** do bot: enviar mensagem (texto/arquivo), **enviar botões/perguntar** e
  salvar a resposta em um campo, condições sobre a resposta, **espera**, **salto**
  (*goto* outro bloco), webhook, terminar bot / devolver ao humano.
- **Sem código** (canvas visual) e **multi-canal** (WhatsApp, Telegram, Instagram,
  Facebook, widget…).

## 3. O que já existe no EIXO (base reaproveitável)

Descobertas que tornam a frente viável sem reescrever tudo:

1. **`AutomationFlow` / `AutomationFlowStep` / `AutomationFlowRun`** (Frente 1): modelo
   de fluxo, passos ordenados, estado de execução (`next_position`, `branch_path`,
   `status`, `resume_at`) e **retomada após espera** via `AutomationFlows::ResumeJob`.
   O motor de caminhada de passos (`RunService`) já é robusto.
2. **`AutomationFlows::TriggerService`**: dispara fluxos por evento com filtro de
   condições (reusa o mesmo avaliador das regras).
3. **`AutomationRules::ActionService`**: executa as ações (mensagem, rótulo, atribuir,
   mover etapa, tarefa…). Os passos de fluxo delegam para ele.
4. **Mensagens interativas prontas**: o modelo `Message` já tem os `content_type`
   **`input_select`** (botões/opções com `items`) e **`form`** (campos), com
   **`submitted_values`** guardado em `content_attributes` (ver
   `app/models/concerns/content_attribute_validator.rb` e `app/jobs/hook_job.rb`).
   O **widget** renderiza isso nativamente; Telegram/Facebook/Line também.
5. **`Messages::MessageBuilder`**: ponto único de criação de mensagem — é por onde o
   bot vai "falar" e por onde a resposta do cliente entra.
6. **Listener de conversa** (`AutomationRuleListener`): já chama
   `start_salesbot_flows` para eventos de conversa (`conversation_*`). Ponto natural
   para os gatilhos conversacionais.

**Conclusão:** dá para **evoluir** o `AutomationFlow` em dois eixos (novos tipos de
passo conversacionais e novos gatilhos) e **depois** trocar a UI de lista por um
canvas. Não é reescrita.

## 4. Desenho proposto (sub-fases, uma por vez, plano antes de codar)

Ordem: primeiro o **motor conversacional**, depois os **gatilhos e horário**, depois o
**vínculo por canal**, por fim o **canvas visual**. Cada sub-fase é entregável e testável.

### 5.1 — Passos conversacionais (perguntar e capturar resposta)

O passo que realmente falta. Reusa `input_select`/`form` + `submitted_values`.

- **Novo tipo de passo `message`** (mensagem rica): permite texto **e** opções
  (`input_select`) ou campos (`form`). Alternativa a um passo `action` genérico, com
  UI própria (bolha de bot).
- **Novo tipo de passo `ask`** (pergunta + captura): envia uma pergunta (`input_select`
  ou `form`/texto) e **pausa o run** aguardando a resposta. Quando o cliente responde:
  - grava o valor em `submitted_values` (já existe);
  - **salva a resposta em um campo** escolhido pelo admin: atributo do contato, do
    negócio, ou variável do fluxo;
  - **retoma o run** a partir do passo seguinte (reusa `ResumeJob` / o estado
    persistido, como a espera faz hoje).
- **Ponto de retomada por resposta**: o `message_created` do listener detecta que a
  mensagem responde a um passo `ask` pendente (via `content_attributes` /
  `in_reply_to`/correlação guardada no run) e continua o run.
- **Validação**: cada passo `ask` declara `target_field` (origem: contato/negócio/
  variável) e o tipo de entrada.
- **Testes**: RSpec do run (enviar pergunta → pausar → responder → retomar e gravar o
  campo; resposta inválida; timeout).

### 5.2 — Gatilhos conversacionais e horário de ativação

- **Novos gatilhos** (eventos) no fluxo:
  - `conversation_created` já existe; adicionar semânticas que o Kommo tem:
  - **`first_message_of_day`** — primeira mensagem do contato no dia (por conta/canal).
  - **`conversation_started`** / **`conversation_closed`** — já cobertos em parte por
    `conversation_created` / `conversation_resolved`; só expor na UI do fluxo.
- **Filtro "para leads com"**: já existe (`conditions`) — garantir que a UI do canvas
  exponha.
- **Horário de ativação**: novo par de campos no fluxo (`active_hours` = dias +
  faixa de horário, no fuso da conta). O `TriggerService` passa a rejeitar a execução
  fora da janela. Opção "marcar resposta como não atendida" quando fora do horário.
- **Testes**: gatilho já dispara na primeira mensagem do dia; fluxo não inicia fora da
  janela; fuso correto.

### 5.3 — Vínculo por canal (um bot por inbox)

- **Relação bot ↔ inbox**: um fluxo pode ser **habilitado para inbox(es)**
  específicos (`automation_flow_inboxes`, join). Hoje o fluxo vale para a conta toda.
- O `TriggerService` filtra por inbox quando a relação existe; sem relação, mantém o
  comportamento atual (todos os canais, retrocompatível).
- **UI**: seletor de canais no fluxo.
- **Enterprise-first**: a tabela/relação no `enterprise/`, gating pela flag
  `crm_pipeline` (mesma da Frente 1).
- **Testes**: fluxo com canal vinculado só dispara no canal; sem vínculo, dispara em
  todos.

### 5.4 — Salto e fim de fluxo (blocos nomeados)

- **Passos `goto`** (salta para um bloco nomeado) e **`end`** (encerra o fluxo /
  devolve ao humano). Habilita laços condicionais controlados e fluxos grandes sem
  aninhamento infinito.
- **Blocos nomeados**: cada passo pode ter um `label`; `goto` referencia o label.
- Proteção de laço: reusar o teto `MAX_STEPS` do `RunService`.
- **Testes**: salto para frente/trás, fim de fluxo, detecção de laço.

### 5.5 — Canvas visual (UI de nós)

- Substituir a lista (`FlowStepsEditor`) por um **editor de nós**: cartões/bolhas
  conectados, com paleta de blocos ("Enviar mensagem", "Perguntar", "Condição",
  "Espera", "Ação de CRM", "Salto", "Fim") e arraste de conexões.
- Trata-se de **UI**: o modelo de dados já suporta (passos + branches + goto). O canvas
  só precisa serializar para o formato de `steps` que o backend já entende.
- Reusar os **componentes-next** e Tailwind; sem CSS novo.
- **Testes**: Vitest do mapeamento canvas ↔ `steps` (o `helper/crm/automationFlowPayload.js`
  já tem essa camada e specs).

## 5. Fora de escopo desta frente

- IA generativa nas respostas do bot (isso é a Frente 2 / Captain).
- Canais que não suportam interativo (SMS puro) — o passo `ask` degrada para texto.
- Editor de bot em app externo.

## 6. Riscos e decisões

- **Interatividade depende do canal**: `input_select`/`form` funcionam no **widget**,
  Telegram, Facebook e Line; no **WhatsApp Cloud API** só via **template** (botões de
  template). Decisão a tomar: no `ask` para WhatsApp, usar texto numerado ("responda
  1, 2 ou 3") como fallback universal — **recomendado** — e evoluir para template
  depois.
- **Correlação pergunta↔resposta**: como saber que a resposta pertence ao `ask` do
  run? Proposta: guardar no run o `message_id` da pergunta e no `content_attributes`
  da resposta o `in_reply_to`/`automation_flow_run_id`. Precisa cobrir canais que não
  enviam reply.
- **Concorrência**: várias mensagens antes da resposta; a primeira resposta válida
  fecha o `ask` e eventuais extras são ignoradas.
- **Retrocompatibilidade**: o `AutomationFlow` atual (eventos de pipeline) precisa
  continuar funcionando; os novos passos são aditivos.
- **Reconcile/gating**: manter tudo atrás de `crm_pipeline`, sem regredir OSS/Cloud.

## 7. Testes previstos

- RSpec: run conversacional (perguntar→capturar→retomar→gravar campo), gatilhos
  conversacionais, horário, vínculo por inbox, goto/fim.
- Vitest: canvas ↔ steps; passos novos no builder.
- Validação no navegador (widget): o bot pergunta, o cliente responde, o campo é
  gravado e o lead anda de etapa.

## 8. Decisões confirmadas

O usuário pediu para fazer **tudo**, então seguimos com as recomendações abaixo e as
registramos aqui. Se algum ponto precisar mudar, ajustamos durante a sub-fase.

1. **Fallback do WhatsApp** para perguntas: **texto numerado** ("responda 1, 2 ou 3")
   como padrão universal; botões/listas nativos onde o canal suporta.
2. **Onde salvar a resposta**: oferecer **as três** opções — atributo do contato,
   atributo do negócio e **variável do fluxo** (variável como padrão).
3. **Horário de ativação**: **por fluxo**.
4. **Ordem**: 5.1 → 5.2 → 5.3 → 5.4 → 5.5.

### Decisões do 5.2

5. **Escopo**: fazer as três partes de uma vez — gatilho `first_message_of_day`,
   horário de ativação e expor os eventos conversacionais na UI do fluxo.
6. **Fora do horário**: **pular o fluxo** (o run não começa). Sem marcar como não
   atendida por ora.
7. **Primeira mensagem do dia**: detectar por **consulta à tabela de mensagens** — o
   contato não tem outro incoming na mesma inbox hoje (no fuso da conta). Sem coluna
   nova.

### Decisão do 5.3

8. **Vínculo por canal**: um fluxo pode ser habilitado para inbox(es); sem vínculo,
   vale para a conta toda (retrocompatível).
10. **Vínculo em eventos de negócio**: o negócio usa a inbox da **primeira conversa**
    vinculada; sem conversa, só fluxos sem vínculo disparam.

### Decisão do 5.4

9. **Salto/fim**: `goto` referencia um `label` de passo; `end` encerra o fluxo. Laço
   protegido pelo `MAX_STEPS` do `RunService`.
11. **Escopo do salto/fim**: `goto`, `end` e `label` existem **apenas no nível de topo**;
   os ramos de `if` continuam restritos a ação/espera, como hoje.

### Decisão do 5.5

12. **Canvas totalmente interativo**: arrastar nós e desenhar conexões; a posição de cada
    nó é persistida. O canvas é a **interface de edição**, mas salva **compilando para o
    modelo atual** (lista + `then`/`else` + `goto`/`label`): o `RunService` não muda e os
    fluxos existentes seguem válidos. Cada nó tem no máximo as saídas que o modelo
    permite (fluxo linear, dois ramos no `if`, `goto`).
