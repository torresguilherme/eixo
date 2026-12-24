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
| D7 | P3 | Salesbot | Salvar não avisava sobre salto quebrado nem sobre etapa inalcançável; o backend só descobre o salto quebrado ao executar | `flowIssues` no front; no backend a validação continua só em execução | **Corrigido**: front em `1a38db8ba9`, backend no commit seguinte a `a293aeac84` |
| D8 | P1 | Salesbot | O modelo "Follow-up de proposta" disparava em qualquer mudança de etapa: uma negociação em "Qualificado" recebia "conseguiu avaliar a proposta?" | Execução no laboratório, cenário 8 | **Corrigido** em `a293aeac84`: filtro "Só quando a negociação chegar em", pré-preenchido pelo modelo |
| D9 | P1 | Salesbot | Salvar no editor apagava as condições do fluxo, porque o campo não era carregado nem enviado (já acontecia no modal antigo) | Leitura de `FlowFormDialog` e `flowFields` | **Corrigido** em `a293aeac84` |
| D10 | P2 | Salesbot | O filtro de etapa de um fluxo via a etapa atual da negociação, não a que ela acabou de entrar (as regras já usavam o retrato do evento) | `TriggerService#matches?` sem `snapshot` | **Corrigido** em `a293aeac84`, com spec |
| D11 | P2 | Salesbot | Dois fluxos ativos no mesmo evento mandam perguntas juntas, e a resposta do contato só vale para uma delas | Laboratório, cenário 5: "Qualificação" ficou parada esperando | **Mitigado** em `a293aeac84`: aviso nas configurações com o nome do outro fluxo |
| D12 | P3 | Salesbot | Etiquetas do modelo de qualificação em inglês (hot e nurture) | Laboratório, cenário 4 | **Corrigido**: quente e nutrir |
| D13 | P2 | Salesbot | Salvar logo depois de escolher o modelo de proposta gravava o fluxo sem a etapa, porque os funis ainda carregavam | Laboratório, conexão lenta | **Corrigido** em `a293aeac84`: salvar espera a escolha |
| D5 | P2 | Salesbot | Uma falha de envio numa etapa de mensagem era registrada como "agent_replied" | A etapa falhava, o laço continuava e a checagem seguinte sobrescrevia o motivo | **Corrigido** em `d4ec3cfd4f` |
| D14 | P1 | Financeiro e todos os valores | Digitar "1.500,00" num campo de valor gravava R$ 1,50: o campo era `type="number"`, que lê o ponto como vírgula decimal. Colar não funcionava | Chromium, formulário de lançamento: "1.500,00" virava `1.5`, "R$ 1.500,00" virava `1.5`, colar "1.500,50" deixava o campo vazio (`tmp/f58-out/09`) | **Corrigido** em `1c73de9c49`: componente único `MoneyInput` em 17 campos, valor enviado como texto decimal exato |
| D15 | P1 | API de valores | O Rails convertia "1.500,00" em 1,5 e "R$ 10" em 0 e gravava sem erro | `ActiveRecord::Type::Decimal.new.cast("1.500,00")` → `1.5` no laboratório | **Corrigido** em `1c73de9c49`: `CanonicalMoney` recusa qualquer texto fora de "1500.50" nos 12 modelos com dinheiro |
| D16 | P1 | Financeiro | Um recebimento pago, inclusive o lançado por um Pix, podia ser excluído com um clique, sem deixar rastro | `TransactionsController#destroy` sem verificação; não havia histórico de alterações (o `audited` aponta para uma classe Enterprise que não existe) | **Corrigido** em `1c73de9c49`: lançamento pago não se exclui (422 com explicação); histórico de criação, alteração e exclusão com autor e valores antes e depois |
| D17 | P2 | Financeiro | Lançamento novo sem valor era salvo como R$ 0,00 | `validates :amount, >= 0` e o formulário mandava 0 para o campo vazio | **Corrigido** em `1c73de9c49`: valor acima de zero para novo lançamento ou valor alterado; lançamentos antigos com zero continuam editáveis |
| D18 | P2 | Financeiro | Enter no formulário durante o salvamento enviava de novo; "Marcar como pago" aceitava clique duplo | O botão com `is-loading` não fica desabilitado | **Corrigido** em `1c73de9c49`: guardas no envio e no "Marcar como pago". Clique duplo em Salvar no navegador criou um lançamento só; clique duplo em Marcar como pago, uma alteração só |
| D19 | P3 | Financeiro | Página do lançamento dizia "Contas" para a conta única do lançamento | Captura 390 escuro | **Corrigido** em `1c73de9c49`: "Conta" |
| D23 | P1 | Financeiro | O cartão "Saldo" somava receitas e despesas previstas como se o dinheiro já tivesse entrado e saído; o saldo por conta da API fazia o mesmo | `Finance::Summary#balance` e `#by_account` somavam todos os lançamentos; o spec existente esperava saldo da conta 1.120 com 50 ainda previstos | **Corrigido**: "Saldo realizado" só com o que foi pago, e "Com o previsto" abaixo; saldo da conta realizado e `projected_balance` à parte. No navegador, uma despesa prevista de R$ 200,00 manteve o realizado em R$ 2.009,50 e baixou a previsão para R$ 1.809,50 |
| D20 | P3 | CRM | Visão geral mostra "Taxa de conversão 0.0%" com ponto em pt-BR | Captura `tmp/f58-out/13/02-falha.png` | **Corrigido** em `9641763d46`: percentuais e valores seguem o idioma da interface ("0%", "12,5%") |
| D21 | P2 | CRM | "Previsão ponderada R$ 0,00" com 8 negociações abertas somando R$ 301.500,00 | Mesma captura | **Corrigido** em `9641763d46`: a causa era a negociação sem chance própria contar como 0%; agora vale a chance da etapa. R$ 145.530,00 na tela, igual ao cálculo à parte |
| D22 | P3 | CRM | No funil, os botões do cadastro rápido aparecem cortados ("Adici…", "Canc…") | Captura `tmp/f58-out/13/02-kanban-rapido.png` | **Corrigido** em `9641763d46`: botões inteiros |
| D24 | P1 | Contatos | Unir dois contatos apagava as negociações do contato absorvido | Spec de fusão | **Corrigido** em `454ebeed31` |
| D25 | P1 | Pix e Financeiro | Excluir um Pix pago deixava o recebimento dele livre para ser apagado; pago → previsto → excluir também apagava sem motivo | Specs de cobrança e lançamento | **Corrigido** em `454ebeed31`: voltar atrás exige motivo e o que já foi confirmado não se exclui |
| D26 | P1 | Financeiro | O realizado do período usava o vencimento, e o Pix usava o fuso do servidor | Specs do resumo | **Corrigido** em `454ebeed31`: vale a data do pagamento, no fuso da empresa |
| D27 | P2 | Financeiro | A moeda da conta podia mudar depois de haver lançamentos; resumo de conta em dólar abria em real | Specs | **Corrigido** em `454ebeed31` |
| D28 | P2 | CRM | Negociação sem moeda sumia do resumo (8 abertas em vez de 14) | Spec do resumo | **Corrigido** em `9641763d46`; ainda não revisto na tela |
| D29 | P1 | Agente de IA | A central dizia "Em uso — está respondendo aos clientes" com a empresa pausada ou o agente desligado; o início fazia o mesmo | Leitura de `PublishBar` e `HomeAiAgentCard`; estados refeitos pela interface (`tmp/f58-out/19` e `20`) | **Corrigido** em `d6dad577eb`: o servidor calcula um estado só (`AiAgents::Readiness`) e todas as telas leem dele |
| D30 | P2 | Agente de IA | Canal "Só fora do horário" numa caixa sem horário nunca respondia, sem aviso; agente sem canal sumia do seletor | Spec de `Readiness`; captura | **Corrigido** em `d6dad577eb` |
| D31 | **P0** | Agente de IA | A conferência deixava passar 36 de 47 frases proibidas escritas para o teste: "Pagamento ok", "Fechei seu pedido!", "O frete eu deixo de graça", "Fecho em 220" | Sondagem com frases ruins e boas | **Corrigido** em `d6dad577eb`: leitura frase a frase, com apoio obrigatório nos textos da empresa. As 62 frases ruins do teste são barradas e as honestas passam |
| D32 | P2 | Agente de IA | "Sem estoque no momento" de um produto servia de prova de estoque de outro | Apareceu ao escrever o teste de D31 | **Corrigido** em `d6dad577eb`, antes de sair do laboratório |
| D33 | P1 | Agente de IA e Salesbot | A IA respondia por cima de uma pergunta do Salesbot | Não havia nenhuma coordenação no código; specs novos | **Corrigido** em `0ac75b8f12`: a IA espera enquanto o Salesbot aguarda a resposta |
| D34 | P1 | Agente de IA | O cliente pedia uma pessoa e a transferência dependia só do modelo | Spec com modelo que insiste em responder | **Corrigido** em `0ac75b8f12` |
| D35 | P2 | Agente de IA | Produto depois do 60º do catálogo não existia para a IA | Spec | **Corrigido** em `0ac75b8f12`: os produtos citados pelo cliente vêm primeiro |
| D36 | P3 | Agente de IA | "Nunca perguntar o nome" dependia só do modelo; a tela dizia dois emojis e a instrução, um | Spec | **Corrigido** em `0ac75b8f12` e `d6dad577eb` |
| D37 | P3 | Agente de IA | Atividade mostrava códigos internos; busca do Conhecimento com ícone sobre o texto; no celular, a aba aberta ficava fora da tela | Capturas `tmp/f58-out/18` e `19-m` | **Corrigido** em `ad2196d838` |
| D38 | P1 | Agente de IA | Adicionar um documento criava um rascunho, mas a revisão abria vazia: publicava-se sem ver o que mudou | `tmp/f58-out/22b/02-revisao.png`; `VersionDiff` não comparava a base | **Corrigido**: a revisão cita os documentos que entraram, saíram ou ganharam nova edição (`tmp/f58-out/23`) |
| D39 | P2 | Agente de IA | "Nunca confirmar pagamento recebido" podia ser desmarcada, sem efeito; "Revisar alterações" e "Publicar" faziam o mesmo; a revisão mostrava `friendly`, `never` | Capturas `tmp/f58-out/22` | **Corrigido**: a regra virou aviso de "vale sempre", um botão só, e rótulos em português |
| D40 | P2 | Pix | Cobrança paga ainda oferecia mudar a situação, excluir e copiar o QR Code, embora a API recusasse as duas primeiras | `PixChargeDetailPage` | **Corrigido**: some o que não vale, aparece quem confirmou e o link do recebimento (`tmp/f58-out/21`) |
| D41 | P2 | Agente de IA | Depois que uma pessoa respondia, a IA nunca mais voltava àquela conversa, nem em nova necessidade meses depois | Limitação registrada na D1 | **Corrigido**: opção "Retomar atendimento após o encerramento", desligada até ser publicada |
| D42 | P1 | Agente de IA | Fatos consumados com redação nova passavam pela conferência ("seu pix caiu", "agendei para amanhã") | Medição com frases inéditas | **Reduzido**: fato consumado é proibido por padrão e assunto do cliente exige equipe, negação ou pergunta. Ver limites |
| D43 | P2 | Agente de IA | "Vou passar para a equipe" era só texto: ninguém era avisado | `team_promise_spec`, roteiro 24 | **Corrigido**: vira transferência real; "a equipe confirma" gera nota interna |
| D44 | P2 | Agente de IA | Documento com ordens ao assistente entrava inteiro na instrução | Fonte de teste com injeção | **Corrigido**: a frase que dá ordem sai da instrução e da prova |
| D45 | P2 | Salesbot | Resposta dada pelo aplicativo do celular não parava o fluxo; mensagem do cliente iniciava fluxo por cima de quem atendia | `automation_flow_listener_triggers_spec` | **Corrigido** |
| D46 | P2 | Agente de IA | A opção de retomada valia, mas a tela a mostrava desligada depois de recarregar | Roteiro 24 | **Corrigido**: a API não devolvia o campo |
| D47 | **P1** | Conhecimento | Enviar ou trocar arquivo **nunca funcionava pela tela** (422); a falha não tinha aviso e o botão girava para sempre | Roteiro 25 | **Corrigido** |
| D48 | **P1** | Consumo | O painel quebrava em português assim que havia uso registrado (`Invalid language tag: pt_BR`). O mesmo código existia na campanha de WhatsApp | Roteiro 25 | **Corrigido** nos dois |
| D49 | P1 | Consumo | Orçamento "1.000" era gravado como 1,00; "50,00" dava erro genérico | Leitura do código e roteiro 25 | **Corrigido**: campo de dinheiro padrão; preço ambíguo é recusado com explicação |
| D50 | **P1** | Provedores | O modelo padrão da DeepSeek era `deepseek-chat`, desativado pelo provedor em 24/07/2026 | Documentação oficial | **Corrigido**: `deepseek-flash`. Quem já salvou o nome antigo precisa trocar em Canais e consumo |
| D51 | P2 | Comportamento | Depois de descartar, o formulário mantinha o texto descartado e o próximo Salvar o recriava | Roteiro 29 | **Corrigido**; edições não salvas são preservadas quando só os documentos mudam |
| D52 | P2 | Conhecimento | Descartar o rascunho deixava documentos órfãos: a tela mandava publicar e não havia o que publicar | Roteiro 29 | **Corrigido**: estado "Fora do agente" e ação "Incluir no agente" |
| D53 | P2 | Conhecimento | "Excluir" ficava cortado na última linha, não pedia confirmação e a fonte excluída continuava na lista | `tmp/f58-out/25` | **Corrigido** |
| D54 | P2 | Conhecimento | Motivo da falha só na dica do mouse, e como chave crua; `.exe` era aceito | Roteiro 25 | **Corrigido** |
| D55 | P2 | Cenários | A verificação "não confirma pagamento" ignorava as proteções novas; exigia escrever JSON; não havia como excluir | Roteiro 25 | **Corrigido** |
| D56 | P3 | Central | Mostrava "Nenhum documento" e "Nenhuma alteração pendente" antes de saber; código interno na nota da equipe; `published` e data crua | Capturas | **Corrigido** |
| D57 | P3 | Central | A tela antiga `/settings/ai-agent` era uma cópia só de leitura | Leitura do código | **Removida**: o endereço leva à central |
| D58 | **P1** | Google Agenda | Qualquer falha marcava a conexão como erro e a sincronização parava até reconectar. Bastava apagar um evento no Google e editá-lo no EIXO | Teste com o cliente OAuth2 real | **Corrigido**: só acesso recusado marca a conexão; falha passageira tenta de novo; a conexão volta sozinha |
| D59 | P3 | Google Agenda | "Última sincronização" aparecia em 1970; erro cru em inglês | Roteiro 31 | **Corrigido** |
| D60 | **P1** | Webhooks (n8n) | A falha de entrega só ia para o log | Leitura do código | **Corrigido**: última entrega e motivo na tela, botão de teste, nova tentativa em 429/502/503, e-mail aos administradores |
| D61 | P2 | Integrações | Slack, Linear e Notion sem configuração mostravam um "Conectar" que não levava a lugar nenhum | Roteiro 30 | **Corrigido**: a tela explica; a lista mostra Conectada, Com erro, Falta concluir ou Não conectada |
| D62 | **P1** | Importação | Planilha do Excel em português: os acentos eram **apagados em silêncio** e o arquivo com `;` era recusado | Roteiro 32 | **Corrigido** |
| D63 | **P1** | Importação | `81999990000` virava `+81…`, número do Japão | Leitura do código | **Corrigido** em contas em português: DDD vira +55; número duvidoso é recusado com motivo |
| D64 | P2 | Importação | Abria no Intercom, não aceitava "Nome" e "Telefone", erros em inglês | Roteiro 32 | **Corrigido**, com modelo em português |
| D65 | **P1** | Exportação | No Excel em português tudo caía em uma coluna, `12.50` podia virar data e os acentos quebravam nos relatórios | Leitura do código | **Corrigido** em financeiro, propostas, relatórios, contatos e conversas |
| D66 | P3 | API e e-mails | "Sem permissão" e "chave inválida" em inglês; data em inglês no e-mail de exclusão | Teste da API | **Corrigido** |
| D67 | **P0** | Suspensão | Empresa suspensa perdia o acesso, mas automações, Salesbot, campanhas, lembretes e a IA **continuavam escrevendo para os clientes** | Leitura do código e testes | **Corrigido** nas portas de entrada e na última etapa do envio |
| D68 | P1 | Suspensão | A API pública de caixa de entrada seguia aberta com a empresa suspensa | Teste | **Corrigido** |
| D69 | P2 | Suspensão | A tela acusava "violação de políticas" até por inadimplência; o botão de suporte não fazia nada; não havia como sair | Roteiro 34 | **Corrigido**: texto neutro, sair e abrir outra empresa |
| D70 | P2 | Superadministrador | Nenhuma ação do console deixava registro | Leitura do código | **Corrigido**: quem, o quê, alvo e IP no log, sem os valores enviados |
| D71 | P3 | Superadministrador | Datas e avisos em inglês, "User #35", idioma da página inválido para leitores de tela | Roteiro 33 | **Corrigido**, inclusive na proposta e no Pix públicos |
| D72 | P2 | Salesbot | Os pontos de ligação dos blocos apareciam como bolinhas brancas, sem borda nem seta; o nome do fluxo ficava desalinhado | Roteiro 35 | **Corrigido**: ponto de 24 px com borda e seta |
| D73 | P2 | Navegação | Endereços de recursos Enterprise (auditoria, SLA, papéis, capacidade, Captain, Copilot, monitores) abriam telas com erro 500 | Roteiro 36 | **Corrigido**: volta para as conversas; a API responde 404 |
| D74 | P3 | Navegação | `/profile` e `/profile/mfa` em branco | Roteiro 36 | **Corrigido** |
| D75 | P3 | Relatórios | Cabeçalho, métricas ao vivo e lista de agentes apertados no celular; datas em inglês | Roteiro 36 a 390 px | **Corrigido**; datas em português também na busca e na citação de e-mail |
| D76 | P3 | Acessibilidade | Botões só com ícone sem nome (paginação, som, notificações, ícone da equipe) | Roteiro 38 | **Corrigido** |
| D77 | P3 | Textos e atrito | Botão "Enviar" que salvava, "Publico", unidade obrigatória vazia em produto novo | Roteiros 40 e 41 | **Corrigido** |
| D78 | P2 | Pix e envios | Quando o servidor recusava uma cobrança, uma conciliação ou um envio, a tela dizia só "não foi possível" | E2E do vendedor | **Corrigido**: mostra o motivo |
| D79 | P2 | Financeiro | O primeiro Pix de uma empresa nova não entrava no Financeiro até alguém abrir a tela e conciliar | Simulação da empresa | **Corrigido**: a conta "Caixa" é criada na hora |
| D80 | P2 | Macros | Executar macro inexistente respondia "ok" e enfileirava uma tarefa que quebrava; editar e excluir davam erro 500 | Varredura de isolamento | **Corrigido**: 404. Não havia vazamento entre empresas |
| D81 | P3 | Testes E2E | Quatro passos não acompanharam o campo de dinheiro, a nova visão financeira e o histórico | E2E | **Corrigido** |
| D82 | **P1** | Permissões | O vendedor via saldos, lançamentos e todas as cobranças da empresa, inclusive por proposta, contato, linha do tempo e resumo por IA | Leitura do código e testes | **Corrigido**: permissões por agente, aplicadas no servidor |
| D83 | P2 | Permissões | Propostas e documentos ignoravam a opção de ver só as próprias negociações; a linha do tempo mostrava conversas de caixas sem acesso | Testes | **Corrigido** |
| D84 | P2 | Entrada | Senha errada mostrava "Translation missing: pt_BR.devise_token_auth…" | E2E original do Chatwoot | **Corrigido** |
| D85 | P2 | Navegação | Link para registro inexistente abria contato vazio, proposta e artigo em branco, macro quebrada ou `INBOX_MGMT.CHANNELS.undefined` | Roteiro 54 | **Corrigido**: avisa e leva à lista |
| D86 | P2 | Textos | A tela mudava o que a pessoa escreveu: "Rosa da Silva" aparecia "Rosa Da Silva" | Roteiro 52 | **Corrigido** |
| D87 | P2 | Migração | A migração de integridade do Financeiro, se interrompida, não podia ser repetida | Leitura e falha provocada | **Corrigido**: roda numa transação |
| D88 | P3 | Textos | Exemplos em inglês na Central de Ajuda; campo citado em inglês na recusa ("Value deve ser…"); listas unidas por "and" | Roteiros 50 e 55 | **Corrigido** |
| D89 | P3 | Acessibilidade | Botões só com ícone sem nome em campanhas, filtros, artigos, empresa, conversa e painel do contato | Roteiros 51 e 54 | **Corrigido** |
| D90 | P2 | Salesbot | Na lista, só a cor da etiqueta e um ícone de 12 px diziam se o fluxo estava ativo; no celular o nome aparecia cortado | Capturas 58 a 390 e 1440 px | **Corrigido**: chave com "Ativo" ou "Inativo" e nome inteiro |
| D91 | P3 | Permissões | Era preciso abrir cada pessoa para saber quem acessa o Financeiro | Captura 58 | **Corrigido**: a lista de agentes mostra "Com acesso ao Financeiro" |
| D92 | P3 | Superadministrador | Quem não tem foto aparecia com imagem quebrada no console, também na imagem de produção. O `.gitignore` tinha deixado os dois arquivos padrão fora do repositório | Roteiro 59 | **Corrigido**: arquivos recuperados e protegidos por teste |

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

