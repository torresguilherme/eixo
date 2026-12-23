# Fase 5.8 — homologação comercial profunda

Começou em 23/12/2026. Produção: beta.20 (`a59d865967`), sem alteração.

| Item | Valor |
|---|---|
| Branch | `feat/homologacao-comercial-f5-8`, a partir de `origin/main` `4f122de0f7` |
| Worktree | `tmp/f58-worktree`; o `node_modules` é uma junção para `../fase4-worktree/node_modules`, e o `.husky/_` foi copiado do `fase5-worktree` |
| Laboratório | contêiner `eixo-f42-dev`, cópia `/candidate-f5`, servidor em `http://127.0.0.1:31634` (rebuild: `sh /tmp/f5-web.sh`) |
| Fixtures | `tmp/f5-ipe-admin.json` (Helena, conta 26), `tmp/f5-ipe-vendedora.json` (Bianca), `tmp/f5-fx-volume.json` (conta 27) |
| Explorador | `node tmp/f5-explore.cjs <fixture> tmp/f58-steps/<roteiro>.cjs tmp/f58-out/<pasta> <largura>` |
| Specs no laboratório | `env -u VITE_RUBY_PUBLIC_OUTPUT_DIR -u VITE_RUBY_MODE RAILS_ENV=test POSTGRES_HOST=eixo-f2-pg POSTGRES_USERNAME=postgres POSTGRES_DATABASE=eixo_f42_spec REDIS_URL=redis://eixo-f2-redis:6379/14 DISABLE_ENTERPRISE=true bundle exec rspec …` |

Regras desta fase:

- **Nada vai para a produção.**
- **Sem push e sem merge.**
- **IA:** sem chamadas pagas.
- **Mensagens e cobranças:** nenhuma real.
- **Aprovação de uma funcionalidade:** só quando o comportamento foi
  verificado. Carregar a tela, não dar erro ou responder HTTP 200 não
  basta.

As capturas mencionadas no pedido não chegaram com a mensagem. Os
problemas foram reproduzidos diretamente no laboratório.

## Registro de defeitos

| # | Gravidade | Módulo | Defeito | Evidência | Situação |
|---|---|---|---|---|---|
| D1 | P1 | Salesbot | O editor de fluxo abria num modal de 448 px com um canvas de 1.400 px. Os controles e as etapas ficavam fora da área visível, e não dava para arrastar os blocos | `FlowFormDialog` pede `width="full"`, que o `Dialog` não aceita (só até `5xl`), então cai em `max-w-md`. Medido no Chromium: 448 px de largura, conteúdo de 1.766 × 2.634 px, 39 controles fora da caixa, a 1440 e a 1024 px (`tmp/f58-out/01-*`) | **Corrigido** em `1a38db8ba9`: editor em página própria, sem estouro de 390 a 1920 px |
| D2 | P1 | Salesbot | Os botões "Então" e "Caso contrário" da condição no canvas faziam a mesma coisa (reordenar a lista). O desenho sugeria ramificações que não existem na execução | `FlowCanvasNode.vue`: os dois botões emitem `connect-start`; na execução, os ramos são listas internas da condição | **Corrigido** em `1a38db8ba9`: o bloco mostra os ramos e o número de etapas de cada um, editados no painel |
| D3 | P2 | Salesbot | Mover um bloco para organizar o desenho mudava a ordem de execução | `FlowCanvas.onDragEnd` reordena por `positionY` | **Corrigido** em `1a38db8ba9`: arrastar move só o desenho; a ordem muda ao ligar blocos ou pelas setas do painel |
| D4 | **P0** | Salesbot | Ação automática indevida. O limite de 500 passos era zerado a cada retomada: mensagem → espera → salto repetia para sempre, mandando uma mensagem ao cliente a cada espera. Sem espera, o laço enviava cerca de 250 mensagens de uma vez | `RunService#perform` contava os passos numa variável local; o spec antigo aceitava "> 0 tarefas" num laço | **Corrigido** em `d4ec3cfd4f`: limites por execução no banco (200 passos, 20 mensagens) e a repetição sem pausa é barrada na execução e no simulador |
| D6 | P2 | Salesbot | O editor esperava as listas de canais e funis para desenhar o fluxo, cerca de 6 s em carga fria | Medido nas requisições do laboratório | **Corrigido** em `1a38db8ba9`: só o fluxo bloqueia o desenho |
| D7 | P3 | Salesbot | Salvar não avisava sobre salto quebrado nem sobre etapa inalcançável; o backend só descobre o salto quebrado ao executar | `flowIssues` no front; no backend a validação continua só em execução | Front **corrigido** em `1a38db8ba9`; backend pendente |
| D5 | P2 | Salesbot | Uma falha de envio numa etapa de mensagem era registrada como "agent_replied" | A etapa falhava, o laço continuava e a checagem seguinte sobrescrevia o motivo | **Corrigido** em `d4ec3cfd4f` |

## Salesbot — auditoria

