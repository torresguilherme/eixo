# Prontidão comercial do EIXO CRM

## Estado inicial confirmado

Em 28/12/2026, a API de produção respondeu `0.8.0-beta.25`, com banco e fila prontos.
Rails e Sidekiq na VPS executam `b0744f152f9f64fba565c04aed9ea53f6ad0f44c`, manifesto
amd64 `sha256:b2afb3a50ed89e4da31df472aba8444ae9599e09b13337949bb9530c93325b9b`.
A tag anotada beta.25 aponta para o mesmo commit. A Release correspondente está ausente
e a execução pública 52144859225 parou por essa ausência. O site indica beta.21.

A branch do trabalho é `audit/prontidao-comercial-eixo-20261226`. A referência de entrada
é `85e8cca0a2`, com imagem local executável `9463951439`. A consulta ao GitHub mostrou
ausência de PR, de execução remota e de tag para esta candidata. Os dois snapshots locais
alterados por fim de linha são preexistentes. O trabalho de demonstração e portabilidade
também tem alterações preexistentes em outro worktree, `eixo-demonstracao-beta27`.

## Ordem de execução e bloqueadores

| Prioridade | Critério | Estado inicial | Condição de aceite |
| --- | --- | --- | --- |
| P0 | Fronteira multi-tenant | Evidência local parcial | Validar autorização de APIs, subscrições e trabalhos assíncronos; qualquer vazamento confirmado bloqueia o corte |
| P1 | CI e imagem | Imagem incremental homologada localmente | Build canônico, CI do head e digest auditado; aguarda ticket Linear e autorização de envio |
| P1 | SMTP do piloto | VPS sem host SMTP; captura local comprovada | Caixa controlada, relay autorizado, autenticação e entrega externa |
| P1 | Pix e telemetria | Traefik 3.4.0 com access logs e sem rota dedicada em produção | Validar configuração, escopo dos coletores e plano de corte/volta |
| P1 | Recuperação e exportação | Restore histórico de laboratório; ferramenta oficial de backup copia só o banco | Restaurar conjunto consistente e medir; validar fronteira dos exports |
| P1 | Demonstração hospedada | Cadastro fechado; implementação em worktree separado | Revisar e testar o ciclo sem alterar o comportamento self-hosted |
| P2 | Divulgação e privacidade | Release beta.25 ausente, conteúdo público divergente | Pré-release da tag confirmada e sincronização pública autorizada |
| P2 | Experiência, carga e integrações | Evidência anterior limitada ao escopo e massas registrados | Reexecução comparável e aceite explícito por integração |
| P3 | Ajustes menores | Sem novo bloqueador confirmado | Corrigir apenas com impacto demonstrado |

Próximo comando de execução local: `docker buildx build --platform linux/amd64 --load -f docker/Dockerfile`
em checkout limpo da revisão auditada. Em paralelo, começar as verificações de autorização e
recuperação. Usar dados fictícios e manter as operações externas condicionadas às autorizações.

## Critérios e rastreabilidade

A última nota demonstrada é **6,34/10**, exibida antes como 6,3/10. A meta é 9,00/10.
Os nove pesos e as 170 ações da [auditoria anterior](FECHAMENTO_PRONTIDAO_COMERCIAL_BETA_26.md)
continuam sendo a referência. A [matriz de entrada](auditoria-prontidao-comercial/MATRIZ_BETA_26.csv)
contém as ressalvas por ação e as 11 pendências sem execução acumulada. Nenhum teste da bancada
vale como homologação de produção.

## Implementação e evidências desta rodada