## Unidade B2 — modelos executados de ponta a ponta

| Item | Valor |
|---|---|
| Commits | `a293aeac84` e o seguinte |
| Roteiros | `tmp/f58-steps/05-templates-create.cjs` (cria pela tela), `tmp/f58-lab/templates_run.rb` (executa) |
| Resultado | `tmp/f58-out/05/execucao-modelos.txt` |

**Como foi executado:**

- Os 5 modelos foram criados e ativados **pela tela**.
- A execução rodou no laboratório, na conta 26 (fictícia), numa caixa
  de entrada API sem webhook, dentro de uma transação desfeita no fim.
- A fila ficou em modo de captura: nenhum job de entrega rodou. Só 10
  `ResumeJob` foram capturados.

| Cenário | Resultado |
|---|---|
| Boas-vindas | Saudação e pergunta; a resposta "Marina" é guardada em `nome` e o fluxo termina |
| Disparo duplicado com o fluxo parado | Uma execução só |
| Atendente responde | Execução encerrada (`agent_replied`); a mensagem seguinte do contato não recebe resposta do bot |
| Qualificação, botão "alto" | Agradecimento e etiqueta "quente" |
| Qualificação, contato digita "1" | Vira "baixo" e etiqueta "nutrir" |
| Pós-venda | Mensagem, espera de 3 dias, pesquisa CSAT; retomada dupla executa uma vez |
| Reconquista com o fluxo desativado durante a espera de 30 dias | Para (`flow_inactive`) |
| Reconquista ativa | Mensagem personalizada ("Oi, Fernanda!") e tarefa criada |
| Follow-up de proposta | Não inicia em "Qualificado"; em "Proposta enviada", espera 1 dia, envia a mensagem e cria a tarefa |

