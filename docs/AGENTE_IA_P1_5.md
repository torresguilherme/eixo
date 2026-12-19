# P1.5 — controle operacional e encerramento do P1

## Base e decisões

A retomada partiu de `f6eb14d94a`, na branch `feat/agente-ia-p1`, 20 commits
à frente da referência remota local. O roteiro e o registro de continuidade
da P1.4 ficaram no worktree. Os resultados e capturas da P1.4 permanecem
disponíveis no [registro anterior](AGENTE_IA_P1_VALIDACAO.md).

| Entrega | Commit local | Escopo |
| --- | --- | --- |
| A | `1caaba0c2d` | Sugestões no compositor, aprovação, edição e descarte. |
| B | `25bcc0968f` | Agregações no servidor, tabelas de preços por vigência e reservas mensais. |
| C | `a70b9bd1c4` | Estado operacional e caminho pago explícito do Laboratório. |

O hook local voltou a adicionar o conteúdo completo de arquivos parcialmente
preparados. Parte da ligação com orçamento e do schema entrou junto com A.
As entregas foram verificadas na árvore integrada. Para ensaiar a volta à P1.4,
o ponto anterior à série é `f6eb14d94a`.

## Copiloto

No modo Sugestão, o mesmo evento de nova mensagem que acorda o agente
enfileira um rascunho temporário. O modo automático mantém seu caminho normal
de envio. A pausa da empresa prevalece, e canais desligados não iniciam
respostas nem sugestões. A solicitação explícita é restrita aos atendentes
autorizados na conversa e ao canal em modo Sugestão.

O rascunho usa a versão publicada, o catálogo, o Guard, o contexto corrente
e a configuração de emojis. A aprovação relê o contexto e as fontes sob a
trava da conversa. Nova publicação invalida uma sugestão já preparada.
Mudanças de mensagens, transferência, estado da conversa, contato, memória,
agente, canal e pausa invalidam o contexto anterior. O texto editado passa
novamente pelo Guard determinístico. O autor da mensagem é o atendente e a
mensagem registra a referência e a edição. A aprovação envia somente texto
pelo fluxo de mensagens do CRM. O consumo da geração já realizada fica
registrado mesmo quando a resposta se torna obsoleta.

O texto temporário é retirado na transição de envio, descarte ou invalidação
persistida. Uma sugestão invalidada pelo contexto fica inacessível na API
de leitura e de aprovação. A expiração de leitura é de 30 minutos para uma
resposta pronta, e o job diário existente limpa as linhas expiradas. O aviso
de WebSocket leva o ID da conversa, e a busca posterior aplica a política
da conversa. O servidor guarda códigos e referências de diagnóstico junto
à execução. Rascunhos nunca são enviados ao widget ou ao cliente no evento.

## Consumo e operação

O painel agrega período de até 90 dias no servidor e filtra agente, canal,
provedor, modelo e tipo. Replay não usa credenciais. A execução com cobrança
possível é registrada como Laboratório, com pausa e modo reservados às
conversas. O custo usa preço por milhão de entradas e saídas, preço de entrada
em cache quando informado, moeda e vigência. Preço ou consumo desconhecido
fica indisponível. O valor é uma estimativa do EIXO.

A competência começa à meia-noite UTC do primeiro dia do mês. Uma execução
reserva chamadas, tokens e estimativa aplicável nas linhas de empresa e
agente. A trava da empresa é curta e fica fora da chamada ao provedor.
A finalização substitui a reserva por consumo conhecido. Token incerto
mantém uma contabilização conservadora para o limite. Um limite financeiro
pode impedir novas execuções quando houver preço indisponível ou moedas
incompatíveis. O painel informa 80% e o início da próxima competência.
Registros anteriores à implantação entram na primeira medição do mês com
volume conhecido e preço indisponível.

O limite de tokens de entrada usa a estimativa de contexto do EIXO, a margem
das reescritas e o teto de saídas. Respostas de erro e interrupções de rede
podem deixar tokens e custo indeterminados. Esse controle não substitui a
fatura nem o corte do próprio provedor.

O estado operacional mostra versão publicada, alterações pendentes, modos e
horários de canais, fontes desabilitadas para a versão, falhas de provedor,
sugestões aguardando revisão e limites. Uma configuração de provedor por
si só não indica sucesso recente. A central oferece um teste separado com
confirmação explícita **por execução** no servidor. A revisão defensiva
reutilizou o filtro HTTPS/SSRF com resolução validada a cada chamada de
endpoint personalizado e recusa de redirecionamentos. [Orientação OWASP](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html)