| Unidade | Correção e teste | Resultado | Risco residual |
| --- | --- | --- | --- |
| HTTPS e Pix | `252b12a307` marca o cookie do Super Admin como Secure no Swarm e adiciona HSTS às rotas normais e Pix. Smoke no Traefik 3.4.0 com a configuração renderizada e TLS local. | Super Admin 200 e cookie Secure, HttpOnly e SameSite=Lax. HSTS `max-age=31536000`. Três caminhos Pix devolveram 404/404/401 em HTTPS; nenhuma ocorrência do marcador fictício nos logs do Traefik ou Rails. O controle `/api` foi registrado. | VPS ainda sem a rota Pix, cookie Secure e HSTS. Examinar destinos do Vector com o operador antes do aceite. |
| Isolamento | `71160bc51b` amplia contratos de autorização, executados com dois tenants e perfis separados. | **151 exemplos sem falhas**. REST com leitura própria e recusa de registros de outra conta em contatos, caixas, funis, negócios, propostas, cobranças e financeiro. Cobre também atualização/exclusão de contato, busca, exports, mensagens, anexos, fontes de conhecimento, memórias e subscrição WebSocket na bateria agrupada. | Ainda falta jornada completa de notificações, cache e processamento entre tenants sob concorrência, além de cobertura integral por perfil e canal. |
| Cadastro e controles defensivos | `011dc000cd` corrige uma expectativa de CI desatualizada que ainda exigia emissão síncrona de recuperação. A regressão agora verifica que a resposta precede a emissão e que o Sidekiq a processa. | **272 exemplos sem falhas** no reteste agrupado de enumeração, rate limit, acesso HTTP, proteção de URLs, uploads, Pix, Salesbot e IA com provedores simulados. A primeira execução documentou a expectativa obsoleta. | Rate limit sob IP compartilhado, entrega real e testes de carga representativos seguem abertos. Cobertura dirigida de segurança não equivale à verificação exaustiva de CSRF, XSS, SQL injection e mass assignment em todas as rotas. |
| Backup e continuidade | `82f64bb020` e `6f3c85e684` empacotam banco, anexos locais e configuração com SHA-256, validação e publicação atômica do diretório. | Backup verificável em **5,161 s**. Restore SQL e extração de storage em **47,072 s**. Arquivo alterado e destino existente foram recusados. | Tempos excluem boot e troca de tráfego; não são RTO de produção. RPO de produção, storage remoto, plano de retenção externa e recuperação Evolution precisam de aceite. |
| Navegador | Login na imagem homologada usada no laboratório, Playwright com viewport e tema de sistema. | **12/12** combinações de 320, 390, 768, 1024, 1440 e 1920 px nos temas claro e escuro. Sem overflow horizontal ou exceções de página. Campo nomeado na árvore AX e navegação por Tab em todas. | Cobertura de login apenas para esta reexecução. As capturas comerciais anteriores ficam vinculadas às suas revisões. Leitor de tela real e contraste completo continuam abertos. |
| Portabilidade e demonstração | Cópia isolada das alterações beta.27, com locks de segurança beta.26, em banco e Redis dedicados. | As duas migrations de demonstração e **14 exemplos** passaram. Uma transferência de laboratório entre dois bancos e contêineres distintos preservou vínculo, valor decimal, acentuação e bytes do anexo, com dry-run e reexecução idempotente. | Artefato híbrido de teste. A transferência direta testou os serviços de exportar e restaurar, sem executar a interface GnuPG. Há lacunas de expiração de reservas não confirmadas, eliminação verificável e e-mail externo. A beta.26 mantém o cadastro hospedado fechado. |

O restore comparou impressões digitais determinísticas das 13 tabelas e SHA-256 dos
nove arquivos. A massa recuperada tinha 11 organizações, 39 usuários, 13.123 contatos,
2.461 conversas, 2.494 mensagens, 6.569 negociações, 27 propostas, 38 cobranças Pix,
41 lançamentos, nove fontes e 13 fragmentos de conhecimento. As URLs, credenciais e
registros pessoais ficaram fora do relatório. O caminho de rollback foi validado na
rodada anterior e as duas imagens voltaram a responder sobre cópias do banco restaurado
nesta rodada. Não há alterações de migração entre o SHA da beta.25 e a candidata beta.26.

## Imagem canônica

O build de `docker/Dockerfile` terminou para Linux amd64. A imagem local
`eixo-b26-audit:official-011dc000cd` traz `011dc000cd504c82a4e851e713e8531a49463bf6` no
rótulo OCI e em `/app/.git_sha` de Rails e Sidekiq. Índice OCI
`sha256:df1775bac57e1aaa0e7db8d24259462d449a10f80a1b210cb190a0ddf1c5099b`, manifesto
amd64 `sha256:4a48a5b2e93f344890b6576a7c28245d544368b31a0c484c6b1ca2ea6a31954b`.
A fumaça confirmou versão beta.26, prontidão, página de login e cadastro anônimo fechado
em v1 e v2. Um processo Sidekiq foi registrado no Redis e os 279 assets referidos pelas
272 entradas do manifesto Vite existem. O build e a imagem foram produzidos localmente. A CI remota continua
sem execução para esta branch.