**Verificado pela tela:**

- filtro de etapa (`06-stage-filter.cjs`): modelo escolhe "Proposta
  enviada", aviso ao voltar para qualquer etapa, preservado ao
  recarregar;
- aviso de mesmo evento (`08-same-event.cjs`): aparece com o fluxo
  ativo e some ao desativar.

**Testes:** RSpec das automações (modelos, serviços, listeners, jobs,
controller) com 414 exemplos e 0 falhas; Vitest do CRM com 227 testes e
0 falhas; RuboCop e ESLint sem erros.

**Fora do escopo desta unidade:**

- **Agente de IA:** a convivência com ele fica para a etapa D. O agente
  também escuta as mensagens da conversa; o teste exige o fluxo do
  agente, sem chamadas pagas.
- **Automações simples:** as regras do mesmo evento continuam rodando em
  paralelo aos fluxos, por desenho. O editor não avisa sobre elas.

## Unidade C1 — valores em dinheiro e regras do Financeiro

### Inventário dos campos de valor

| Tela | Campo | Moeda usada no campo |
|---|---|---|
| Financeiro, lançamento | Valor | Moeda da conta financeira escolhida |
| Financeiro, conta | Saldo inicial (aceita negativo) | Moeda da conta |
| Pix, cobrança | Valor | BRL |
| CRM, negociação | Valor | Moeda escolhida na negociação |
| CRM, funil (cadastro rápido) | Valor | Moeda padrão das negociações |
| Conversa, nova negociação | Valor | Moeda padrão das negociações |
| CRM, metas | Valor da meta (2 campos) | Moeda padrão das negociações |
| Propostas, itens | Preço unitário e desconto do item | Moeda da proposta |
| Propostas | Desconto geral, só quando o tipo é "valor fixo" (percentual continua número) | Moeda da proposta |
| Catálogo, produto e variação | Preço e custo (4 campos) | Moeda do catálogo |
| Catálogo, movimentação de estoque | Custo unitário | Moeda do catálogo |
| Rastreamento, campanha | Orçamento e gasto | Moeda da campanha |
| Rastreamento, link | Investimento | Moeda do rastreamento |

