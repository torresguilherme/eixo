# P1.4 — validação e continuidade

## Estado recuperado

A retomada começou em `feat/agente-ia-p1`, no commit `d1eb2d9c8d`, 17 commits
à frente da referência remota local. A árvore já tinha alterações. O diff de
conteúdo apresentava alterações em `AGENTS.md` e no roteiro da P1, além de avisos
de normalização de finais de linha em outros arquivos. A sessão reutilizou o
worktree da tarefa.

| Commit | Escopo recuperado |
| --- | --- |
| `c068cd3c10` | Publicação explícita, revisão do rascunho e pins de conhecimento da P1.3. |
| `732adf5422` | Replay versionado, cenários e APIs de diagnóstico. |
| `0c46d0adb2` | Laboratório, cenários, atividade, memória e lacunas integrados ao painel. |
| `d1eb2d9c8d` | Regressões de retenção e supressão após mesclagem. |
| `72748c3dbe` | Revisão legível de FAQ, atualização das versões e do histórico, privacidade dos exemplos e identificação acessível da gaveta. |
| `2ade307dc8` | Contraste do Laboratório, campos de texto com tokens do tema e revisão da FAQ adaptada ao mobile. |
| `f6eb14d94a` | Regressão de validação de retenção na API da conta. |

## Comportamentos verificados

| Fluxo | Evidência desta sessão |
| --- | --- |
| Laboratório | A central envia o replay pela API da conta. O navegador recebeu diagnóstico, descartou a resposta atrasada após trocar de agente e recuperou o formulário após um 503 controlado. Os testes exercitam replay sem provedor, contexto versionado e memória fictícia. |
| Cenários e comparação | O navegador salvou um roteiro e executou o mesmo cenário contra rascunho e publicação. O RSpec verificou resultados diferentes para duas políticas de emoji e ausência de chamada ao provedor. |
| Atividade e avaliação | O navegador mostrou execução, diagnóstico e histórico, e salvou uma avaliação. O RSpec cobriu paginação, escopo da conta e avaliação sem alterar agente ou execução. |
| Lacunas | O navegador transformou uma lacuna em FAQ do rascunho e confirmou que o estado de publicação só apareceu após revisão e confirmação. Os exemplos agora retornam referências de conversas. A regressão verifica a ausência de conteúdo original na resposta da API. |
| Memória | O navegador abriu a memória no contato, corrigiu e excluiu a cidade fictícia. A regressão do responder simulou a exclusão durante a geração, verificou que a resposta foi descartada e que a geração seguinte não leu as mensagens anteriores ao corte. Os testes exercitaram identificação, mesclagem, retenção e invalidação do estado derivado. |
| Publicação e agentes | A troca Lia/Rui manteve dados isolados. Dois pedidos simultâneos sobre a primeira revisão do Rui retornaram 200 e 422. A central atualiza o seletor do Laboratório e o histórico de publicação após alterações locais. Uma revisão da FAQ apresenta a pergunta e a resposta. |

### Segurança e limites

- Atendimento lê a configuração publicada. O PATCH legado rejeita campos de
  rascunho e ativação/desativação altera estado operacional. A publicação
  verifica a revisão sob trava do agente.
- A busca usa as revisões da versão e a elegibilidade da fonte. Fonte inativa,
  descartada ou expirada fica de fora. Antes do envio, o responder revalida a
  vigência das fontes consultadas e conflitos.
- Replay injeta respostas locais no pipeline, sem usar o responder real. Memória
  fictícia vai e volta no payload e cenários persistem só dados de teste.
  O preview legado com provedor continua protegido por consentimento explícito;
  a central oferece o fluxo gratuito. O caminho pago ficou fora da execução.
- APIs da central trabalham no escopo da conta e exigem administração. A
  leitura de memória pela conversa usa a política da conversa. A regressão de
  exclusão exercita as marcas de supressão, o corte de contexto e o descarte da
  resposta em andamento.
- A atividade expõe códigos, metadados e referências. A pergunta do cliente é
  acessada na conversa protegida pelo CRM. Textos que um operador escreve em
  notas e FAQs continuam sendo conteúdo da conta. A redação de padrões comuns
  não comprova anonimização de texto livre.