O Playwright executou `tests/e2e/api/secretary-flow.spec.ts` nessa imagem oficial usando
um banco e uma conta de laboratório, com uma simulação de confirmação de Pix. O fluxo
completo de contato, negociação, proposta, aceite, criação da cobrança e lançamento
financeiro passou. A verificação no banco restaurado encontrou 283 migrações aplicadas
e zero pendências. Nenhum PSP foi chamado.

A suíte Ruby executou 11.020 exemplos em quatro shards locais. A primeira passagem
registrou 200 falhas e 147 pendências com auto-build de Vite sem executável disponível
no contêiner de teste e sem chaves MFA da bancada. Foram reexecutados 815 exemplos,
incluindo todos os 347 IDs com falha ou pendência, com assets oficiais pré-compilados,
auto-build desligado e chaves fictícias para MFA. O reteste teve zero falhas e duas
pendências da edição Enterprise ausente. Pela união dos IDs, **11.018 exemplos passaram,
dois ficaram pendentes e zero falhas permaneceram**. Esse resultado combina a primeira
passagem com o reteste direcionado. A CI remota do PR ainda é obrigatória.

O Trivy verificou a configuração OCI `sha256:cc20f67aa61a4b1dc208c4e3db67489c3933efcf9ed823b2e11c4b403828dfb0`
da imagem canônica. Apontou zero altas ou críticas, zero achados em Alpine e Node.js e
os mesmos cinco achados do inventário Ruby. `bundle-audit` e `pnpm audit` passaram sem
achados no lockfile. A imagem efetivamente carrega JWT 2.10.4 e pdf-reader 2.18.0.

## Desempenho comparativo

As imagens beta.25 publicada e beta.26 de laboratório tiveram bancos clonados da mesma
restauração, Redis separados e execução no mesmo host. Medição HTTP de leitura com três
aquecimentos e 30 amostras por rota e versão. Os pedidos alternaram a ordem das imagens.
O tamanho abaixo corresponde ao corpo HTTP obtido e não à transferência comprimida.

| Rota | Beta.25 p50 / p95 / máx. | Beta.26 p50 / p95 / máx. | Bytes nas duas |
| --- | ---: | ---: | ---: |
| Prontidão | 38 / 79 / 165 ms | 41 / 103 / 167 ms | 161 |
| Contatos | 71 / 117 / 155 ms | 71 / 145 / 152 ms | 6.853 |
| Conversas | 149 / 233 / 234 ms | 155 / 221 / 222 ms | 66.081 |
| Funil, primeira página | 138 / 230 / 252 ms | 149 / 198 / 235 ms | 26.368 |

As medianas variaram de zero a 11 ms. As caudas de prontidão e contatos aumentaram
na amostra. O host estava executando builds e o ensaio não mede concorrência de produção,
tempo até interação nem capacidade do funil completo. A [avaliação anterior de desempenho](auditoria-prontidao-comercial/DESEMPENHO.md)
mantém a lacuna em funis maiores. A leitura da VPS encontrou web, Postgres e Redis saudáveis,
Sidekiq em execução, zero reinícios nas tasks consultadas, 200,95 GB livres no filesystem
do Docker e zero itens enfileirados, em retry ou mortos no instante observado.

No Postgres 16 restaurado, o plano simplificado da lista do funil usou varredura de
6.569 negociações e ordenação top-N para 25 registros do tenant de maior volume,
com 1,23 ms de execução. A contagem de 5.000 linhas usou o índice existente e levou
0,598 ms, sem leitura do heap. O código da página pré-carrega relacionamentos e calcula
os dados dos cartões em lote. O ensaio não indicou necessidade imediata de um índice
extra para o volume representado.

## Homologação externa e riscos residuais