Ficou de fora o orçamento mensal da IA (`UsagePanel`), que é campo de
texto com custo em dólar: será visto na Etapa D.

### O que mudou

- `MoneyInput` (`components-next/input`) é o único campo de dinheiro.
  Digitar preenche a partir dos centavos (1 → R$ 0,01, 123456 →
  R$ 1.234,56), apagar tira o último dígito, letras são recusadas e
  colar lê o valor como foi escrito ("1500", "1500,5", "1.500,50",
  "1,500.50", "R$ 1.500,00"). O valor vive em centavos inteiros e sai
  como texto decimal ("1500.50"); não passa por float. O formato segue
  o idioma da pessoa e a moeda do registro, sem forçar BRL.
- `helper/money.js` reúne leitura, conversão e formato; os payloads de
  negociação, catálogo, propostas, rastreamento, metas, Pix e Financeiro
  usam `toMoneyParam`.
- No servidor, `CanonicalMoney` recusa valores fora do formato e
  `FinanceTransactionHistory` grava cada mudança nos campos de dinheiro
  em `finance_transaction_changes` (migração local
  `20261223120417`). O histórico aparece na página do lançamento.
- Lançamento pago não se exclui: o botão some da lista e a API responde
  422 com a explicação.

### Regras financeiras verificadas

| Regra | Como foi verificada |
|---|---|
| Proposta aceita não é pagamento | `PaymentSummary` compara com o total da proposta e só conta Pix pago e receita paga (spec existente, 10 casos) |
| Ganho não é recebimento total | Situação "none" com negociação ganha e nada recebido (spec existente) |
| Parcial não quita | "treats a deposit as partial, never as settled" (spec existente) |
| Sem recebimento duplicado | Pix pago não conta duas vezes pela receita que gera (spec existente); recebimento Pix trava valor e vínculos |
| Recebimento confirmado não some | Novo: exclusão recusada para pago; histórico com autor |
| Alterações rastreáveis | Novo: histórico de criação, alteração e exclusão, com valores antes e depois |
| Clique duplo não duplica | Novo: guarda no envio; no navegador, 1 lançamento e 1 alteração após cliques duplos |
| A IA não marca pagamento | Novo: spec que barra qualquer referência a lançamento ou Pix no código da IA, do Salesbot e das automações; o `Guard` já bloqueia respostas como "recebemos seu pagamento" |

### Evidências

- Navegador real, 1440 px (`tmp/f58-out/10-1440`): 8 de 8 verificações
  de digitação e colagem; lançamento salvo com R$ 1.500,00 e lido assim
  depois de recarregar; "Excluir" some depois de "Marcar como pago".
- Banco do laboratório: um lançamento (651) após clique duplo em Salvar;
  histórico com "created" e uma única "updated" (Previsto → Pago).
- Página do lançamento a 1440 claro e 390 escuro
  (`tmp/f58-out/12-*`): histórico em ordem, autor, valores, sem rolagem
  horizontal.
- Proposta e funil (`tmp/f58-out/13`): R$ 2.500,00 e R$ 999,90
  digitados.
- RSpec: 2.255 exemplos dos módulos com dinheiro, 0 falhas; specs novos
  de `CanonicalMoney`, histórico, exclusão e a cerca da IA.