## Interface legada e release

A rota antiga segue na árvore. Os testes verificam que o PATCH legado não
edita campos versionados nem publica. A central cobre os fluxos de gestão
atuais. A exclusão da rota deve passar por inventário dos links legados e
clientes antigos e ensaio de upgrade e rollback com uma imagem anterior.
O endpoint de preview legado mantém a exigência de consentimento explícito.

Sequência proposta para a beta.16 após autorização de publicação

1. Revisar os critérios em aberto, os commits e o pacote de evidências.
2. Preparar as notas de mudanças, verificar os avisos de upgrade e ensaiar a
   migração com uma massa fictícia representativa e uma imagem anterior.
3. Fazer backup e validar o retorno ao código anterior. Coordenar web e
   workers na mesma versão para preservar as reservas e evitar jobs sem
   classes correspondentes.
4. Após autorização específica, publicar pelo processo existente e observar
   falhas, latência, jobs de sugestões e bloqueios de consumo. Em rollback
   operacional, preservar o schema aditivo enquanto houver jobs da versão
   nova, drenar esses jobs e só então considerar reverter o schema.

## Retomada de encerramento

Foi reutilizado o worktree de `feat/agente-ia-p1`, que começou em `a70b9bd1c4`.
Os commits A, B e C acima já estavam registrados. As alterações em andamento
foram preservadas. O aceite integrado do P1 permanece aberto.

| Subfase | Estado |
| --- | --- |
| A · Copiloto | Geração e revisão disponíveis no compositor. Foram validados o envio único com autoria humana, a edição protegida pelo Guard, o descarte e a invalidação após troca de contexto. |
| B · Consumo | Agregação e orçamento mensal ativos por conta e agente. Validado com consumo fictício, retentativas, mudança de mês UTC e custo indisponível. Faturamento, limites do provedor e capacidade da VPS seguem sem medição. |
| C · Operação | Estado operacional e teste do Laboratório disponíveis. Replay e caminho com confirmação por execução verificados com respostas simuladas. Qualidade, latência e cobrança de modelo real permanecem pendentes de autorização própria. |

### Testes automatizados

- RSpec integrado no Linux, com PostgreSQL e Redis isolados, executou 311
  exemplos com zero falhas. A rodada focada de configuração executou 21 exemplos
  com zero falhas. A suíte cobriu agente, APIs, jobs, contatos, permissões,
  consumo e compatibilidade legada. [Suíte integrada](../tmp/p15-evidence/rspec-close-final2.log) · [Rodada focada](../tmp/p15-evidence/rspec-close-settings-final.log)
- Vitest executou 56 testes com zero falhas. RuboCop passou nos 15 arquivos Ruby
  com diffs. ESLint retornou zero erros e 20 avisos de tradução e formatação
  nos componentes revisados. O lint rodou diretamente no Docker e no Windows,
  com os commits locais gravados sem o hook de autocorreção do worktree.
  [Vitest](../tmp/p15-evidence/vitest-close.log) · [RuboCop](../tmp/p15-evidence/rubocop-close-final.log) · [ESLint](../tmp/p15-evidence/eslint-close-final.log)

### Navegador e acessibilidade

O Playwright usou Chromium e axe-core 4.14.1 no Rails isolado em Linux,
com `eixo_p15_visual`, um provedor HTTP simulado e apenas dados fictícios.
O HTML confirmou `/vite-p15-label/assets/dashboard-Chh9gtJA.js` para a matriz
integrada. Foram 108 combinações de tela e estado e 12 do orçamento, nas
larguras de 320, 390, 768, 1024, 1440 e 1920 px, em claro e escuro. As 16
verificações complementares da P1.4 cobriram memória, lacunas, cenários e revisão
da publicação em 320 e 1440 px, nos dois temas. Os escopos passaram sem
violações automáticas detectadas. A matriz não registrou rolagem horizontal do
documento. A tabela de consumo usa uma região própria de rolagem com nome e
foco por teclado.