- Nenhum ponto de configuração da P1.4 requer mudança de Super Admin. A edição
  de retenção é por conta. A suíte atual executou a Community Edition. A busca
  local pelo agente próprio da conta não encontrou um overlay Enterprise
  correspondente. Uma execução Enterprise permanece sem evidência.

## Ambiente e evidência visual

`p13-rails` tem o banco da P1.3 com migrações pendentes para a árvore atual.
`p14-visual-rails` falhou ao reutilizar o arquivo de PID em `/app/tmp/pids`.
`p14-visual-app` estava ligado ao servidor Vite da P1.3. `p14-capture-app`
entregava o manifesto da P1.4, mas o `/health` levou 15,16 s dentro do
contêiner, o HTML levou 14,21 s dentro do contêiner e 20,03 s no host, e o
JavaScript estático respondeu em 61 ms. O Rails registrava 222–285 ms no controller
do HTML. PostgreSQL confirmou os schemas, Redis respondeu a PING e o manifesto
referenciava `dashboard-BNMlxQso.js`. A demora já aparecia antes do controller
mesmo sem navegador e sem depender do Vite.

A cópia da mesma árvore no sistema de arquivos Linux do Docker, em
`p14-resume-capture`, reduziu a medição quente de `/health` a 55 ms. Ela reutiliza
`eixo_p14_visual` e o Redis de validação. Essa comparação localiza o problema no
caminho de desenvolvimento com bind mount do Windows, sem atribuir o tempo a um
método específico do middleware. Os contêineres e bancos anteriores foram
preservados. Um novo build sobre a árvore corrigida só entrou em uso após a
validação do manifesto e do caminho do dashboard no HTML. A matriz final e a
revalidação da FAQ usaram `/vite-p14-verified/assets/dashboard-Czv_XTEb.js`.

As 84 capturas originais da matriz ficam em
[`tmp/p14-evidence/final`](../tmp/p14-evidence/final/visual-matrix.json), com 12
por fluxo. As larguras foram 320, 390, 768, 1024, 1440 e 1920 px, em claro e
escuro. A medição encontrou zero overflow horizontal do documento na matriz.
Os controles-chave e a hierarquia foram conferidos nas capturas reais. O
Laboratório permanece no layout da central e reutiliza as superfícies, controles
e tokens do EIXO. O formulário e a comparação empilham no mobile, e a memória
fica na gaveta de detalhes do contato abaixo de 1024 px.
As 84 amostras de contraste do Laboratório atingiram pelo menos 4,5:1 após a
correção do texto de apoio, com mínimo de 5,89:1. Foram verificados o foco
visível por Tab e a abertura da gaveta por Enter com nome acessível e estado
expandido. A [medição](../tmp/p14-evidence/final/accessibility.json) é amostral.
Uma auditoria completa de WCAG com leitor de tela permanece em aberto.

- [P1.3 antes](../tmp/p14-evidence/p13-before-lab-light-1440.png) e
  [P1.4 depois](../tmp/p14-evidence/final/lab-diagnostics-light-1440.png).
  O painel antigo exigia provedor e canal. O atual mostra replay, versão,
  memória de teste, diagnóstico e cenários no mesmo fluxo.
- [Cenários](../tmp/p14-evidence/final/sheet-scenarios-comparison.png),
  [atividade e avaliação](../tmp/p14-evidence/final/sheet-activity-review.png)
  e [lacuna em rascunho](../tmp/p14-evidence/final/sheet-knowledge-gap-draft.png).
- [Memória](../tmp/p14-evidence/final/sheet-contact-memory.png),
  [troca de agente e estado vazio](../tmp/p14-evidence/final/sheet-agent-switch-empty.png)
  e [cenários temporais no navegador](../tmp/p14-evidence/final/states.json).
- [FAQ no diálogo de publicação](../tmp/p14-evidence/final/publish-faq-reviewed-dark-320.png)
  e [gaveta de memória operada pelo teclado](../tmp/p14-evidence/final/contact-memory-keyboard-320.png).