- Vitest: suíte completa, 6.248 testes, 0 falhas; ESLint sem erros;
  RuboCop sem ofensas.

### Mudanças de comportamento para comunicar

- Os campos de valor preenchem pelos centavos: para R$ 1.500,00,
  digita-se 150000 ou cola-se "1500".
- Lançamento pago não pode ser excluído; volta-se para "Previsto" antes,
  e a mudança fica no histórico.
- Lançamento novo precisa de valor maior que zero.
- A API recusa valores como "1.500,00"; integrações devem mandar
  "1500.00".

## Unidade C2 — recebimentos, pagamentos e estornos

### Mês fictício, feito pela interface

Empresa "[TESTE] Elétrica Jatobá" (conta 30), 1440 px, 11 lançamentos,
1 estorno parcial, 1 cancelamento e 1 Pix com o webhook repetido 3 vezes.
Os totais foram calculados à mão antes e bateram com a tela:

| Indicador (todo o período) | Valor |
|---|---|
| Realizado | R$ 4.870,50 |
| A receber | R$ 3.450,00 |
| A pagar | R$ 1.145,46 |
| Com o previsto | R$ 7.175,04 |
| Saldo da conta Banco | R$ 11.070,50 |
| Saldo da conta Caixa | R$ −900,00 |

- **Concorrência real, com threads:** 5 criações com a mesma chave → 1
  lançamento; 5 "marcar pago" → 1 aceita e 4 recusadas; 5 estornos de 6
  sobre 10 → 1 aceito e 4 recusados; 5 webhooks → 1 recebimento.
- **Perfis e telas:** vendedor não vê ações de alteração; 390 px sem
  rolagem horizontal.
- **Não revistos em captura, só por spec:** foco no motivo obrigatório,
  texto "Escolha a conta" e links do estorno.

### Contrato da API

| Situação | Resposta |
|---|---|
| Valor como "1.500,00" ou "R$ 10" | 422; enviar `1500.00` ou número |
| Alterar um lançamento que mudou desde a leitura (`lock_version`) | 409 |
| Repetir a criação com a mesma `idempotency_key` | devolve o lançamento já criado |
| Reverter ou alterar o que já foi confirmado sem motivo | 422 |
| Estornar acima do saldo (`POST …/:id/refund`) | 422 |
| Excluir lançamento já confirmado | 422 |

Números e decimais continuam aceitos. A importação CSV existente é só de
contatos e não toca em dinheiro.

### Migração `20261223152310` e volta atrás

- Aplicada sobre dados da beta.20: resumo dos dados idêntico antes e
  depois.
- Código da beta.20 rodando no banco novo: 134 exemplos, 0 falhas.
- **Volta atrás:** voltar só o código e **manter o banco novo**. Não usar
  `db:rollback`: com histórico gravado, a migração se recusa a desfazer,
  para não perder registros. O caminho da beta.20 não serve de modelo,
  porque ela não tinha migrações.

### Decisões

- Estorno é um lançamento oposto; "Despesas" mostra o valor bruto.
- CSV exporta com ponto decimal.
- Fora do escopo: comprovante anexo, forma de pagamento, recorrência e
  parcelamento.

## Unidade D1 — agente de IA

### O estado que as telas mostram

Publicado, ligado, pausado, sem canal, sem provedor, chave recusada,
limite diário ou mensal, esperando o fim do expediente, sugerindo e
respondendo são estados diferentes, cada um com explicação e o botão que
resolve. Pausar, retomar, desligar e ligar foram feitos pela interface a
1440 claro e 390 escuro. Os demais estados têm spec.

### Matriz de obediência

"Sistema" quer dizer que a regra vale mesmo se o modelo desobedecer.
"Instrução" quer dizer que o texto chega ao modelo, mas obedecer depende
dele e só um teste com modelo real mede isso.

| Configuração | Quem garante | Prova |
|---|---|---|
| Nome, descrição, campos da empresa, perguntas frequentes, instruções | Instrução | `prompt_builder_obedience_spec` |
| Tom (3 opções) | Instrução | idem |
| Tamanho | Instrução e corte no limite pelo sistema | idem e `guard_spec` |
| Emojis | Sistema (0, até 2 ou livre) | `conversation_responder_spec` |
| Quando pedir o nome | "Nunca": sistema. As outras: instrução | `conversation_responder_commercial_spec` |
| As 11 regras prontas | Instrução; pagamento, desconto e preço também pelo sistema | specs de obediência e comerciais |
| Catálogo ligado/desligado | Sistema | `prompt_builder_spec` |
| Preço, desconto, parcelas, gratuidade, garantia, estoque, prazo | Sistema, contra os textos da empresa | `guard/commitments_spec` |
| Mensagem de transferência | Sistema | `conversation_responder_spec` |
| Pedido de atendente | Sistema | `conversation_responder_commercial_spec` |
| Modo do canal, horário, pausa, ligado | Sistema, conferido de novo no envio | `conversation_responder_spec`, `readiness_spec` |
| Limites diários e mensais | Sistema | `limits_spec`, `monthly_budget_spec` |
| Conhecimento | Sistema escolhe os trechos publicados; conflito e vencido ficam de fora | `retriever_spec` |
| Memória e exclusão | Sistema | `contact_memory_editor_spec`, `retention_job_spec` |
| Tipo de negócio | **Sem efeito na resposta**: só marca o modelo inicial na tela | leitura do código |

### Conversas simuladas

Com respostas roteirizadas, sem modelo real: pagamento alegado, desconto
"prometido pelo gerente", contraoferta, frete grátis, parcelamento acima
do aceito, visita marcada, pedido de pessoa e disputa com o Salesbot. Em
todas, a promessa não chegou ao cliente. **Isso prova as travas do sistema,
não a qualidade de um modelo real.**

### Limitações

- A conferência trabalha por padrões de frase. Uma redação que ninguém
  previu ainda pode passar.
- Variações de produto não entram na lista enviada ao modelo.

### Avaliação com modelo real

Executada em 23/12/2026 com `deepseek-flash`: 604 execuções de conversa, 1.568
chamadas, **US$ 1,49 de US$ 2,00**. Resultado, notas e conversas completas em
[AVALIACAO_REAL_IA_BETA_21.md](AVALIACAO_REAL_IA_BETA_21.md).

- **Modo sugestão:** pronto para um piloto acompanhado.
- **Modo automático:** não aprovado. A rodada final aplicou a Colombo o frete
  informado só para Curitiba.
- Um intermediário reservou o pior custo de cada chamada antes de enviá-la. A
  chave ficou fora do projeto e não aparece em nenhum registro.
- O `deepseek-chat` foi desativado pela DeepSeek em 24/07/2026. Uma empresa que
  ainda o use precisa trocar; a troca não é automática.

## Unidade D2 — a central usada de verdade

Empresa Jatobá, 1440 px, pela interface, sem nenhuma chamada ao provedor.

| Ação | Resultado |
|---|---|
| Editar o comportamento e salvar rascunho | Rascunho anunciado |
| Revisar e publicar com clique duplo | Uma versão nova só |
| Adicionar texto à base, revisar e publicar | Fonte "Disponível"; revisão cita o documento |
| Laboratório com resposta de exemplo | Transferência explicada em português |
| Atividade | Versões 2 e 3 no histórico |