O commit `594c1d7abf` consolidou as correções de contraste da sessão anterior,
acertou a exibição das retentativas e nomeou a seleção de canal que o axe
sinalizou. A rodada de contraste amostral verificou 40 combinações de texto e
fundo nos selects visíveis de consumo, orçamento, Laboratório e cenários. O
axe marcou o contraste como inconclusivo por causa da seta aplicada como
imagem de fundo. A medição no trecho do texto resultou em 14,9:1 a 16,3:1.
Também foram verificados foco ao editar, abertura do orçamento por Enter e
acesso por teclado à gaveta de contato. A auditoria manual com leitor de tela,
zoom e navegação completa por teclado permanece aberta.

O commit `590eb944c2` retirou dois avisos de Canais que descreviam o modo
Sugestão como incompleto. A revalidação focada usou
`/vite-p15-final/assets/dashboard-NQ5nD7ay.js`. O teste confirmou o nome do
seletor, a ausência dos avisos e 12 verificações sem violações ou rolagem
horizontal do documento. O CSS das duas compilações é idêntico após
normalizar o caminho dos assets. [Revalidação de Canais](../tmp/p15-evidence/final-channels/channels.json)

- [Matriz integrada](../tmp/p15-evidence/label/matrix.json) e [auditoria complementar da P1.4](../tmp/p15-evidence/label/audit-p14.json).
- [Edição no compositor](../tmp/p15-evidence/label/composer-dark-390.png), [edição rejeitada pelo Guard](../tmp/p15-evidence/label/composer-rejected-light-390.png) e [sugestão desatualizada](../tmp/p15-evidence/label/composer-stale-light-390.png).
- [Consumo](../tmp/p15-evidence/label/usage-dark-1440.png), [orçamento](../tmp/p15-evidence/label/budget-dark-320.png), [visão geral](../tmp/p15-evidence/label/overview-light-1440.png) e [rota legada](../tmp/p15-evidence/label/legacy-light-1440.png).
- [Canais no bundle final](../tmp/p15-evidence/final-channels/channels-validated-light-390.png).
- [Laboratório](../tmp/p15-evidence/label/lab-light-1440.png), [cenários](../tmp/p15-evidence/label/scenarios-dark-390.png), [revisão de publicação](../tmp/p15-evidence/label/publication-dark-1440.png) e [medição de contraste](../tmp/p15-evidence/label/contrast-detail.json).

### Concorrência e permissões

- O commit `53b8292380` estabeleceu a ordem conversa → conta → agente → canal
  nas verificações finais. A pausa toma a trava exclusiva da conta. As decisões
  de envio e revisão tomam travas compartilhadas. A publicação toma primeiro a
  trava do agente e depois grava os canais. A resposta automática descarta uma
  versão substituída enquanto o provedor trabalhava. A decisão de envio e a
  publicação passam pela mesma linha do agente antes de confirmar gravações.
- O processamento libera a transação de aquisição da sugestão ou da reserva
  antes da rede. O RSpec publica dentro da resposta simulada e verifica que o
  pipeline não abriu outra transação para a chamada. A aprovação faz apenas
  verificações e gravações locais, incluindo a releitura da memória protegida.
- A reserva toma a linha mensal da conta antes da execução. Uma reentrega
  preserva o proprietário de uma execução já medida, inclusive se o job que
  reservou for reexecutado. Uma falha com uso indeterminado ocupa a margem
  reservada no limite. A primeira chamada e as retentativas contam para o teto.
  A utilização agora também conta o encaminhamento automático causado por
  falha de provedor, distinto do encaminhamento solicitado pelo modelo.
- O commit `7351481259` moveu a leitura para dentro da trava usada nas gravações
  de pausa, retenção e orçamento da conta. Em uma conta fictícia sem configuração,
  dois PATCH simultâneos retornaram 200 e preservaram a pausa, 60 dias de
  retenção e o limite de 25 chamadas. No ensaio de reserva, duas execuções do
  Laboratório disputaram as quatro chamadas restantes. Uma recebeu 200, outra
  422, e o consumo subiu de 7 para 8 chamadas após a liquidação da vencedora.
  [Primeira gravação](../tmp/p15-evidence/close/settings-race.json) · [Reserva concorrente](../tmp/p15-evidence/budget-race.json)