- [Documento recuperado e citado no rascunho](../tmp/p14-evidence/final/lab-diagnostic-fictitious-document.png)
  e [checagem da revisão publicada](../tmp/p14-evidence/final/reviewed-bundle.json).

Os links de evidência apontam para arquivos locais de validação mantidos em
`tmp/`, fora do Git. As folhas agrupam screenshots do navegador. Os tempos
medidos nessa matriz foram 590 ms para o replay, 389 ms para a comparação e
523 ms para a primeira página de atividade. A primeira leitura de memória na
carga da ficha levou 6,15 s e a leitura posterior 108 ms. São medições únicas do
ambiente local. O [plano reexecutado](../tmp/p14-evidence/final/query-plan.log)
com 24 mil execuções sintéticas, 4.800 do agente consultado, percorreu 78
entradas pelo índice de conta, agente e ID, retornou 26 em 0,185 ms e usou 13
buffers em cache. A consulta cobriu a primeira página com provedor e resultado
selecionados. O plano local não mede capacidade nem latência de produção.

## Testes e rollback

- A suíte atual de agente, APIs e jobs passou com 243 exemplos em
  `eixo_p14_recheck`, cópia do banco de teste isolado. Outros 18 exemplos de
  modelos e listener e 39 de contato, mesclagem, agendamento e retenção passaram.
  Uma primeira rodada no bind mount executou 241 exemplos e registrou um HTTP
  500 na publicação com nota. O caso passou ao ser executado separadamente na
  cópia Linux, com o mesmo `eixo_p14_spec`, e na suíte completa da cópia. A causa
  exata desse 500 isolado ficou sem reprodução.
- O Vitest passou com 56 testes. O RuboCop passou em 53 arquivos Ruby aplicáveis,
  excluindo o `schema.rb` gerado. O ESLint passou sem erros nos componentes
  modificados, com avisos preexistentes em traduções dinâmicas e formatação de
  templates. O hook local de commit executou ESLint e não encontrou o Bundler
  no Windows. As verificações Ruby foram executadas no Docker com Ruby 3.4.13.
- Após adicionar a regressão de configuração de retenção, a suíte de canais,
  versões e configuração passou com 13 exemplos, incluindo o novo teste.
- As três migrações da P1.4 estavam aplicadas em `eixo_p14_spec` e
  `eixo_p14_visual`. Foram revertidas em ordem inversa e reaplicadas em
  `eixo_p14_rollback`, cópia do banco visual fictício. Após a reversão, o schema
  marcou `20261218162628` e preservou os dois agentes. A reaplicação recriou
  as três migrações e o histórico de cenários ficou vazio.
- Reverter o schema apaga cenários, execuções de teste, avaliações, lacunas e
  campos de evidência, vínculos e controles de retenção/supressão da P1.4. A
  reversão tampouco recupera fatos que a retenção já apagou. Um rollback de
  código deve considerar os jobs e as garantias de privacidade, pois o runtime
  antigo não aplica o corte de contexto da P1.4. A execução de um binário
  histórico com um banco ativo e os locks de um banco de produção continuam
  sem ensaio. O teste de migração foi local, com PostgreSQL 16 e dados fictícios.

## Limites de aceitação e passagem

O replay verifica o comportamento do pipeline com respostas conhecidas.
Métricas de latência de provedor, consumo cobrado e qualidade de um modelo real
continuam fora dessa evidência. O agrupamento é por pergunta normalizada exata.
Operação paga pela nova central, variações lexicais e aprovação do envio no
atendimento não foram iniciadas nesta retomada.

O aceite fica aberto pela ausência de uma auditoria completa de acessibilidade
e pela ausência do fluxo pago na central. Os três commits da retomada estão
locais. A branch ficou 20 commits à frente da referência remota local. O índice
do Git ficou vazio e as alterações anteriores foram preservadas. As duas
atualizações de continuidade ficam no worktree. A P1.5 permanece à espera de
autorização.

A P1.5 foi autorizada em uma sessão posterior. O
[registro da P1.5](AGENTE_IA_P1_5.md) reúne a revalidação de acessibilidade e
o estado de preparação da beta.16.