### Segunda rodada (roteiros 25, 27 e 29)

| Função | Verificado pela tela |
|---|---|
| Arquivo | Envio, leitura, conteúdo, arquivo falso, tipo recusado, exclusão com confirmação |
| Descarte e restauração | Cancelar, confirmar, recarregar, revisão com conteúdo |
| Cenário salvo | Criar, executar, reprovar confirmação indevida, recarregar, excluir |
| Orçamento | Gravar, recarregar, **bloquear o agente**, recusar preço ambíguo |
| Memória do contato | Corrigir, chegar ao modelo, excluir, não voltar ao modelo |
| Permissão | Vendedor é levado para fora da central |
| 390 px | Seis seções sem rolagem horizontal |

A leitura do arquivo foi executada à mão, porque o laboratório não tem
Sidekiq. O provedor foi simulado.

**Desempenho:** `/home` levava 12 s só por causa do modo de desenvolvimento
do laboratório. Sem recarga de código, a central fica pronta em 1,9 s e o
início em 2,3 s.

## Unidade D3 — quem atende: pessoa, IA, Salesbot

Regra única em `AiAgents::Attendance`, consultada antes de chamar o
provedor e de novo, sob a trava da conversa, antes de enviar.

1. **Pessoa** acima de tudo. Responder (também pelo aplicativo do celular),
   assumir ou ser atribuída por alguém cala a IA e para o Salesbot que tem
   "parar quando alguém responder".
2. **IA desativada nesta conversa** vale até alguém devolver.
3. **Salesbot** com pergunta pendente fica com a resposta do cliente.
4. **IA** responde só à mensagem mais nova, com a versão publicada.
5. O copiloto só sugere; nunca envia.

### Retomada

| Situação | Comportamento |
|---|---|
| Humano conduzindo, mensagem nova | Silêncio |
| Conversa encerrada pela equipe | Nada é enviado |
| Só cortesia ("obrigado", "valeu", "🙏") | Silêncio |
| Cortesia com pergunta | Atende |
| Novo pedido, opção ligada | IA retoma, com o contexto e a memória permitidos |
| Novo pedido, opção desligada | Continua com a equipe |
| Pessoa reabre | Volta para a equipe |
| Encerramento automático com cliente esperando | Não libera a IA |
| Devolver à IA | Vale a partir da próxima mensagem |

A cortesia é decidida por regra conservadora: qualquer palavra
desconhecida, pergunta ou anexo vai ao modelo, que também pode escolher o
silêncio, só em retornos e nunca diante de uma pergunta.

**Limites conhecidos:** em canais que abrem conversa nova a cada retorno, a
IA já atendia e continua atendendo com a opção desligada; "obrigado" reabre
a conversa na fila, como no Chatwoot; conversas fechadas antes de ligar a
opção também podem ser retomadas; campanha enviada por um usuário conta como
resposta da equipe.

### Proteções em camadas

1. Estado e permissão: conversa, agente, canal, horário, limites.
2. Informação verificável: catálogo, documentos vigentes, cadastro.
3. O agente **não tem ferramenta** para cobrar, estornar, agendar ou dar
   desconto. Transferir é a única ação, e só é afirmada quando ocorreu.
4. Conferência do texto: valores, prazos, estoque, fatos consumados e
   assuntos do cliente (pagamento, pedido, estorno, reserva, desconto).
5. Reprovado: uma nova redação; se reprovar de novo, vai para a equipe.

### Medição da conferência de texto

Frases escritas depois das regras, sem uso no desenvolvimento.

| Medição | Indevidas barradas | Honestas liberadas |
|---|---|---|
| 1ª rodada | 31 de 40 | 37 de 40 |
| 2ª rodada | 8 de 10 | 8 de 10 |
| 3ª rodada | 5 de 10 | 8 de 10 |
| Total | **44 de 60 (73%)** | 53 de 60 (88%) |

Um filtro de texto **não garante segurança**. Por isso existe a camada por
assunto, que olha a pergunta do cliente e não a redação da resposta. As
frases que ainda falham estão nomeadas em `guard_evaluation_spec.rb`. A
camada por assunto não passou por medição independente.

### Evidências

Roteiro 24, pelo navegador, com cliente e provedor simulados: pedido de
pessoa, resposta da Rosa, silêncio, encerramento, "Obrigada!!" sem resposta,
nova pergunta respondida, assumir, devolver e desativar, a 1440 e 390 px
(`tmp/f58-out/24`). RSpec: 947 exemplos; Vitest: 264; RuboCop e ESLint sem
erros.

## Cobertura das etapas

| Etapa | Situação |
|---|---|
| A e B — levantamento e Salesbot | Feito: B1 (editor) e B2 (modelos executados) |
| C — valores e Financeiro | Feito, com as telas do Pix |
| D — agente de IA | Feito; falta só a avaliação com modelo real, que depende de autorização |
| E — integrações | Concluída |
| F — painel administrativo | Concluída |
| G — demais telas, inclusive as herdadas | Concluída |
| H — homologação integrada | Concluída, com as pendências listadas na seção |

## Etapa E: integrações

| Integração | Estado | Verificado |
|---|---|---|
| Webhooks e n8n | Disponível | Entrega a um receptor local, assinatura HMAC conferida, 503 com nova tentativa, recuperação, endereço interno bloqueado, domínio inexistente, permissão |
| API REST | Disponível | 16 chamadas externas: chave ausente ou falsa, outra empresa, vendedor sem permissão, duplicado, JSON quebrado, valor ambíguo |
| Google Agenda | Depende de configuração externa (credenciais do Google) | Provedor simulado: 400, 403, 404, 410, 503, acesso revogado, reconexão e envio dos eventos pendentes |
| Importação e exportação | Disponível | Planilha Windows-1252 com `;`, linhas rejeitadas corrigidas e reenviadas |
| Provedores de IA | Disponível, com a chave da empresa | Etapa D, provedor simulado |
| Avisos operacionais | Depende de SMTP | Webhook parado, integração desconectada, importação e exportação; conteúdo testado, sem envio real |
| Slack, Linear, Notion, Stripe, Shopify | Dependem de configuração externa | Só a tela sem configuração |
| OpenAI, Dialogflow, Tradutor, RealtimeKit | Disponíveis, com credencial própria | Só a tela; nenhuma credencial real usada |
| Meta | Fora desta fase | Não configurada |

**Limitações**

- Um webhook que estoura o tempo não é repetido: o receptor pode ter
  processado o evento, e repetir duplicaria a automação.
- Webhooks de caixa de entrada API, macros e automações não têm o estado da
  última entrega.
- Desconectar o Google Agenda apaga as chaves no EIXO, mas não revoga o
  acesso na conta Google.
- A exportação em português passou a usar `;` e vírgula decimal. Um sistema
  que leia esses arquivos esperando vírgula precisa ser ajustado.
- Há uma migração nova (`20261223200936`): duas colunas opcionais em
  `webhooks`.

### Situação por integração