- **SMTP.** DNS autoritativo pelo Hola.cv; nenhuma evidência dos registros MX, SPF ou DMARC
  consultados. A VPS negociou TLS 1.3 em `smtp-relay.brevo.com:465` e verificou o nome e a
  cadeia do certificado. Isso confirma transporte até o relay. A conta, credencial, domínio
  remetente, autenticação e entrega controlada ainda dependem do operador. Manter cadastro
  público fechado. [Procedimento SMTP](auditoria-prontidao-comercial/ACESSO_E_SMTP_BETA_26.md)
- **Pix e retenção.** Rails e Sidekiq em produção continuam roteados pelo ingress genérico.
  As contagens anteriores dos arquivos correntes e o novo teste local não comprovam
  ausência histórica em cópias externas. O Vector usa uma fonte Docker sem exclusão explícita
  do EIXO. A configuração lida tem remapeamento, roteamento e destinos HTTP, sem rota explícita
  para o EIXO, destino direto para a fonte Docker ou entrada de eventos sem correspondência
  identificada. Falta prova ponta a ponta com o operador dos destinos e a política de retenção.
  Aplicação no ingress,
  reemissão, rotação e cifra seguem operações distintas.
- **Ruby.** O inventário encontra as cópias padrão da distribuição. O bundle seleciona
  JSON 2.21.2 e RDoc 8.2.0. O aviso de RDoc trata o servidor de documentação `ri` no Windows;
  a imagem roda Linux e não inicia esse serviço. O aviso de JSON trata objetos de grande
  tamanho em leitura por fluxo. Psych 5.2.2 permanece no inventário. Os pontos YAML revisados
  leem arquivos locais de configuração ou tipos persistidos; a revisão não demonstrou um
  ponto de entrada YAML público. Esses três avisos seguem em revisão de dependência, sem
  supressão e sem aceite formal de risco.
- **Análise estática.** Brakeman 8.1.1 apontou 21 alertas, com 8 de confiança alta,
  9 média e 4 baixa. Confiança descreve o detector. A revisão de código confirmou que os
  despachos de métrica/grupo têm listas autorizadas, as alterações de perfil usam o usuário
  autenticado e suas associações, a execução do sandbox chama o pipeline Ruby, o cálculo
  de lock IMAP recebe inteiros e o widget interpola URL de configuração e token gerado no
  servidor. Restam revisão e evidência adicional para o restante, inclusive filtros
  dinâmicos, superfícies de renderização e parâmetros de criação de conversas. Nenhum
  alerta foi suprimido.
- **Portabilidade.** Os exports correntes usam CSV com proteção de fórmulas e UTF-8, histórico
  em JSONL e PDF onde o documento oferece esse formato. XLSX como exportação nativa completa
  e a portabilidade integral da edição hospedada continuam sem aceite. O backup de uma
  instalação inteira tem finalidade diferente de um export limitado a um tenant.
  No arquivo de teste do protótipo, dez registros estruturados foram verificados e
  nenhum continha os campos de credencial da lista de verificação. Isso não cobre
  segredos inseridos em campos livres ou documentos pelos próprios usuários.
- **Integrações e IA.** A nota de integração permanece limitada por serviços reais.
  O conjunto simulado exercitou limites e falhas do provedor no escopo dos specs,
  sem autorização para enviar mensagens reais, abrir o cadastro ou ativar automação.

## Comparação comercial

| Dimensão | Peso | Beta.26 anterior | Avaliação desta rodada |
| --- | ---: | ---: | ---: |
| Qualidade funcional | 20% | 7,0 | 7,0 |
| Segurança e privacidade | 15% | 6,0 | 6,25 |
| UX/UI | 15% | 6,75 | 6,75 |
| Confiabilidade financeira | 15% | 8,0 | 8,0 |
| Onboarding | 10% | 4,5 | 4,5 |
| Desempenho | 10% | 6,0 | 6,0 |
| Integrações | 5% | 4,0 | 4,0 |
| Documentação e suporte | 5% | 6,5 | 6,75 |
| Apresentação comercial | 5% | 5,0 | 5,0 |
| Total ponderado | 100% | 6,3375/10 | **6,3875/10** |

