# Homologação técnica do P1

Base `37ecaba28c`, branch `feat/agente-ia-p1`. Ambiente Linux local, Community
Edition, bancos e Redis isolados e contas fictícias. Os ensaios de carga e
rollback substituíram o transporte do provedor por respostas locais. O
contêiner da imagem antiga foi executado em rede Docker interna. A beta.16
continua em preparação e o aceite integral está aberto.

## Critérios de aceite

| Etapa | Evidência reutilizada e verificações novas | Critério em aberto |
| --- | --- | --- |
| P1.0 · Respostas e Guard | Regressões gravadas e validação anterior. A homologação preservou o fluxo do Guard, do catálogo, da política de emojis e do encaminhamento humano. | Naturalidade, qualidade e erros do modelo em uma rodada autorizada. |
| P1.1 · Versões e canais | Autorizações, versões, pausa, desligamento, resposta única e migração conforme os registros anteriores. A revisão agora preserva um `false` explícito. | Retorno direto à versão anterior com IA e filas ativas falhou. Aplicar o procedimento controlado. |
| P1.2 · Conhecimento | Exercitada em carga a recuperação de até oito trechos em uma base com 10 mil passagens. A retomada serializou a invalidação de fontes com a gravação da resposta e mediu a trava sob carga. | Permanecem os critérios de catálogo ainda abertos na matriz real. |
| P1.3 · Central | Preservados componentes, tokens e a matriz anterior. Validados os fluxos de foco e de zoom listados abaixo. | Avaliação de usabilidade por uma pessoa sem perfil técnico e leitura falada por tecnologia assistiva em sessão interativa. |
| P1.4 · Laboratório e memória | Reutilizadas as regressões de exclusão, mesclagem e retenção e as capturas de lacunas. Confirmados replay, anúncio de resposta do teste e confirmação separada para o caminho com provedor simulado. | Avaliação com modelo real. |
| P1.5 · Copiloto e orçamento | Aprovado o envio único no banco sob concorrência. Verificados orçamento, caso de reserva abandonada, layout e operação por teclado no Chromium. | Limites e cobrança reais e capacidade na VPS continuam sem homologação. |

Os critérios de produto e as evidências anteriores permanecem em
[P1](AGENTE_IA_P1.md), [P1.4](AGENTE_IA_P1_VALIDACAO.md) e
[P1.5](AGENTE_IA_P1_5.md).

## Acessibilidade