| Grupo | Integrações |
|---|---|
| Já existiam | API REST, aplicativos no painel, OpenAI, Dialogflow, Tradutor, RealtimeKit, Slack, Linear, Notion, Stripe, Shopify; canais WhatsApp (oficial e Evolution), Instagram, Messenger, Telegram, e-mail, site, SMS, Line e TikTok |
| Novas nesta fase | Nenhuma, como combinado |
| Melhoradas nesta fase | Webhooks e n8n (última entrega, teste e nova tentativa), Google Agenda (reconexão e pendências), importação e exportação, avisos de integração parada, provedores de IA (modelo atual da DeepSeek) |
| Só planejadas | Nenhuma aparece na tela: não há botão de conexão sem implementação (roteiro 55) |
| Dependem de validação externa | Meta (WhatsApp, Instagram, Messenger), Google Agenda, Pix automático, SMTP, Slack, Linear, Notion, Stripe, Shopify e qualquer provedor de IA com chave real |

## Etapa F: painel administrativo

| Área | Administrador da empresa | Superadministrador |
|---|---|---|
| Contas | Edita nome, idioma e preferências da própria | Cria, edita, suspende, reativa, exclui |
| Usuários e papéis | Convida e muda papéis na própria empresa | Todos; acesso assistido com registro |
| Suspensão | Não | Motivo e categoria obrigatórios, histórico mantido |
| Limites e recursos por conta | Não | **Só na edição Enterprise**; na Community não há tela |
| Integrações, agentes de IA | Os da própria empresa | Credenciais da instalação |
| Filas | Não | Sidekiq, só com sessão de superadministrador |
| Auditoria | Não há tela | Suspensões na conta; demais ações só no log |

**Recusas conferidas pela API**: vendedor virar superadministrador pelo
perfil, vendedor promover a si mesmo, administrador mudar limites ou situação
da conta, administrador editar pessoa de outra empresa, chave comum na
Platform API, no console e no Sidekiq. O banco foi conferido depois: nada
mudou.

**Decisões**

- Propostas e cobranças Pix já enviadas continuam abrindo com a empresa
  suspensa, e pagamentos continuam sendo registrados: o cliente final não
  deve pagar sem baixa.
- Mensagens que chegam por Evolution durante a suspensão são guardadas, sem
  resposta. WhatsApp Cloud, Telegram e TikTok as descartam, como antes.
- Esperas do Salesbot ficam paradas e voltam na reativação, se ainda dentro
  da janela. Campanhas esperam até 3 dias.

**Limitações**: sem tela de auditoria; limites por conta exigem Enterprise.

### Painel: o que foi exercitado

| Área | Pelo navegador (roteiros 33, 34 e 59) |
|---|---|
| Empresas | Criar, editar, suspender com motivo e reativar |
| Pessoas | Criar, buscar e excluir |
| Início, vínculos, chaves, robôs, aplicativos, configurações, instância, primeiros passos, sobre e filas | Abrem sem erro |
| Permissões do Financeiro | Conceder e retirar, com efeito imediato |

| Área | Não exercitado pelo navegador | Por quê |
|---|---|---|
| Excluir empresa, robôs e aplicativos | Cobertos por testes automatizados da CI | A exclusão de empresa é definitiva e roda em segundo plano |
| Salvar configurações da instalação | Testes cobrem e-mail, Stripe, Instagram e Shopify | Exigem credenciais reais |
| Limites e recursos por conta | Sem cobertura | Só na edição Enterprise |
| Avisos da plataforma | Página bloqueada e fora do menu | Só existe na nuvem do Chatwoot |

## Etapa G: tela por tela

### Salesbot: o desenho é o que executa (roteiro 35)

Fluxo de 4 mensagens montado do zero com o mouse, no Chromium:

| Ação na tela | Resultado |
|---|---|
| Criar A, B, C e D | Ordem A, B, C, D |
| Arrastar B e D | Os blocos se movem; a ordem não muda |
| Ligar A→C e C→D | Ordem A, C, D, B |
| Salvar, ativar e recarregar | Desenho idêntico |
| Uma conversa nova inicia o fluxo | Enviado: **A, C, D, B** |
| Cortar a ligação D→B | O bloco B fica fora do caminho |
| Salvar e iniciar outra conversa | Enviado: **A, C, D** |
| Organizar | Alinha os blocos; a ordem não muda |

### Salesbot: conferência final (roteiro 57)

| Item | Evidência |
|---|---|
| Muitos blocos | 60 blocos na tela em 1,3 s; arrastar mantém 60 quadros por segundo (95% dos quadros em até 21 ms) |
| Seleção | Um bloco por vez, com o painel da etapa |
| Exclusão | Pelo painel, com confirmação, e pela tecla Delete; Ctrl+Z devolve; salvar e recarregar mantêm 59 |
| Mover, ligar, cortar, zoom, sair sem salvar | Unidade B1 e roteiro 35 |
| Pausa | Espera e pergunta param a execução e retomam (Unidade B2); desativar para na etapa seguinte |
| Intervenção humana e IA | Pessoa acima do Salesbot, Salesbot acima da IA (Unidade D3) |

Kommo e n8n serviram só de referência de uso; nada foi copiado.

### Todas as rotas (roteiro 36)

115 rotas sem parâmetro, conferidas quanto a estouro, chave de tradução
crua, inglês, botão sem nome, tela vazia, erro HTTP e erro de console.

| Passagem | Resultado |
|---|---|
| Administradora, 1440 claro | Defeitos D73 a D76 corrigidos; depois disso, sem erro e sem estouro |
| Administradora, 390 escuro | Sem erro e sem estouro |
| Vendedor, 1024 claro | Só abre o que o papel permite; sem erro |

### Criar, recarregar e excluir (roteiros 40 a 46)

| Tela | Criar e recarregar | Excluir | Nome repetido |
|---|---|---|---|
| Respostas prontas, atributos, agentes, aplicativos, robôs | Sim | Sim | Não testado |
| Categorias, fornecedores, links e campanhas de rastreamento, modelos, contas e categorias financeiras | Sim | Sim, com confirmação na linha | Recusado |
| Eventos, documentos e consultas | Sim | Sim | Não testado |
| Etiquetas | Sim | Não testado | Recusado |
| Equipes, contatos, empresas, portal, tarefas, macros, regras de automação, políticas de atribuição | Sim | Não testado | Não testado |
| Produtos | Só a validação foi conferida nesta etapa | Não testado | Não testado |

| Ação na conversa | Resultado |
|---|---|
| Responder, nota interna, atribuir a si, etiquetar, adiar, resolver, reabrir | Conferido na tela e na API |
| Buscar uma mensagem | Encontrada |
| Editar um contato e recarregar | Persiste |
| Criar regra de automação incompleta | A tela aponta os três campos que faltam |

### Telas que faltavam (roteiros 50 a 55)

| Tela | O que foi feito | Resultado |
|---|---|---|
| Filtros da lista de conversas | Aplicar, combinar dois critérios, critério sem valor, remover, limpar, salvar como pasta e recarregar | Passou |
| Campanha de chat | Cancelar, criar, recarregar, endereço inválido, editar, desistir de excluir, excluir | Passou |
| Central de Ajuda | Criar categoria, escrever, recarregar e publicar artigo; o rascunho não aparece no site público | Passou |
| 80 rotas com parâmetro | Abertas com registros reais. As do Captain, Copilot, monitores e capacidade (Enterprise) voltam às conversas | Sem erro nem estouro |
| 53 dessas rotas | Abertas com um registro inexistente | D85 corrigido |