A avaliação desta rodada é provisória e conserva os pesos. A diferença vem da verificação
da fronteira entre tenants, do HTTPS com proteção de cookie e da recuperação com integridade,
tempos e comandos reproduzíveis. Há evidências herdadas e ações sem reexecução, identificadas
na [matriz comparativa](auditoria-prontidao-comercial/MATRIZ_PRONTIDAO_9_10.csv). A meta 9/10
segue pendente. O piloto continua sem aceite enquanto houver bloqueadores de segurança,
isolamento, recuperação, e-mail e CI.

## Publicação e decisões do operador

O [plano de publicação e rollback](auditoria-prontidao-comercial/ENCERRAMENTO_BETA_26.md)
permanece a sequência operacional. Na etapa editorial da beta.25, criar somente o pré-release
da tag existente após conferir commit, digest e /api. Usar o sincronizador canônico para
README e site, com conferência da política compatível com a cifra efetiva. A beta.26 aguarda
o envio, CI do SHA, aceite do relay, validação de ingress e janela
autorizada. Separar qualquer rotação ou ativação de cifra das duas publicações.

O rastreamento do corte usa GitHub Issues e Pull Requests. A janela depende dos gates
críticos e da confirmação de acesso ao relay e à caixa de homologação.

O pré-voo de publicação conferiu a beta.25 pelo /api, a tag anotada e a presença do
changelog e das notas na main. A mesma verificação recusou a revisão da beta.26 como
origem da tag beta.25. Nenhuma release, execução remota ou mudança no site foi disparada.

