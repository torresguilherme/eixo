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
| D1 | P1 | Salesbot | O editor de fluxo abria num modal de 448 px com um canvas de 1.400 px. Os controles e as etapas ficavam fora da área visível, e não dava para arrastar os blocos | `FlowFormDialog` pede `width="full"`, que o `Dialog` não aceita (só até `5xl`), então cai em `max-w-md`. Medido no Chromium: 448 px de largura, conteúdo de 1.766 × 2.634 px, 39 controles fora da caixa, a 1440 e a 1024 px (`tmp/f58-out/01-*`) | Em correção: editor em página própria |
| D2 | P1 | Salesbot | Os botões "Então" e "Caso contrário" da condição no canvas faziam a mesma coisa (reordenar a lista). O desenho sugeria ramificações que não existem na execução | `FlowCanvasNode.vue`: os dois botões emitem `connect-start`; na execução, os ramos são listas internas da condição | Em correção |
| D3 | P2 | Salesbot | Mover um bloco para organizar o desenho mudava a ordem de execução | `FlowCanvas.onDragEnd` reordena por `positionY` | Em correção: a posição passa a ser só visual |
| D4 | **P0** | Salesbot | Ação automática indevida. O limite de 500 passos era zerado a cada retomada: mensagem → espera → salto repetia para sempre, mandando uma mensagem ao cliente a cada espera. Sem espera, o laço enviava cerca de 250 mensagens de uma vez | `RunService#perform` contava os passos numa variável local; o spec antigo aceitava "> 0 tarefas" num laço | **Corrigido** em `d4ec3cfd4f`: limites por execução no banco (200 passos, 20 mensagens) e a repetição sem pausa é barrada na execução e no simulador |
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

## Próxima ação

Construir o editor em página própria:

- rotas `crm/automations/new` e `crm/automations/:flowId`;
- cabeçalho compacto;
- canvas na área principal, com blocos-resumo;
- painel lateral do bloco selecionado;
- posição só visual;
- ligação que reflete a ordem real;
- verificações antes de salvar;
- aviso de alterações não salvas;
- visão em lista abaixo de 1024 px.

Depois, testar com Playwright usando arrasto real e gravar a interação.