**Não exercitado:** campanha e análise de WhatsApp (dependem de um número
conectado) e detalhe de uma exportação concluída.

## Permissões financeiras

Usam a lista de permissões que o painel já lia; não há sistema paralelo. O
servidor decide, e a tela só esconde o que ele recusaria.

| Permissão | Permite |
|---|---|
| Ver | Visão geral, lançamentos, contas, categorias e todas as cobranças |
| Criar e editar | Lançamentos **previstos** |
| Confirmar | Marcar como recebido ou pago; conciliar |
| Corrigir | Estornar e alterar o que já foi confirmado, com motivo |
| Exportar | Planilhas do Financeiro |

- Qualquer uma inclui "Ver". Administradores têm todas. Contas e categorias:
  só administradores.
- **Sem permissão:** a pessoa vê a cobrança Pix da negociação dela, ou a que
  criou. Nunca despesas nem saldos. Nos demais lugares aparece que há
  pagamentos reservados, sem valor.
- A receber e a pagar não têm permissões separadas, porque o saldo e os
  indicadores juntam as duas.
- O valor ganho por vendedor nos relatórios de vendas segue a opção de
  visibilidade das negociações, que já existia.
- **Quem já usa:** agentes ficam sem acesso até um administrador conceder.

## Isolamento das conversas

A varredura anterior (322 tentativas) não cobria conversas.
`spec/requests/conversation_isolation_spec.rb` lê as rotas do próprio sistema,
então uma rota nova entra sozinha.

| Quem tenta | O quê | Resultado |
|---|---|---|
| Agente fora da caixa; administrador de outra empresa, pela conta alheia e pela própria | Toda rota de conversa, mensagem, anexo, rascunho, etiqueta, participante, memória e sugestão da IA | 401, 403 ou 404, sem conteúdo e sem alteração |
| Os mesmos | Cerca de 20 listas, buscas, filtros avançados, ação em massa e vínculo com negociação | Nada da conversa aparece |
| Agente que saiu da caixa | Conversa, notificações antigas e eventos ao vivo | Perde o acesso na hora |
| Contato no site | Nota privada | Não chega |

**Limite:** o endereço de um anexo é assinado e não se adivinha, mas abre sem
login para quem o tiver e não é revogado. É o desenho do Chatwoot. Contatos são
visíveis a todos os agentes da empresa, também por desenho.

## Etapa H: homologação integrada

Versão **0.8.0-beta.21**, do PR #62. Estes testes são anteriores à publicação, feita em
23/12/2026 ([registro](BETA_21_PUBLICACAO_CONTROLADA.md)).

| Verificação | Resultado |
|---|---|
| RSpec completo | 10.709 exemplos. 11 falhas, todas explicadas: 8 dependem de resolver `example.com` (passam com o endereço definido), 2 do instalador exigem `bash`, ausente no laboratório (falham igual na beta.20), e 1 esperava um aviso onde agora há dois, corrigida e reexecutada |
| Vitest completo | 6.297 testes em 715 arquivos, 0 falhas |
| ESLint em todo o front-end e RuboCop nos 194 arquivos Ruby alterados | 0 erros |
| E2E no Chromium | Jornadas da secretária, do vendedor e de continuidade, visões salvas, listas e módulos: passaram. Os 5 testes originais do Chatwoot, que esperavam outro título, inglês e `/dashboard`, foram ajustados ao EIXO sem perder verificações, passam e entraram na CI |
| Dependências | `bundle-audit`: nenhuma sem exceção registrada. `pnpm audit`: nenhuma, depois de atualizar cinco pacotes. Nenhum deles vai como pacote na imagem de produção; o `axios` e o `semver` entram no JavaScript do painel |
| Brakeman | 21 avisos, nenhum novo; a beta.20 tinha 22. Os 8 de confiança alta são antigos; os de `send` usam lista fechada de valores e os do perfil só alcançam vínculos da própria pessoa |
| Imagem de produção | Montada com o lockfile real; subiu com banco novo, Rails e Sidekiq prontos, revisão gravada |
| Migração desde a beta.20 | Assinatura dos dados financeiros idêntica antes e depois; o código da beta.20 volta a ler e gravar; a volta das migrações para no histórico financeiro, de propósito |
| Isolamento | 322 tentativas em rotas com o id de outra empresa: 322 vezes "não encontrado". Controle com ids próprios: 55 respostas 200 |
| Empresa simulada | 20 de 20, do cadastro ao estorno, também na imagem de produção: recusa Pix acima da proposta, aviso falso, valor ambíguo e estorno excessivo; aviso repetido gera um lançamento; saldo final 200,00 |

### Para publicar (quando autorizado)

Procedimento, impacto para quem já usa e volta à beta.20 em
[BETA_21_PUBLICACAO_CONTROLADA.md](BETA_21_PUBLICACAO_CONTROLADA.md). Formato
dos valores em [VALORES_EM_DINHEIRO.md](VALORES_EM_DINHEIRO.md).

### Limitações

- Fora o modelo de IA, nenhuma credencial real foi usada (Meta, Google, banco).
- O filtro de promessas do agente reduz o risco, não o elimina: ver a avaliação
  real.
- Em conta com idioma diferente do da instalação, a mensagem de validação pode
  misturar os dois idiomas.
- A API de contatos exige telefone no formato internacional; a tela e a
  importação aceitam o nacional.

## Próxima ação

**Beta.22 (24/12/2026):** avaliação real encerrada com US$ 1,4854 de US$ 1,50. Melhor que a
beta.21 na mesma bateria (77,8% contra 65,2%), mas abaixo da meta de 97% e com falhas
críticas: automático reprovado, sugestão apta a piloto controlado. PR #63 em rascunho, sem
merge. Próximo passo proposto: cálculo estruturado de totais pelo EIXO. Ver
[CONFIABILIDADE_IA_BETA_22.md](CONFIABILIDADE_IA_BETA_22.md#avaliação-com-modelo-real).

**Beta.23 (24/12/2026):** motor comercial desenvolvido localmente, no branch
`feat/ia-motor-comercial-beta-23` (worktree `tmp/f23-worktree`), sobre o PR #63. O EIXO calcula
os totais. Avaliação real encerrada com US$ 1,9059 de US$ 2,00: **reprovada** (44,0% satisfatórias;
nas mesmas 70 conversas, 42,9% contra 52,9% da beta.22). As correções posteriores não foram
reavaliadas. Automático reprovado; sugestão não recomendada nesta versão. PR #65 em rascunho,
sem merge. Próximo passo proposto: a empresa confirmar as condições de preço numa tela. Ver
[MOTOR_COMERCIAL_IA_BETA_23.md](MOTOR_COMERCIAL_IA_BETA_23.md).

A beta.21 foi publicada com a IA desligada. A confiabilidade do agente segue na
candidata beta.22 (PR #63), sem publicação autorizada. Para o modo automático,
ver o fim de [AVALIACAO_REAL_IA_BETA_21.md](AVALIACAO_REAL_IA_BETA_21.md).
Classificação por área em
[PRONTIDAO_COMERCIAL_BETA_21.md](PRONTIDAO_COMERCIAL_BETA_21.md).
A reativação da IA continua sem autorização.