Evidências locais da rodada em `%TEMP%/eixo-9-20261228/`. A continuidade segue na
[issue #73](https://github.com/torresguilherme/eixo/issues/73) e no
[PR #74](https://github.com/torresguilherme/eixo/pull/74).

## Continuidade autorizada

**Nota provisória de 6,4375/10.** Os pesos originais foram mantidos. Segurança e privacidade
passa de 6,25 para 6,50 pela proteção Pix verificada na hospedagem. Apresentação comercial
passa de 5,00 para 5,25 pela sincronização pública. As outras sete dimensões conservam
a nota anterior. Os dois ganhos adicionam 0,0500 ao total. Na comparação anterior, o mesmo
delta veio de segurança (+0,25 × 15%) e documentação (+0,25 × 5%).

A [matriz de 170 ações](auditoria-prontidao-comercial/MATRIZ_PRONTIDAO_9_10.csv) fica com
41 aprovadas, 116 aprovadas com ressalvas, 12 bloqueadas externamente e uma não aplicável.
As duas reprovações da divulgação viraram aprovações. Parte das 116 ressalvas exige aceites
em ambientes externos, inclusive integrações, notificações e recuperação.

- **Qualidade funcional (20%), segurança, UX e financeiro (15% cada).** Cobrem 65% da nota.
  O teste focal de fronteira passou 12 exemplos, incluindo invalidação em Redis e limpeza de
  notificações pela fila com o mesmo usuário em duas contas. O ensaio distribuído de carga,
  a cobertura por perfil e a homologação das integrações reais continuam pendentes.
- **Onboarding (10%) e integrações (5%).** O Postfix encontrado na VPS aceita relaying de
  clientes locais e não tem smarthost configurado. O TLS da VPS até o Brevo foi validado
  com SNI, verificação de hostname e certificado. Faltam conta, credencial, DNS do remetente,
  caixa controlada, entrega, cabeçalhos e retentativas. Esses itens antecedem o aceite de cadastro.
- **Recuperação.** O backup de banco, storage e configuração passou nos três checksums.
  O PostgreSQL foi restaurado em contêiner sem rede na VPS. Os seis objetos locais do banco
  restaurado correspondiam ao tamanho e ao checksum do arquivo de anexos. A janela de corte
  ainda requer novo backup com escritas coordenadas, leitura de anexo pelo aplicativo e
  aceitação de RPO e RTO.
- **Divulgação.** A pré-release da beta.25 usa a tag existente, com SHA
  `b0744f152f9f64fba565c04aed9ea53f6ad0f44c`. O encerramento sincronizou README e site
  e conferiu 85 links. A correção adicional da política segue no PR #75.

### Pix na hospedagem

O backup protegido verificou o SHA-256 das especificações dos serviços Traefik e Rails e da
versão do proxy. O Swarm recebeu a rota `eixo_pix` sem access log e tracing, com HTTPS,
compressão e HSTS. A beta.25 recebeu temporariamente o inicializador homologado como um
Docker Config de leitura, com atualização start-first. O aplicativo continuou na mesma imagem.

A fumaça retornou 404 para o link Pix, 404 para callback e 401 para Bacen fictícios. HTTP
redirecionou com 301 e o controle HTTPS de `/api` retornou 200 e apareceu no access log.
Houve três linhas mascaradas no Rails e zero ocorrências literais nos logs de acesso e erro
do Traefik, Rails, Sidekiq e Vector, na janela do teste.

O inventário encontrou 38 arquivos históricos comprimidos de erro no contêiner Traefik.
A leitura agregada de 11.351.192 linhas entre arquivos atuais e comprimidos não encontrou
segmentos com os formatos pesquisados. A amostra não cobre tasks removidas e cópias externas.
Rails e Sidekiq usam `json-file` com 3 arquivos de 10 MB. O Vector consome logs Docker e
encaminha as rotas nomeadas do Supabase para serviços internos; nenhuma regra encaminha o EIXO.
O serviço Analytics está em zero réplicas. A retenção histórica fora desse escopo segue pendente.

Em rollback do filtro temporário, preserve os rótulos Pix e restaure a especificação anterior
do Rails a partir do backup protegido. A reversão imediata da atualização do Docker Config
usa `docker service update --rollback eixoapp_eixo-rails` enquanto a alteração for a última
do serviço. Antes de retirar a proteção de log, avalie a suspensão dos caminhos Pix e a
retenção de callbacks pelo PSP. Depois do rollback, confira `/health`, `/api`, HSTS e os
marcadores fictícios. Para a beta.26, remova a montagem temporária quando a imagem com filtro
nativo estiver pronta e mantenha os rótulos do ingress.

### Revisão dos avisos de segurança

| Alertas Brakeman | Quantidade | Parecer de revisão |
| --- | ---: | --- |
| Despacho de relatórios | 2 | A lista de métricas e agrupamentos delimita o despacho. |
| Alterações de perfil | 4 | O usuário vem da sessão. Preferências de conta consultam a associação do próprio usuário. |
| Recursos da API de plataforma | 2 | Agentes e associações passam pelas permissões da aplicação de plataforma. Revisar também o encaminhamento de URLs de avatar. |
| Filtros de contatos, conversas e empresas | 3 | As chaves e operadores passam por validação antes do SQL. A regressão de contatos verifica o escopo da conta com condições alternativas. |
| Parâmetros de agentes | 1 | A atualização separa lista de atributos do usuário e vínculo com a conta. |
| Criação de conversa | 2 | A conta, a caixa e o contato vêm da associação resolvida pelo controller. A entrada pública só admite atributos personalizados. A entrada autenticada valida equipe e responsável. |
| Consultas de busca | 2 | Os nomes de coluna são definidos no serviço. Datas seguem como parâmetros ligados à consulta. |
| SQL do filtro genérico e de IMAP | 2 | O filtro valida operadores e usa parâmetros. O lock IMAP usa valores inteiros. |
| Renderização do widget e plano | 2 | O widget combina a URL configurada na instalação e o token gerado no servidor. A página de plano passa a escapar as interpolações antes de renderizar a tradução com formatação. |
| Sandbox de IA | 1 | O chamado apontado executa o pipeline Ruby, com limites e configuração aplicados antes da execução. |

Os cinco achados de inventário permanecem registrados. RDoc refere-se ao servidor `ri`
no Windows, ausente do fluxo de execução Linux. O bundle resolve JSON 2.21.2 e RDoc 8.2.0,
embora outras versões permaneçam instaladas no Ruby. As três entradas de Psych exigem
revisão do runtime. Os usos encontrados de YAML carregam configuração local ou estruturas
persistidas. A leitura estática não substitui a varredura do digest final, a revisão de
configuração da instalação ou a homologação das integrações.