Chromium com Playwright, bundle `/vite-p1-hom-final/assets/dashboard-D5nT36fK.js`.
A avaliação verificou operações por Tab, Shift+Tab, Enter, Espaço e Escape,
ordem e devolução de foco e nomes, papéis e anúncios na árvore de acessibilidade.
Usou como referência teclado e ausência de armadilha, redimensionamento e
refluxo, ordem, foco visível e não encoberto e mensagens de estado.
[WCAG 2.2](https://www.w3.org/TR/WCAG22/)

- No orçamento, o teclado percorreu escopo, limites, moeda e gravação. O botão
  conservou o foco e o estado de gravação apareceu na árvore de acessibilidade.
- No modal de revisão, Tab e Shift+Tab permaneceram dentro da janela e Escape
  devolveu o foco ao acionador. A revisão agora mostra o rótulo traduzido das
  colunas e o valor íntegro. No fixture, uma instrução longa permaneceu visível
  em 200% e 400%. O caso booleano tem regressão automatizada.
- No Laboratório, a primeira confirmação foi acionada por Espaço. O teste
  simulado devolveu foco à confirmação, com a resposta disponível na região
  de estado. No replay, o terminal de mensagens é um log acessível e o foco
  voltou ao campo de escrita. O axe focado do teste com provedor não encontrou
  violações.
- No copiloto, o teclado abriu a edição, posicionou o foco no texto e
  restaurou o botão Editar ao cancelar. A região de estado permanece montada
  e anuncia sugestão pronta, descartada ou enviada, além dos estados anteriores.
  O acionamento por Enter fica no copiloto. O primeiro ensaio tentou focar
  Editar enquanto a geração ainda desabilitava os botões. A rodada focada
  aguardou a ação disponível e confirmou a devolução do foco.
- Na gaveta móvel de contato, Enter abriu a gaveta e a seção de memória.
  O teclado percorreu os controles e, ao fechar pelo acionador, o foco ficou
  no botão de detalhes.
- O zoom foi aplicado pelo próprio Chromium a partir de 1.280 px, com áreas
  CSS de 640 e 320 px em **200% e 400%**. Compositor, Laboratório, orçamento e
  modal de revisão ficaram dentro da largura do documento. A região de rolagem
  da tabela de consumo tem nome e acesso por teclado na matriz anterior.

A evidência de anúncios vem da árvore de acessibilidade, sem confirmação de
fala. O Narrador existe no host Windows, mas a automação Chromium não tinha
uma sessão de áudio de leitor de tela verificável. Permanecem sem conclusão
a leitura falada, seus anúncios e a avaliação manual exaustiva de todos os
critérios e componentes compartilhados. O resultado do axe e destes fluxos
não constitui declaração de conformidade integral com WCAG 2.2 AA.

[Teclado, zoom e árvore de acessibilidade](../tmp/p1-hom-evidence/final/a11y.json) ·
[Compositor verificado por teclado, anúncios e axe](../tmp/p1-hom-evidence/final-status/a11y.json) ·
[Revisão a 400%](../tmp/p1-hom-evidence/final/zoom-400-publication.png) ·
[Orçamento a 400%](../tmp/p1-hom-evidence/final/zoom-400-channels.png)

Passaram 25 exemplos da regressão Ruby direcionada e 56 testes Vitest. O
RuboCop passou nos quatro arquivos Ruby afetados. O ESLint não teve erros.
[RSpec](../tmp/p1-hom-evidence/rspec.log) · [Vitest](../tmp/p1-hom-evidence/vitest.log) ·
[RuboCop](../tmp/p1-hom-evidence/rubocop.log) · [ESLint](../tmp/p1-hom-evidence/eslint.log)

## Carga e concorrência

Rafadas de 10, 40 e 120 conversas por modo, com grupos automático e sugestão
enfileirados juntos, cinco workers de fila `medium` e provedor local de 180 ms.
Foram pré-carregadas 60 mil execuções distribuídas entre duas contas e 10 mil
trechos para um agente. Durante cada rajada houve 40 consultas de atividade e
40 buscas de conhecimento. Em seguida, foram disparadas duas aprovações para
cada sugestão pronta, com até sete consumidores concorrentes. O ensaio segue até
a gravação no CRM. Quedas de rede, entrega ao canal externo e produção real
ficam fora dessa medição. A máquina Docker tinha 16 vCPUs e aproximadamente
15,6 GiB disponíveis ao Docker. O guia da VPS documenta perfis de 2 GB/1 vCPU,
4 GB/2 vCPUs e 8 GB/4 vCPUs. A configuração efetiva da VPS não foi inspecionada.
[Perfis de referência](DEPLOY_VPS.md)

| Ambiente | Conversas por modo | Automático p50/p95/p99 | Sugestão p50/p95/p99 | Gerações terminadas na janela |
| --- | ---: | --- | --- | --- |
| Desenvolvimento | 10 | 8,0 / 14,0 / 14,0 s | 27,7 / 32,8 / 32,8 s | 20 em 33,0 s, 0,61/s |
| Desenvolvimento | 40 | 19,6 / 40,2 / 40,3 s | 92,1 / 106,7 / 106,9 s | Leitura de 77 até a janela aproximada de 105 s; havia trabalho em andamento. |
| Desenvolvimento | 120 | 52,0 / 98,0 / 103,2 s | Sem amostra concluída até o corte de 105 s | 102 em 105,1 s; fila com 133 jobs no corte. |
| Rails em modo produção, local | 10 | 2,1 / 3,2 / 3,2 s | 5,0 / 5,9 / 5,9 s | 20 em 6,2 s, 3,23/s |
| Rails em modo produção, local | 40 | 5,1 / 9,6 / 10,4 s | 16,7 / 20,1 / 20,2 s | 80 em 20,3 s, 3,94/s |
| Rails em modo produção, local | 120 | 11,4 / 21,8 / 23,1 s | 43,0 / 53,5 / 54,4 s | 240 em 54,6 s, 4,40/s |

Cada latência de geração inclui fila desde o início da rajada. Nos ensaios de
desenvolvimento que cruzaram o corte, percentis consideram os registros já
visíveis na leitura final. Não são percentis de todos os itens enfileirados.
O dreno posterior no ambiente de desenvolvimento confirmou as 170 respostas
automáticas e a geração das 170 sugestões. Foram aprovadas 43 na janela do
ensaio. O contraste entre os dois modos do Rails mostra quanto o ambiente de
desenvolvimento afeta a fila. Na configuração de produção local ainda houve
atraso em rajada. A fila compartilhada recebe o job de conversa e outro job
para gerar cada sugestão. Essa sequência ampliou o atraso das sugestões.

Na maior rajada em modo produção, 120 aprovações tiveram sucesso e 120
receberam o conflito esperado. Registros duplicados e falhas inesperadas
observadas foram zero. Os percentis de aprovação foram 0,60/1,18/1,24 s. A
atividade retornou 26 linhas em 14/45/248 ms, e a busca retornou oito trechos em
87/130/378 ms. As duas leituras fizeram em média três consultas SQL por chamada
nessa rodada. As 240 tentativas de aprovação fizeram 10.202 consultas no total.
Nos jobs em modo produção, o p95 de consultas SQL foi 85 no job de resposta
e 88 no job de geração de sugestão. Os 510 jobs do ensaio terminaram sem
exceção observada na instrumentação.
O máximo da fila foi 235, chegando a zero no fim da geração. Foi amostrada uma
sessão esperando trava ao mesmo tempo nessa rodada, com pico de 10 conexões
na janela. Na rodada de 40, a janela de geração terminou com 17 conexões.
O PostgreSQL não registrou deadlocks. A amostragem pode perder esperas curtas.

O processo Sidekiq principal da maior rodada acumulou 56,4 s de CPU entre os
snapshots, com RSS perto de 434 MiB. O processo que gerava a carga terminou
com cerca de 415 MiB de RSS. Fora da rajada, o Docker registrou 383 MiB no
PostgreSQL compartilhado e 32 MiB no Redis. São medições locais e pontuais,
com outros serviços presentes. O tamanho total de `ai_agent_runs` chegou a
35,9 MB para 60.345 linhas e o de sugestões a 213 kB para 170 linhas. A base de
conhecimento ficou em cerca de 4 MB com 10.001 trechos. O ledger mensal dessa
conta permaneceu em duas linhas. O crescimento de longo prazo deve incluir
índices, arquivos, WAL, autovacuum e histórico de preços além desses números.

[Desenvolvimento](../tmp/p1-hom-evidence/load-measured.json) ·
[Modo produção, 10 e 40 por modo](../tmp/p1-hom-evidence/load-prod.json) ·
[Modo produção, 120 por modo](../tmp/p1-hom-evidence/load-prod-large.json) ·
[Jobs em modo produção](../tmp/p1-hom-evidence/load-prod-jobs.ndjson) ·
[Estado após dreno](../tmp/p1-hom-evidence/load-drain-final.log)

## Revisão direcionada

- Pausa, publicação e envio. A ordem das travas permanece conversa → conta →
  agente → canal, seguida pela validação da execução e da memória quando
  aplicável. A pausa da conta serializa com o commit do envio, a publicação
  serializa pelo agente e a versão é conferida novamente antes de enviar.
  O teste de publicação durante a chamada verifica que a geração por provedor
  ocorre fora da transação. A pausa das conversas prevalece sobre fila e modos.
  O Laboratório separado exige consentimento por execução, mesmo quando a
  conversa está pausada.
- Sugestões e isolamento. A aprovação revalida conversa, configuração,
  versão e fontes. A consulta e as mutações usam conta e conversa, com a
  política de acesso da conversa. As corridas de aprovação produziram um
  único envio. As evidências anteriores cobrem atendente autorizado, outra
  conta, retirada de fonte e exclusão de memória. A rodada inicial encontrou
  uma janela entre a última leitura de vigência e o commit. A retomada
  abaixo registra a correção.
- Jobs interrompidos. O worker da beta.16 foi interrompido depois de reservar
  e entrar no transporte simulado, antes de enviar. O RSpec agora verifica
  que a expiração fecha uma execução abandonada como falha. Duas passagens
  da retenção preservam o teto conservador uma única vez. Uma reserva antiga
  pode ocupar o teto até a execução do job diário. Uma cobrança cujo uso não
  retornou precisa ser conciliada com o provedor.
- Retenção e consumo. Sugestões e execuções têm expurgo em lotes. Totais
  mensais e histórico de preços crescem sem um prazo de expurgo específico.
  O orçamento trata custo desconhecido como indisponível. A suíte anterior
  cobriu retentativas, o mês UTC e reservas simultâneas.
- ESLint. Dos 20 avisos anteriores, o aviso que escondia um problema de
  produto era a chave dinâmica de colunas na revisão. Usava maiúsculas em
  chaves que existem em minúsculas. A central agora mostra o rótulo traduzido
  e os valores inteiros. Os 19 avisos restantes no conjunto original referem-se
  a chaves enumeradas de tradução e pontuação. A extensão do lint para
  compositor e chat revelou cinco avisos preexistentes da mesma natureza e
  do `v-if` da raiz. O resultado ficou em zero erros e 24 avisos.

## Rollback operacional

Foi usada a imagem `ghcr.io/torresguilherme/eixo:0.8.0-beta.15`, digest
`sha256:e2817f4d81cd96f47be2cd6ae0730f83ea2769bcc6144ec7318648e6bb2348c4`.
O cenário incluiu um agente ativo, uma versão publicada, documentos,
memórias e mensagens, uma sugestão pendente, uma execução interrompida com
reserva ativa e dois jobs na fila `medium`. O transporte na imagem antiga
também esteve simulado, com entrega externa desativada no ensaio.

| Ensaio | Resultado |
| --- | --- |
| Somente imagem, IA ativa e fila reaproveitada | A beta.15 não reconheceu `AiAgents::GenerateSuggestionJob` e agendou retentativa. Ela retomou `AiAgents::ReplyJob` com o mesmo ID mesmo com pausa geral e canal no modo Sugestão. O provedor simulado recebeu uma segunda chamada e o CRM criou uma mensagem de saída. A reserva permaneceu aberta. Esse retorno direto falhou. |
| Backup restaurado e retorno controlado | `pg_dump` e `pg_restore` em banco novo preservaram mensagem, versão, documentos, memórias, sugestão e reserva. Com o agente desativado e só o job compatível isolado para o ensaio, a beta.15 processou a fila sem executar o provedor ou inserir mensagem. A saúde da aplicação respondeu. |
| Schema | Em uma cópia independente restaurada, a reversão das duas migrações da P1.5 para `20261219143259` eliminou tabelas de sugestões e consumo. Os documentos, memórias e mensagens existentes permaneceram. A reversão de todo o schema até a beta.15 fica sem ensaio e não faz parte do retorno operacional. |

[Estado anterior à troca](../tmp/p1-hom-evidence/rollback-before.json) ·
[Worker da beta.15 com fila incompatível](../tmp/p1-hom-evidence/beta15-unsafe-worker.log) ·
[Retorno direto](../tmp/p1-hom-evidence/rollback-unsafe.json) ·
[Leitura do backup restaurado](../tmp/p1-hom-evidence/rollback-restored.json) ·
[Retorno controlado](../tmp/p1-hom-evidence/rollback-safe.json) ·
[Saúde da imagem anterior](../tmp/p1-hom-evidence/beta15-health.json) ·
[Schema revertido](../tmp/p1-hom-evidence/schema-state.log)

### Procedimento após eventual autorização de publicação

1. Registrar os digests atuais de web e workers, o tamanho das filas e a
   contagem de execuções abertas e reservas. Fazer backup verificável de
   PostgreSQL e dos arquivos da base de conhecimento. Arquivar metadados e
   payloads de jobs relevantes em armazenamento protegido, incluindo `medium`,
   agendados e retentativas, para decidir quais podem ser restaurados.
2. Suspender a automação e pausar a entrada de novos jobs de IA durante a
   troca. Deixar a versão nova concluir os jobs iniciados quando possível.
   Parar a coleta antes do desligamento e conferir filas, workers ocupados,
   reservas e mensagens. Alinhar web e workers na mesma versão antes de
   liberar o tráfego. Em caso de falha, registrar as execuções ambíguas para
   conciliação antes de reenfileirar.
3. Para voltar à beta.15, manter o schema aditivo, desativar os agentes pelo
   campo `enabled` antes de subir a imagem antiga e registrar os estados
   originais para restauração futura. A pausa geral e o modo Sugestão da
   beta.16 não bloqueiam a versão antiga. Isolar os jobs específicos da versão
   nova e os jobs de resposta cujo envio ou consumo seja ambíguo. Preservar a
   fila de entrega para conciliar mensagens que já existem no CRM.
4. Verificar a saúde, a rota legada e os contadores de mensagens e consumo.
   Manter IA desativada enquanto a versão antiga estiver operando nessa base.
   Ao voltar à versão nova, reconciliar reservas e mensagens, validar os
   contextos de novo e liberar apenas jobs compatíveis e elegíveis. Sugestões
   expiradas devem ser geradas novamente pelo operador. Restaurar o backup
   em outro banco primeiro se for preciso recuperar dados. A recuperação por
   ponto no tempo deve preservar as mensagens recebidas após o backup antes
   de qualquer troca de banco.

## Estado da beta.16

As correções foram delimitadas aos defeitos encontrados. A preparação já tem
um procedimento de retorno com preservação do schema, ensaio local de carga,
evidências de acessibilidade e [matriz para modelo real](AGENTE_IA_P1_VALIDACAO_REAL.md).
Aplicar o procedimento de retorno controlado é condição operacional da
publicação. Os ensaios desta homologação foram locais com dados fictícios.

## Retomada final de 19/12/2026

O commit `905efa6e2e` protege a resposta automática, a aprovação humana
e a gravação de uma sugestão. A ordem é conversa → conta → agente → canal →
execução e/ou memória, conforme o caminho → fontes por ID crescente. O
PostgreSQL adquire `FOR SHARE` apenas sobre as fontes consultadas da conta
e conserva as travas até o commit. A ordem permite leituras simultâneas da
mesma fonte e serializa a desativação, a exclusão lógica e mudanças de
vigência com o envio. A exclusão registrada antes da leitura invalida o
resultado. Se o envio trava primeiro, a edição espera o commit.

A publicação usa a trava do agente. A ingestão grava estados na revisão
e na fonte e termina essas gravações antes de fixar a revisão no rascunho
pelo agente. Desativação e exclusão lógica atualizam a fonte diretamente.
O teste de publicação durante a chamada confirma que o transporte fica
fora da transação de envio. O plano local da consulta mostrou ordenação
por ID antes de `LockRows` em duas fontes. A busca da vigência continua
restrita aos trechos recuperados na geração ou na revisão de uma edição.

A expiração por relógio é conferida antes e depois das gravações, com
savepoint quando há um prazo. Cruzar o prazo durante a gravação reverte a
mensagem e suas referências antes de encerrar a execução ou invalidar o
rascunho. A checagem define o instante de validação dentro da transação.
Existe intervalo entre a última checagem de relógio e o commit, assim
como entre o commit e a entrega posterior do canal.

Passaram 144 exemplos RSpec em Community Edition e o RuboCop passou nos
cinco Ruby alterados. Quatro regressões usam PostgreSQL, incluindo disputa
em outra conexão com `NOWAIT` e cruzamento do prazo durante a gravação.
Uma rodada local anterior registrou as falhas originais. O hook do commit
no host Windows não encontrou `bundle`; a validação Ruby foi executada
separadamente no contêiner com Ruby 3.4.13.

### Latência e contenção

Retomado o ensaio em modo produção local com cinco workers, 10.001 trechos
e cerca de 60 mil execuções de histórico, em dois modos com o mesmo número
de conversas por rajada. O provedor simulado esperou 180 ms. O primeiro
ensaio grande acumulou 78 bloqueios legítimos no limite diário do fixture
reutilizado. A rajada de 120 por modo foi repetida com o limite do agente
fictício ajustado de 1.000 para 5.000 chamadas para medir a geração completa.

| Conversas por modo | Automático p50 / p95 / p99 | Copiloto p50 / p95 / p99 |
| ---: | ---: | ---: |
| 10 | 2,08 / 3,18 / 3,18 s | 4,74 / 5,55 / 5,55 s |
| 40 | 4,46 / 7,37 / 8,11 s | 12,98 / 15,52 / 15,66 s |
| 120 | 9,88 / 18,21 / 19,05 s | 33,11 / 40,70 / 41,27 s |

Na repetição maior, houve 240 gerações em 41,59 s. As 240 tentativas de
aprovação geraram 120 envios e 120 conflitos esperados, sem duplicatas.
O p95 das aprovações foi 706 ms. Os 360 jobs da rajada terminaram sem
exceção, retentativa ou descarte. A fila chegou a 235 e zerou. Houve no
máximo uma sessão em espera por trava nas amostras e o contador de
deadlocks ficou em zero.

Na geração de sugestão, o p95 de espera do segundo job foi 15,92 s, após
a passagem pelo job de conversa na mesma fila. O corpo do segundo job
teve p95 de 878 ms. Por etapa, o p95 foi 183 ms para contexto (incluindo
175 ms de busca), 186 ms para transporte simulado, 3 ms para Guard e
247 ms para a transação de conversa. A seção sob trava de conhecimento
teve p95 de 58 ms no copiloto e 96 ms no automático. Ela inclui a validação
e as gravações, e os percentis das etapas sobrepostas não são aditivos.
A espera na fila explica a maior parte da latência. O custo isolado da
trava nova não foi obtido por comparação pareada. A medição anterior da
rajada de 120 por modo registrou p95 de 53,5 s no copiloto.

Os resultados de capacidade ficaram em `tmp/p1-final-evidence/load-capacity.json`
e a decomposição por job em `tmp/p1-final-evidence/load-trace.jsonl`.

### Acessibilidade complementar

No bundle `dashboard-D5nT36fK.js`, um ensaio isolou apenas os retornos de
aprovação do copiloto e acionou Enviar pelo teclado. Após sucesso e após
conflito, o foco voltou para a região do copiloto e Tab alcançou o botão
de pedir nova sugestão. A árvore expôs a confirmação de envio. Na resposta
409, o mesmo texto apareceu na região de status e em um alerta. A possível
leitura duplicada, o teste de fala com leitor de tela e a avaliação por uma
pessoa sem perfil técnico estão em aberto. A evidência fica em
`tmp/p1-final-evidence/a11y-resume.json`.

### Decisão de publicação

A beta.16 ainda não está tecnicamente apta. A
[rodada real](AGENTE_IA_P1_VALIDACAO_REAL.md) cobriu a matriz com ressalvas.
Além dos critérios do modelo, continuam pendentes a latência de rajada
com a configuração de produção, a confirmação assistiva interativa e a
aprovação operacional para publicação. O retorno controlado da beta.15 e
as evidências anteriores continuam válidos para os cenários documentados.

## Fechamento de aceite da beta.16

O copiloto acionado por uma mensagem gera no `ReplyJob` já agendado,
depois do commit que prepara o rascunho. A geração manual da equipe
continua assíncrona em `GenerateSuggestionJob`, que também processa jobs
já existentes. A mesma reivindicação transacional impede duplicação
entre o job de mensagem, o manual e retentativas. A elegibilidade da
conversa, pausa, cotas, versão, memória, conhecimento e aprovação foram
mantidas nos pontos de entrada e commit anteriores.

O listener conserva seis segundos de espera para agrupar mensagens curtas.
Os ensaios abaixo enfileiram diretamente em `medium`, como na medição
anterior, e medem desde o início da rajada. No tráfego normal também
entram essa espera e a cadência de despacho do Sidekiq 7.3.10. A biblioteca
usa por padrão cinco segundos de intervalo médio para um processo, com
variação entre verificações. Esse tempo do agendador fica fora da medição
de fila do ensaio. A fila `medium`
continua abaixo de `critical` e `high`, com concorrência compartilhada
entre os dois modos. Foi removida a segunda passagem pela fila para
sugestões disparadas por mensagens. A amostra continua com 120 conversas
por modo, duas tentativas de aprovação por sugestão, 80 leituras concorrentes,
10.001 trechos, mais de 60 mil execuções de histórico e provedor de 180 ms.

O contêiner tem dois vCPUs e 4 GiB, perfil de referência local equivalente
aos números recomendados no [guia da VPS](DEPLOY_VPS.md). O banco e o
Redis locais estão em contêineres separados. Os números do contêiner não
medem o limite agregado, a carga concorrente nem o tamanho atual da VPS.

| Rodada | Automático p50 / p95 / p99 | Copiloto p50 / p95 / p99 | Gerações/s | CPU do worker | RSS final |
| --- | ---: | ---: | ---: | ---: | ---: |
| Referência anterior, cinco workers | 9,88 / 18,21 / 19,05 s | 33,11 / 40,70 / 41,27 s | 5,77 | — | — |
| Controle pareado, dois jobs, cinco workers | 12,32 / 22,69 / 23,55 s | 40,10 / 48,88 / 49,55 s | 4,81 | 51,18 s | 423 MiB |
| Candidata, cinco workers, primeira | 12,37 / 22,58 / 23,53 s | 36,08 / 48,93 / 49,86 s | 4,79 | 52,70 s | 426 MiB |
| Candidata, cinco workers, repetição | 11,47 / 21,41 / 22,47 s | 37,06 / 48,03 / 48,72 s | 4,89 | 51,33 s | 427 MiB |
| Candidata, oito workers, mesmos limites | 14,19 / 25,66 / 26,64 s | 40,11 / 51,79 / 52,26 s | 4,57 | 55,92 s | 427 MiB |

O controle e as duas repetições terminaram com 120 respostas automáticas,
120 sugestões e 120 aprovações únicas em cada rodada. Houve 120 conflitos
esperados por aprovação repetida, zero duplicatas, zero deadlocks, sem
retentativa ou descarte e fila drenada. A fila chegou a cerca de 235 jobs.
O p95 de aprovação ficou entre 748 e 778 ms. O worker processou 360 jobs
de IA no controle e 240 em cada repetição. A instrumentação por processo
colhe CPU e RSS no início da rajada e após as aprovações.

As repetições reduziram o p50 do copiloto em 3 a 4 s comparadas ao controle.
O p95 ficou praticamente estável e o automático manteve o p95 do controle.
O volume observado exige aproximadamente 16 gerações/s para terminar
240 turnos em 15 s. O ensaio entregou cerca de cinco gerações/s. Chegar
a 15 s também para o subconjunto de sugestões exigiria processar cerca de
114 sugestões no período, além do trabalho automático concorrente.
Com cinco workers a espera pelo job único do copiloto teve p95 de
47,02–47,76 s. O corpo do job registrou 1,34 s e a seção de conhecimento
87–89 ms. Os percentis de etapas aninhadas não são aditivos. O ganho de
remover o segundo job não resolve a vazão. Subir a concorrência para oito
nos mesmos limites piorou os dois modos e elevou a espera observada por
trava de até duas sessões para até quatro. A rodada completou todas as
aprovações esperadas e registrou zero deadlocks e zero duplicatas. O ajuste
de concorrência serviu apenas ao ensaio.

Reservar capacidade para o automático e enfileirar sugestões separadamente
protegeria o atendimento em uma rajada de sugestões, com menos capacidade
disponível para gerar sugestões enquanto o automático ocupar sua reserva.
Antecipar o copiloto na fila compartilhada moveria a espera para os
clientes. A [matriz final](AGENTE_IA_P1_CAPACIDADE.md#rajadas) registra a
meta original como não atingida e conclui as medições do P1.

O plano da busca com 10.001 trechos retornou oito resultados em 53 ms
com buffers quentes, usando os índices de conta e status para os conflitos.
Naquela rodada, a busca de texto calculava o vetor em um scan da tabela.
A [comparação final](AGENTE_IA_P1_CAPACIDADE.md#trabalho-removido) mediu
o uso do vetor persistido e verificou a equivalência do ranking.

Os dados brutos ficam em `tmp/p1-final-evidence/accept-baseline.json`,
`accept-candidate.json`, `accept-eight.json` e `accept-load-trace.jsonl`
na mesma pasta. O rótulo de cinco workers do driver é fixo. A rodada
alternativa foi lançada com `sidekiq -q medium -c 8`.

### Acessibilidade e aceite assistivo

No conflito 409 o alerta agora é a única região que contém a mensagem.
A região de status permanece montada e anuncia uma sugestão obsoleta
detectada na atualização sem conflito de aprovação. Vitest e Chromium
confirmaram a recuperação de foco e o próximo Tab. No Chromium, o envio
bem-sucedido continuou expondo uma confirmação de status.

O Narrador do Windows foi executado na tela fictícia em Chromium visível
com conflito simulado. A captura ETW registrou uma iniciação de fala e
uma chamada SAPI durante a janela do conflito. A árvore acessível
mostrou um único alerta. A captura não continha a transcrição ou o áudio,
então o texto efetivamente ouvido continua pendente de confirmação.

**Roteiro para uma pessoa sem perfil técnico**

1. Abra a conversa fictícia indicada pelo responsável. Ligue o leitor de
   tela. Use Tab para entrar em **Suggested reply** e localizar **Send reply**.
2. Pressione Enter no caso de conflito. Anote se ouviu uma mensagem sobre
   a conversa ter mudado, se foi ouvida uma vez e se ficou claro que deve
   pedir uma nova sugestão. Pressione Tab e confira se chegou a **Request
   new suggestion**.
3. Em outra conversa fictícia com aprovação bem-sucedida, envie pelo
   teclado. Anote se ouviu a confirmação de envio e se conseguiu continuar
   usando Tab. Conte com suas próprias palavras o que aconteceu em cada
   caso e onde ficou bloqueado, se houver.

O responsável prepara os dois cenários com dados fictícios ou usa a página
isolada de teste gravada em `tmp/p1-final-evidence/a11y-dist`, servida via
HTTP local, com `?mode=stale` e `?mode=sent`.

### Veredito

O estoque, o fallback brasileiro e a retirada de fonte com sugestão pronta
passaram na [rodada dirigida](AGENTE_IA_P1_VALIDACAO_REAL.md#fechamento-dos-cenários-pendentes).
Em 19/12/2026, o responsável pelo aceite aprovou a revisão do critério de
desempenho para o piloto controlado da beta.16, com
[limites operacionais provisórios baseados nos ensaios locais](AGENTE_IA_P1_CAPACIDADE.md#limites-aprovados-para-o-piloto-da-beta16).
A meta original permanece como referência.

A beta.16 mantém pendentes os dois pareceres cegos, a confirmação do
resultado ouvido por leitor de tela e o teste de entendimento por uma
pessoa sem perfil técnico. Em 19/12/2026, o responsável dispensou essas
avaliações como bloqueadores deste piloto e autorizou a publicação
sujeita às verificações técnicas de segurança e recuperação. O
procedimento de retorno controlado continua aplicável.

Validação local da retomada com Ruby 3.4.13 em Community Edition. Passaram
138 exemplos RSpec, incluindo job único, revisão concorrente, idioma e
conflito de planilha legado, e mais seis de orçamento e retenção. Passaram
também dois testes Vitest. RuboCop passou
nos 15 arquivos Ruby. ESLint terminou com zero erros e três avisos
preexistentes no componente. O teste de teclado em Chromium usou o
componente real compilado com respostas simuladas.

O [encerramento técnico](AGENTE_IA_P1_CAPACIDADE.md) reúne a matriz de
capacidade, o [formulário cego preenchível](AGENTE_IA_P1_FORMULARIO_CEGO.html)
e o [roteiro assistivo](AGENTE_IA_P1_ROTEIRO_COPILOTO.md).
O [plano da beta.16](BETA_16_PUBLICACAO_CONTROLADA.md) aplica o retorno
homologado na sequência de publicação, com critérios de interrupção e
acompanhamento do piloto.