- A API exige usuário da conta com acesso à conversa e resolve sugestão por
  conta e conversa. Atendentes da caixa podem aprovar. A configuração de preços,
  limites, Laboratório e operação exige administração da conta. A busca local
  não encontrou integração Enterprise específica para esses fluxos e a suíte
  executou em Community Edition. A retenção, exclusão, supressão de memória e
  mesclagem foram exercitadas pelos testes do agente e de contato. A rota legada
  e a proteção do PATCH legado foram preservadas.
- Uma execução abandonada pode manter o teto registrado até o job diário de
  retenção. A soma de uso conhecido e reservas torna o limite conservador.
  Há cenários em que o provedor aceita a chamada e a aplicação não recebe
  o consumo. A cobrança desses casos só pode ser reconciliada com o provedor.

### Desempenho local

O plano reexecutado em PostgreSQL, com 48 mil execuções fictícias e 9,6 mil da
conta, retornou quatro grupos por agente em 20,676 ms. A agregação leu 8.643
execuções do período, usou 960 buffers em cache e 73 kB no `HashAggregate`.
A busca da última sugestão, após inserir 25 mil sugestões fictícias, usou o
índice de conta, conversa e ID, com 3 buffers e 0,030 ms. O ensaio foi revertido
ao final. [Plano de consulta](../tmp/p15-evidence/query-plan-close.log)

A leitura de consumo examina as execuções da conta dentro do período pedido,
limitado a 90 dias, e devolve até 100 grupos. O trabalho de agregação cresce
com o volume do período. O índice do cenário por agente ainda filtra a data
no heap. A retenção limpa sugestões e execuções em lotes de 250. Há uma linha
mensal por conta e por agente ativo no mês, e preços crescem com alterações
de vigência. O código não define um prazo de expurgo para os totais mensais
e preços históricos. A VPS continua sem ensaio de volume, picos de contenção
ou memória. O snapshot local de 1,06 GiB inclui Rails e workers no mesmo
contêiner e não estima memória incremental por sugestão.

### Migrações e rollback

Em `eixo_p15_rollback`, as migrações `20261219183952` e `20261219183411`
foram revertidas em ordem inversa. O schema recuou a `20261219143259`. As duas
foram reaplicadas e os sete índices esperados estavam presentes. Em uma segunda
cópia, `eixo_p15_rollback_populated`, o ensaio começou com uma sugestão, dois
totais mensais, um preço, um orçamento, uma reserva ativa e uma estimativa.
Esses registros e valores ficaram vazios após a reversão e reaplicação. Os
dois agentes, duas mensagens e cinco registros de execução permaneceram.
O DDL também remove a marcação de sugestões nas execuções e campos de
contabilização detalhada. O retorno de uma imagem anterior com jobs ativos e
a duração de travas de DDL em volume de produção continuam sem ensaio.
[Índices após reaplicação](../tmp/p15-evidence/migrate-state.log) · [Antes](../tmp/p15-evidence/rollback-populated-before.log) · [Durante](../tmp/p15-evidence/rollback-populated-during.log) · [Após](../tmp/p15-evidence/rollback-populated-after.log)

### Preparação da beta.16

- Notas previstas para a beta.16. Sugestões revisáveis no atendimento, uso e
  orçamento mensal, estado operacional e Laboratório com confirmação de créditos.
  O orçamento usa estimativas e uma janela UTC. A gestão versionada fica na
  central e os atalhos legados continuam navegáveis.
- Antes de solicitar publicação, concluir a verificação manual de tecnologias
  assistivas, ensaiar o retorno à imagem anterior e confirmar os limites em uma
  carga sintética maior. A validar com autorização explícita para um modelo
  real, usando roteiros fictícios e teto acordado, qualidade das respostas,
  latência, uso retornado, cobrança, erros e divergências de preço.
- Em um rollout posterior autorizado, acompanhar falhas e repetições do
  provedor, negativas por limite, retenção de reservas, atraso nas filas,
  contenção do PostgreSQL e memória em web e workers. A pausa fica disponível
  para as conversas. Preservar o schema no primeiro retorno de código, drenar
  jobs da nova versão e consultar o backup antes de qualquer reversão de schema.

A série permanece local. Nenhum provedor real, instalação de produção ou
operação financeira foi usado na validação.

A [homologação técnica do P1](AGENTE_IA_P1_HOMOLOGACAO.md) amplia a evidência de
carga e acessibilidade e substitui a recomendação preliminar de rollback pelo
procedimento testado com a imagem anterior.
