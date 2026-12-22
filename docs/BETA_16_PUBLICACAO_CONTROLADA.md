# Beta.16 — publicação controlada

## Resultado em 19/12/2026

A VPS está na beta.16, revisão `03cac11831c5819252ba7f4db4e371b8bcd2dde2`.
O [workflow de publicação](https://github.com/torresguilherme/eixo/actions/runs/50549874902)
concluiu os dois builds e o manifesto. A [pré-release no GitHub](https://github.com/torresguilherme/eixo/releases/tag/v0.8.0-beta.16)
foi publicada às 20:20 BRT.

| Artefato | Digest |
| --- | --- |
| Índice OCI | `sha256:8ffaac8d8f98000b634419b6d3bfce5cc5f0ea7361af7ba4fec450b421dec50e` |
| `linux/amd64`, em execução no Rails e no Sidekiq | `sha256:35c6e4599b6610d602f2109feeba59bb290dffbea798f96f3ea9a426d3644e1c` |
| `linux/arm64`, disponível no GHCR | `sha256:86bd4ae728bbb429b53297e38934e54bb4d41cdba2b7c27ce99e185505154b23` |
| Beta.15 preservada na VPS para retorno por imagem | `sha256:e2817f4d81cd96f47be2cd6ae0730f83ea2769bcc6144ec7318648e6bb2348c4` |

- O backup original `/opt/eixo-app/backups/beta16-20261219-194724` passou
  pela conferência de hashes, catálogo do dump e leitura do arquivo de anexos.
  A consulta com timestamps em UTC encontrou zero alterações posteriores nas
  tabelas verificadas de mensagens, anexos, conversas, negociações, propostas
  e agentes. Antes do corte também foi criado
  `/opt/eixo-app/backups/beta16-20261219-201311`, restaurado em banco isolado,
  com hashes e inclusão dos anexos conferidos. O backup do corte está no
  primeiro diretório em `cut-chatwoot.dump`, `cut-storage.tar.gz`,
  `legacy-agents.private.csv` e `CUT-SHA256SUMS`.
- As sete migrações foram aplicadas. Versões `20261218150258`,
  `20261218162628`, `20261219142520`, `20261219142901`, `20261219143259`,
  `20261219183411` e `20261219183952`. A comparação com o backup do corte
  preservou as contagens de contas, contatos, conversas, mensagens,
  negociações, propostas e agentes. Foram confirmados um canal migrado,
  uma versão publicada e zero índices inválidos. O log da migração está
  em `migrate.private.log` no diretório do corte.
- O smoke de produção passou no login, nas leituras do CRM e do financeiro,
  no isolamento entre contas, na Central, no Laboratório simulado e na
  disponibilidade do copiloto ao pausar e retomar a conta fictícia. A
  transação foi revertida, sem resíduos, com fila de teste, transporte do
  provedor bloqueado e zero mensagens externas ou operações financeiras.
  Saúde, login e JavaScript compilado retornaram HTTP 200 por HTTPS.
- Rails, Sidekiq, PostgreSQL e Redis estavam operacionais, com Sidekiq
  registrado no Redis e cinco threads de aplicação. As filas de aplicação,
  retentativas e descartes estavam vazias. Nenhum job de IA precisou ser
  isolado e não havia execução ou reserva de IA em aberto. O Rails ficou
  temporariamente fora do tráfego durante o corte. A amostra dos
  logs dos contêineres não apresentou marcadores de erro ou 5xx. Os quatro
  contêineres não apresentaram reinícios ou OOM. A VPS tinha 2.591 MiB de
  RAM disponível e 171 GiB livres em disco. A swap continuava quase cheia,
  sem leitura ou escrita na amostra final.
- O agente manteve sua configuração, o canal e o estado cadastrado. A conta
  ficou pausada, com zero agentes disponíveis para operar. O CRM está
  disponível para atendimento humano, com a configuração da Meta preservada.
  O piloto de IA está inativo porque a entrada da caixa pública de WhatsApp
  não permite aplicar os limites operacionais aprovados. A capacidade sob
  carga de IA na VPS segue por demonstrar.
- Os dois pareceres cegos de naturalidade, clareza, contexto e repetição e
  o aceite humano do copiloto com teclado e Narrador continuam pendentes.
  A autorização dispensou esses itens como condição da publicação piloto.

### Acompanhamento com IA pausada

| Janela (BRT) | Conferências |
| --- | --- |
| 24 h, 20/12/2026 às 20:20 | Confirmar digest, saúde, login e atendimento humano. Comparar 5xx, filas, retentativas, descartes, reinícios, conexões PostgreSQL, CPU, RAM e atividade de swap com a amostra pós-corte. Conferir a pausa da conta e ausência de novas execuções ou reservas de IA. |
| 72 h, 22/12/2026 às 20:20 | Repetir as verificações, comparar os picos com a janela de 24 h e registrar incidentes e o estado operacional do CRM. Manter a pausa da IA. |

Reutilize `tmp/beta16-vps-smoke-status.sh` para o diagnóstico de leitura,
com logs do Swarm, `vmstat` e as métricas do Sidekiq. Se houver regressão
que prejudique a operação, aplique o procedimento de
[interrupção e retorno](#interrupção-e-retorno).

## Decisão de publicação

A revisão do critério de desempenho foi aprovada em 19/12/2026 para um
piloto de um tenant, com cinco threads, até três novos turnos/s somados
entre automático e copiloto, rajadas de até dez turnos por modo e fila
drenada entre rajadas. A meta original de p95 de 15 s em rajada de 120 por
modo e os resultados locais permanecem como referência. A capacidade da
VPS precisa ser observada no piloto.
[Evidências e limites aprovados](AGENTE_IA_P1_CAPACIDADE.md)

| Critério | Estado |
| --- | --- |
| Desempenho local e limite provisório | Aprovado para exposição controlada |
| Naturalidade, clareza, contexto e repetições | Dois pareceres cegos pendentes, dispensados como condição deste piloto |
| Uso do copiloto, teclado e Narrador | Avaliação humana pendente, dispensada como condição deste piloto |
| Versão instalada, capacidade disponível, backup e filas da VPS | Conferir na janela autorizada |
| Publicação | Autorizada em 19/12/2026, condicionada às verificações técnicas de segurança e recuperação |

Quando as avaliações forem retomadas, entregue o [formulário offline](AGENTE_IA_P1_FORMULARIO_CEGO.html) aos dois
revisores separadamente. Depois de receber os dois pareceres, aplique a
chave reservada conforme o [critério de cinco casos em comum](AGENTE_IA_P1_CAPACIDADE.md#aceite-humano).
Registre os totais e as divergências sem divulgar a chave. Use o
[roteiro assistivo](AGENTE_IA_P1_ROTEIRO_COPILOTO.md) para registrar as
ações e o que se ouviu no Narrador. Se houver reprovação, delimite a
correção ao cenário observado antes de repetir o respectivo aceite.

## Candidata e Fase 2

- A referência publicada é `v0.8.0-beta.15` (`0c698057b3`), ancestral da
  `feat/agente-ia-p1`. A imagem local usada no retorno homologado tem digest
  `sha256:e2817f4d81cd96f47be2cd6ae0730f83ea2769bcc6144ec7318648e6bb2348c4`.
  A versão instalada na VPS fica para confirmação. Se a VPS tiver outro
  digest ou outra versão, compare a árvore e as migrações reais antes de
  autorizar a troca.
- `main` e `origin/main` apontavam para `0aff18c36e` na verificação local.
  A Fase 2, incluindo contexto comercial e histórico (`4d5febea5b` e
  `bbbfb4ade0`), está na `main` e fora da candidata. A preparação usa a
  branch do P1 como origem, com a versão `0.8.0-beta.16` e as notas de
  release em preparação. As atualizações de Crass e Oj da `main` estão no
  lockfile da candidata via `55b0667e34`. No início da preparação, a `main`
  tinha 13 commits exclusivos e o P1, 48. A base beta.15 tem 47 commits a
  menos que o P1 naquele ponto, `681d65f23d`, e nenhum commit exclusivo.
- Após publicação e estabilização, manter o Agente de IA em manutenção.
  Em uma janela futura autorizada, integrar o P1 publicado a partir de
  `main`, preservando os commits comerciais. Conferir sobreposições em
  rotas e componentes do CRM, validar o que foi integrado e retomar em
  branch comercial própria. Priorizar atendimento → negociação → proposta
  → aceite → cobrança Pix → confirmação de pagamento → acompanhamento
  financeiro → relacionamento. O acabamento visual e a produtividade
  ficam para etapas posteriores.

## Verificações locais da release

- O diferencial de dependências em relação à beta.15 é `pdf-reader` 2.16.0
  e suas dependências, Crass 1.0.10 e Oj 3.17.8. As versões de Rails e
  Sidekiq e o lockfile JavaScript permanecem iguais. O manifesto JavaScript
  recebeu apenas o número da release.
- A configuração de Swarm e a de Compose de produção passaram na leitura
  local com ambiente fictício. A validação conferiu cinco threads e uma
  réplica de Sidekiq no recorte do piloto. A instalação ativa precisa de
  conferência na janela autorizada.
- O backup local da base sintética da beta.15 foi lido e restaurado em
  outro banco PostgreSQL 16. Contagem no destino restaurado de duas contas,
  dez contatos, dez mensagens e dois agentes antes de migrar.
- As sete migrações foram aplicadas nessa restauração com o código da
  candidata `3462d4c139` em Rails de produção no contêiner local. O
  PostgreSQL registrou zero índices inválidos. A comparação preservou
  contas, contatos, conversas, mensagens, negociações, propostas e
  configurações de agentes. O preenchimento criou os dois canais legados
  e as versões publicadas correspondentes. Trilha local em
  `tmp/beta16-before.log`, `tmp/beta16-migrate-source.log` e
  `tmp/beta16-after.log`.
- O Dockerfile de release concluiu o build `linux/amd64` de `f4995b45f4`.
  A imagem conferiu versão, manifesto Vite, `bundle check` e todas as
  migrações em `up`. A verificação de empacotamento confirmou a exclusão
  de `.env`, `.git`, specs, testes, evidências e do formulário cego. A
  busca por padrões de credenciais nos arquivos da aplicação pesquisados
  não retornou ocorrências. A trilha fica em
  `tmp/beta16-docker-final-amd64.log` e `tmp/beta16-image-audit.log`.
- O smoke da imagem final passou em PostgreSQL e Redis isolados. A web
  iniciou pelo entrypoint do Swarm e serviu o frontend compilado. O
  Chromium abriu o login e navegou até o painel do copiloto. As leituras
  de conversas, contatos, negociações, propostas, financeiro,
  Central, base de conhecimento, versões, consumo e memória passaram.
  A outra conta foi negada. O Laboratório usou simulação. No copiloto, o
  worker gerou duas sugestões fictícias. A edição e aprovação gravaram
  uma única mensagem. A segunda aprovação retornou conflito e o descarte
  gravou zero mensagens. Pausa e reativação se refletiram na disponibilidade.
  A amostra final tinha zero jobs à espera em `medium`, em retentativa e
  em descarte. A avaliação humana segue em aberto.
- Foram reutilizadas as regressões de recuperação, fontes, permissões,
  versões, jobs e pausa e o ensaio anterior de rollback. A matriz de
  carga e a rodada documentada com provedor real foram preservadas.
  [Resultados anteriores](AGENTE_IA_P1_HOMOLOGACAO.md)

## Compatibilidade a conferir na janela de publicação

A candidata traz sete migrações depois da beta.15. A primeira cria canais,
versões e pausa por conta, relaxa a obrigatoriedade e unicidade de
`ai_agents.inbox_id` e preenche um canal automático e uma versão publicada
por agente legado, preservando suas instruções, agenda e estado. As demais
criam conhecimento, laboratório, revisão de execuções, controles de
memória, lacunas, sugestões e consumo. `20261219142901` cria índices
concorrentes fora de transação. Em caso de falha, confira o histórico e o
estado de cada coluna e índice antes de decidir como continuar.

Preserve o arquivo de ambiente, a chave da aplicação, os volumes e as
configurações existentes. Compare somente nomes e fontes das variáveis
necessárias. Confirme conexão com PostgreSQL e Redis, armazenamento,
domínio e `SIDEKIQ_CONCURRENCY=5` na única réplica. No Swarm, `config/sidekiq.yml`
usa 10 como padrão sem essa variável. Cinco é o padrão do Compose de
produção do repositório, não da stack Swarm. Preserve o perfil de memória
existente e observe a pressão no host. Confirme também `POSTGRES_PORT` no
ambiente efetivo do Swarm. O entrypoint usa essa variável na espera pelo
banco. O instalador e o Compose fornecem `5432` para o perfil padrão.
Com cinco threads para as filas de aplicação, o processo local reportou
sete no total. As duas adicionais pertencem à fila exclusiva de saúde do
`sidekiq_alive`. Confira as filas e o pool da aplicação ao validar o perfil
do piloto no Swarm.

Use a imagem candidata construída do commit aceito, com digest fixo para
web e worker. Se a arquitetura da VPS diferir da imagem local verificada,
obtenha o resultado de build e boot para essa arquitetura antes da troca.
Compare `db:migrate:status` da instalação ao intervalo esperado e valide
pré-requisitos do PostgreSQL, inclusive extensões usadas pela busca.
[Instalação na VPS](../deploy/app/README.md)

Após confirmar as condições técnicas da autorização de publicação, confira o
diff desde o commit verificado, registre a data no changelog e fixe o
commit da candidata. A tag de release `v0.8.0-beta.16` aciona o workflow
de publicação Docker. Confira as imagens por arquitetura e os digests
do manifesto antes de atualizar o Swarm. Apresente como pré-release de
piloto controlado e use as notas do [changelog](../CHANGELOG.md).

## Antes da janela

1. Confirme autorização, commit, arquitetura e digests instalados e
   candidatos. Registre versão do banco, volumes, serviços, réplicas,
   saúde do Traefik, web e worker, reinícios, CPU, memória e disco. Confira
   saúde, conexões e transações do PostgreSQL, memória e persistência do
   Redis e estado do Sidekiq. Reserve espaço para a imagem nova, o dump e
   os anexos. Preserve a imagem anterior pelo digest registrado.
2. Fixe uma linha de base de HTTP, filas, execuções, orçamento e mensagens.
   Inventarie todos os jobs com foco em `medium`, agendados, retentativas
   e descartes. Registre classes, IDs, estado de execução e efeitos já
   persistidos. Mantenha payloads em armazenamento protegido, fora de Git
   e relatórios compartilhados.
3. Faça backup consistente do PostgreSQL e do armazenamento de documentos
   e anexos, local ou externo conforme a instalação. Preserve ambiente e
   configuração separadamente. Verifique integridade, catálogo do dump,
   leitura dos anexos e restauração em destino isolado e autorizado. O
   script Swarm copia o banco. Os anexos exigem verificação própria.
4. Confirme quais caixas e operadores compõem o piloto e quem pode pará-lo.
   Registre flags de todos os agentes e canais para reativação seletiva.
   Separe a conta fictícia de smoke da operação de atendimento.

Use `docker service ls`, `docker service ps` e `docker service inspect`
com seleção apenas dos campos de imagem e réplicas. Confira `df -h`,
`docker stats`, `pg_isready`, `pg_stat_activity`, `PING` e `INFO` no Redis
e a página ou API administrativa do Sidekiq. Mantenha credenciais e
payloads fora do relatório.

## Troca e reativação

1. Suspenda admissões e desative agentes pelo campo `enabled` enquanto a
   beta.15 ainda estiver ativa. Pare tomada de novos jobs no worker
   durante o corte e permita encerrar o que já começou. Concilie respostas
   gravadas, entregas e reservas pendentes. Mantenha bloqueadas chamadas
   externas de validação. Coloque a web em manutenção ou bloqueie o tráfego
   relevante antes da migração para impedir novos agendamentos.
2. Com a coleta suspensa, preserve jobs compatíveis pelo ID e mantenha
   as filas não relacionadas à IA. Isole jobs incompatíveis e todos os de
   IA com entrega ou consumo ambíguos. Inclua `AiAgents::ReplyJob` na
   conciliação apesar de a classe existir em ambas as versões. Examine as
   filas de entrega antes de qualquer repetição de mensagem já gravada.
3. Com web e worker antigos fora do tráfego, execute a migração uma vez em
   contêiner avulso com a imagem candidata e o ambiente preservado. Confira
   status e índices. Suba a web com as réplicas do worker ainda suspensas,
   verifique saúde e sincronize os digests. Suba um worker com cinco
   threads. Reintroduza apenas jobs classificados e elegíveis. O script
   `atualizar.sh` migra e sobe toda a stack, por isso a sequência controlada
   usa etapas separadas. Depois da convergência, registre a versão e a
   anterior no controle da stack e confira o estado de update do Swarm.
4. Execute o smoke abaixo com conta isolada, provedor simulado e canal de
   teste. Confirme zero envios externos e zero chamadas pagas na validação.
   Só libere a conta piloto após os checks, com canais escolhidos e com a
   autorização operacional correspondente.

### Smoke depois da troca, antes do piloto

| Área | Verificação e resultado esperado |
| --- | --- |
| Login e navegação | Login de homologação, recursos estáticos carregam, menu e rotas respondem |
| Conversas e contatos | Abrir atendimento fictício, visualizar mensagens e contato, conferir que uma segunda conta recebe a negativa esperada |
| Negociações, propostas e financeiro | Abrir lista e detalhes de registros fictícios já existentes, conferir totais sem emitir cobrança, aceitar proposta ou movimentar valores |
| Central e Laboratório | Abrir configuração, testar cenário simulado, consultar execução e versão em uso |
| Copiloto | Gerar, editar e aprovar em canal fictício, exatamente uma saída interna. Descartar e invalidar por nova mensagem, zero saídas nesses casos |
| Memória, base de conhecimento e versões | Conferir memória e fonte fictícias, vínculo com revisão publicada e acesso limitado à conta |
| Consumo, orçamento, pausa e permissões | Conferir contador de teste, bloquear uma nova execução com pausa e verificar acesso com operador sem permissão administrativa |
| Operação | Conferir saúde, logs, filas, retentativas e descartes, CPU, RSS e conexões. Sem efeito externo e sem erro novo nos checks |

## Como aplicar os limites do piloto

O código tem pausa, seleção de canais, cotas por conversa e por dia e
orçamento mensal. O limite de três turnos/s e as rajadas são controles
operacionais. Cinco threads limitam execução concorrente do worker.

- Habilite IA em um único tenant e só nas caixas combinadas. Mantenha as
  demais desligadas. Faça a entrada automática apenas por canal onde o
  operador controla quando cada turno é liberado. Em canal público com
  chegadas imprevisíveis, mantenha o automático desligado. Coordene os
  acionamentos manuais do copiloto com a mesma pessoa responsável.
- Registre o instante e o modo de cada turno admitido pelos dois fluxos.
  Na entrada contínua, solte até três em qualquer janela de um segundo.
  Para uma rajada autorizada, solte até dez por modo. Antes de outra
  rajada, confira que zeraram espera e trabalhos do piloto em execução ou
  agendados para processamento, inclusive a janela de agrupamento de
  mensagens. Registre o dreno antes de retomar.
- Se a entrada deixar de ser controlável, pause o piloto pela conta e
  feche a admissão até conciliar a fila. Cotas diárias e orçamento atuam
  separadamente. Compare chegada e início efetivo dos jobs, pois o
  agendador e outras filas podem concentrar a execução.

## Interrupção e retorno

**Interrompa a troca ou mantenha agentes desativados** se o backup falhar
em qualquer verificação, a migração falhar ou houver índice inválido, a
imagem em execução divergir do digest planejado, web/worker não ficarem
saudáveis em 10 minutos ou um caminho essencial do smoke falhar. Acesso
entre tenants, mensagem duplicada, entrega externa no smoke ou chamada
inesperada ao provedor exigem interrupção imediata e conciliação.

**Pause o piloto** se a fila crescer em três amostras consecutivas com
intervalo de um minuto sob entrada estável, se os jobs do piloto continuarem
pendentes cinco minutos após fechar a admissão, se houver reserva sem
conciliação ou se ocorrer OOM/reinício. Se o problema persistir com IA
desativada ou impedir a operação essencial, inicie a recuperação.

1. Feche a admissão, desative os agentes pelo campo `enabled`, suspenda
   a tomada de jobs e concilie saídas e consumo. Arquive e isole classes
   exclusivas da beta.16 e execuções ambíguas. A pausa nova e o modo
   sugestão não impediram o envio na beta.15 no primeiro ensaio.
2. Retorne web e worker aos digests anteriores, com o schema da beta.16
   intacto e IA desativada. Confira saúde, rotas legadas, mensagens,
   reservas e jobs compatíveis antes de abrir o tráfego. Preserve
   documentos, memórias, versões, sugestões, mensagens e consumo. Use
   troca de imagem sem executar `db:rollback` ou o fluxo automático
   de `atualizar.sh --voltar`, que volta a invocar a tarefa de banco.
3. Use backup somente se necessário. Primeiro restaure em destino
   separado, compare mensagens e outros registros recebidos após o
   backup, calcule o impacto de uma perda e obtenha a decisão de
   recuperação antes de trocar o banco. Retomar a beta.16 exige conciliar
   reservas e saídas antes de reintroduzir jobs e validar novamente as
   sugestões. [Rollback homologado](AGENTE_IA_P1_HOMOLOGACAO.md#rollback-operacional)

## Acompanhamento do piloto

Use os logs do Swarm/Rails, `docker stats`, saúde de serviços, Sidekiq,
`pg_stat_activity`, Redis e os painéis de atividade e consumo do EIXO.
Colete contagens e tempos. Use identificadores internos para conciliação
em ambiente protegido. A confirmação para cada mensagem aprovada compara
a execução e a conversa com o número de saídas persistidas.

| Quando | O que registrar |
| --- | --- |
| Linha de base e primeira hora | Registrar antes de liberar o piloto, após o primeiro lote, e aos 15, 30 e 60 min. Observar HTTP 5xx, latência por modo da chegada à resposta ou sugestão, tamanho e idade da fila, falhas/retries, uso de CPU e memória, reinícios e conexões PostgreSQL |
| Até 24 h | Repetir a cada hora com piloto ativo e consolidar ao fim. Conferir admitidos por modo, dreno, chamadas e erros de provedor, reservas/liquidação, saídas duplicadas, transferências humanas, falhas de recuperação documental, sugestões obsoletas e reclamações |
| Entre 24 h e 72 h | Repetir no início e no fim de cada janela de operação e ao receber alertas ou relatos. Comparar picos, tendência de fila e recursos, uso e reclamações com o dia anterior. Registrar a decisão de manter, restringir ou pausar aos 72 h |

Em cada janela, compare erros, latências e recursos com a linha de base.
CPU ou memória acima de 85% do limite disponível por 10 min exige reduzir
admissão e verificar a saúde antes de retomar. Discrepâncias entre chamadas,
reservas e mensagens devem ser conciliadas antes de liberar outro lote.
Qualquer expansão exige decisão própria com os dados observados na VPS.