- **Editor:** canvas próprio em Vue (`FlowCanvas.vue`), sem biblioteca
  de grafos. Usa pointer events e transformação CSS para zoom e
  deslocamento.
- **Modelo:**
  - `automation_flows`: nome, descrição, evento, `active`, horário de
    ativação, `stop_on_agent_reply` e canais em
    `automation_flow_inboxes`;
  - `automation_flow_steps`: `kind`, `payload`, `position`,
    `position_x` e `position_y`;
  - `automation_flow_runs`: posição, situação, motivo, ramo,
    variáveis e, desde D4, os totais de passos e mensagens.
- **Execução:** é uma lista em ordem.
  - `if` tem os ramos `then` e `else` dentro do payload, e eles aceitam
    só ações e esperas.
  - `goto` salta para uma etapa nomeada, só no nível de cima.
  - `end` encerra.
  - `wait` e `ask` estacionam a execução, que o `ResumeJob` retoma.
- **Tipos de etapa:** `message`, `ask`, `survey`, `action` (ações de
  regra: etiqueta, responsável, etapa, tarefa, webhook…), `wait`, `if`,
  `goto` e `end`.
- **Estados:** não há rascunho nem versionamento. O fluxo está ativo ou
  inativo. Desativar faz as execuções em andamento pararem na etapa
  seguinte (`flow_inactive`).
- **Intervenção humana:** `stop_on_agent_reply` encerra a execução
  quando um atendente responde (`agent_replied`).

## Unidade B1 — editor do Salesbot

| Item | Valor |
|---|---|
| Commits | `d4ec3cfd4f` (execução), `1a38db8ba9` (editor) |
| Tela | `crm/automations/new` e `crm/automations/:id` (só administrador, como a lista) |

**Elementos verificados com mouse real (Playwright, Chromium, 1440 px):**

| Elemento | Resultado |
|---|---|
| Novo fluxo | Abre a página e oferece os modelos |
| Modelo Boas-vindas | Desenha 3 blocos e começa inativo |
| Indicador "Alterações não salvas" | Aparece ao editar |
| Arrastar o bloco 2 em +320/+40 | O bloco se move na mesma medida, a ordem fica igual e o painel abre a etapa |
| Ligar o bloco 1 ao último | O último passa a ser o 2º |
| Ctrl+Z | Desfaz a ligação |
| Afastar | O zoom vai de 100% para 83% |
| Salvar | A URL muda para `/automations/:id` e o estado mostra "Salvo" |
| Recarregar | Posições relativas e ordem idênticas |
| Sair com alterações | Pede confirmação; "Continuar editando" mantém a página e "Descartar e sair" volta à lista |

Console e HTTP: sem erros. Roteiro: `tmp/f58-steps/02-salesbot-editor.cjs`.

**Evidência:**

- capturas em `tmp/f58-out/02-1440`;
- gravação `tmp/f58-out/02-1440/salesbot-editor-arrastar-ligar-salvar.webm`;
- antes da correção: `tmp/f58-out/01-*`.

**Responsividade** (`tmp/f58-steps/03-salesbot-views.cjs`): 390 claro, 768
escuro, 1024 claro e 1920 escuro, sem estouro horizontal e sem erros.

- A partir de 1024 px: desenho e painel.
- Abaixo de 1024 px: aviso e lista com as configurações.

Corrigidos durante a verificação:

- cabeçalho encolhendo a 390 px;
- configurações com altura zero na lista;
- carga lenta.

**Testes:**

| Conjunto | Resultado |
|---|---|
| RSpec, automações e listeners | 394 exemplos, 0 falhas |
| Vitest, helpers e componentes do CRM | 0 falhas |
| `flowGraph.spec.js` | Novo |
| `FlowCanvas.spec.js` | Refeito: arrastar com pointer events, seleção sem movimento, teclado, alças |
| ESLint | 0 erros; os 9 avisos de chave dinâmica seguem o padrão do módulo |
| RuboCop | Sem ofensas |
| Build de produção do Vite | Ok |

**Mudanças de comportamento a comunicar:**

- Um fluxo novo, inclusive a partir de um modelo, começa **inativo**.
- "Testar" com alterações não salvas vira "Salvar e testar". O teste
  sempre salvava; agora isso fica dito.
- Arrastar um bloco não muda mais a ordem.

**Limitações:**

- Desfazer e refazer valem para a sessão da página.
- No celular, o fluxo é editado em lista, sem desenho.
- Os modelos ainda não foram executados de ponta a ponta no laboratório.

## Próxima ação

1. Executar os modelos no laboratório (Boas-vindas, Follow-up de
   proposta, Qualificação rápida, Pós-venda, Reconquistar e os de
   segmento), com mensagens só no banco local.
2. Verificar:
   - disparo duplicado;
   - concorrência e idempotência;
   - pausa e parada por resposta do atendente;
   - convivência com as automações e o agente de IA.
3. Validar no backend o salto para etapa inexistente (D7).
4. Etapa C: Financeiro e o campo de dinheiro compartilhado.
