# Fase 4 — produtividade comercial

## Retomada em 20/12/2026

A VPS está na [beta.18](https://github.com/torresguilherme/eixo/releases/tag/v0.8.0-beta.18),
revisão `4a63458bb1e60dac454cdce2a900d13a5ab3d536`. O primeiro corte
voltou à beta.17 após uma falha de `docker top`. A retomada confirmou
o backup, o retorno por imagem, a instalação pelo digest amd64,
a saúde HTTPS e a pausa da IA. Consulte o
[registro operacional](BETA_18_PUBLICACAO_CONTROLADA.md).

- Branch local `feat/produtividade-comercial-f4`, worktree
  `tmp/fase4-worktree`, criado sobre a tag `v0.8.0-beta.18`.
  Último commit de implementação `d44ceafd80`. O worktree principal
  conserva as duas alterações anteriores de documentação da beta.16.
- Subfase em andamento F4.2. A sessão anterior deixou o inventário
  em `../fase3-worktree/tmp/f4-inventario.md` e a linha de base em
  `../fase3-worktree/tmp/f4-baseline`, com duas capturas e as rotas consultadas.
- A F4.1 foi concluída em `29e01066a7`. A implementação reaproveita
  a Jumpbar, os tokens de `DESIGN.md`
  e os endpoints dos módulos. Empresas mostram o domínio, produtos
  mostram o SKU e cobranças Pix mostram o contato e o valor. A busca
  mantém debounce, cancela a consulta substituída e informa falhas
  parciais enquanto exibe os outros resultados. O dashboard agora monta
  a paleta na mesma renderização que disponibiliza o botão da barra
  lateral, corrigindo a janela em que o primeiro clique podia se perder.
  O bundle inicial ganhou cerca de 10,2 kB em gzip e deixou de buscar
  o arquivo separado da paleta, que tinha 11,7 kB em gzip.
- Laboratório CE com containers `eixo-f2-pg` e `eixo-f2-redis` na
  rede interna `eixo-f2-local`. Banco fictício `eixo_f4_visual`
  clonado de `eixo_f3_visual` e Redis 13. O par
  `eixo-f4-web-assignment` / `eixo-f4-loopback-assignment` serve o
  bundle da visão sem responsável em `http://127.0.0.1:31631`. O par
  `eixo-f4-web-sort` / `eixo-f4-loopback-sort` serve o bundle de
  ordenação em `http://127.0.0.1:31632`. O par final,
  `eixo-f4-web-ready` / `eixo-f4-loopback-ready`, usa 31633.
  A primeira execução foi em 31630. Testes Rails usam `eixo_f4_spec`
  e Redis 14.
- Chromium passou em 1440 px claro e 390 px escuro, com abertura da busca,
  seleção por Enter, isolamento, cancelamento e falha parcial simulada
  seguida de recuperação. A validação do bundle final também passou com
  o primeiro clique após o login. A visão de negócios sem responsável passou
  em 1440 px escuro. Evidências em `tmp/f4-search-evidencias` e
  `tmp/f4-search-assignment-playwright.log`.
- ESLint passou com quatro avisos existentes e 152 testes Vitest passaram
  no recorte da busca e da visão sem responsável. As specs de empresas,
  catálogo e Pix passaram com 75 exemplos antes do ajuste de preload.
  A rechecagem de empresas com preload passou com 29 exemplos.
  O recorte de ordenação passou com 21 testes Vitest e 71 exemplos RSpec
  de negociações e do modelo, com RuboCop sem infrações.
  O dashboard passou com 14 testes Vitest adicionais.
- A cópia nova usa o catálogo fonte em inglês. O aviso de falha parcial
  e as opções de ordenação aparecem em inglês nas traduções que ainda
  não têm essas chaves.

O limite de produtos foi medido em tabela temporária com 100 mil
linhas, 25 mil na conta consultada. A busca comum retornou seis produtos
em cerca de 0,085 ms com índice por conta e nome. A busca rara por SKU
examinou as linhas da conta em cerca de 51 ms. O plano está em
`tmp/f4-catalog-query-plan.log`.

A F4.2 tem a visão sem responsável e a ordenação por data na lista.
O filtro `assignment=unassigned` e as ordens `sort=newest` e
`sort=oldest` atuam no servidor antes da paginação. A ordenação fica
registrada quando a pessoa salva uma visão. O Chromium confirmou a
reaplicação após recarregar a página e a apresentação em 1440 e 390 px.
Visualizações antigas que
não têm ordenação usam a ordem padrão. No plano com 25 mil negócios
da conta consultada, o filtro sem responsável aproveitou o índice de
conta e responsável, e a ordenação por data aproveitou o de conta e
data de criação. O log está em `tmp/f4-deals-query-plan.log`.

## Comandos de retomada

No worktree `tmp/fase4-worktree`, reabrir os containers existentes e
executar o roteiro Chromium após o HTTP de saúde responder.

```powershell
docker start eixo-f2-pg eixo-f2-redis
docker start eixo-f4-web-ready eixo-f4-loopback-ready
curl.exe -fsS http://127.0.0.1:31633/health
$env:EIXO_F4_URL = 'http://127.0.0.1:31633'
$env:EIXO_F4_ASSIGNMENT = '1'
$env:EIXO_F4_SORT = '1'
$env:EIXO_F4_CHECK_COLD_START = '1'
node tmp/f4-search-playwright.cjs
```

O fixture fictício fica em `tmp/f4-search-fixture.rb`. O roteiro bloqueia
URLs externas e captura as telas em `tmp/f4-search-evidencias`.
As imagens locais de build reaproveitam `eixo-f4-local:baseline` e os
volumes `p13-node_modules` e `claudetest-gems`. Logs da ordenação em
`tmp/f4-sort-build-final.log`, `tmp/f4-sort-eslint-vitest.log`,
`tmp/f4-sort-rspec-rubocop-final.log` e `tmp/f4-sort-playwright.log`.
O ajuste da inicialização tem logs em `tmp/f4-dashboard-vitest.log`,
`tmp/f4-build-ready.log` e `tmp/f4-ready-playwright.log`.

## F4.2 — persistência de visualizações

- Backend em `e576d64091`. Os arquivos da unidade estão em
  `git show --stat e576d64091`. A API de filtros personalizados usa
  Conta + usuário para visões pessoais, permite ler visões compartilhadas
  na mesma conta e restringe edição e remoção ao autor. As consultas das
  listas continuam aplicando as permissões dos respectivos módulos.
- As migrações `20261221021945` e `20261221022034` adicionam
  visibilidade, controle de versão e índice concorrente. Os segmentos
  existentes começam pessoais. As visões de negócios passam a guardar
  filtros e ordenação no servidor e aceitam chaves de colunas para a F4.4.
- No banco fictício `eixo_f42_spec`, 23 exemplos RSpec passaram, incluindo
  os filtros anteriores, duas contas, dois usuários, concorrência por
  versão e visibilidade restrita dos negócios. RuboCop passou em sete
  arquivos. O hook local do Windows não encontrou o Bundler. As
  verificações Ruby foram executadas no container com Ruby 3.4.13.
- Prática de recuperação de deploy: reverter o código com as colunas e
  o índice aditivos preserva os segmentos legados e as novas visões.
  Remover as colunas enquanto houver visões novas perderia a visibilidade
  e a versão gravadas. Validar aplicação e reversão de estrutura em clone.

## F4.2 — interface e validação

- Interface em `41c5d76483`. O resumo de arquivos está em
  `git show --stat 41c5d76483`. Contatos reaproveita os segmentos e
  Negociações mantém os atalhos da beta.18. Os dois módulos salvam,
  aplicam, editam, duplicam e removem visualizações no escopo autorizado.
  A cópia usa escopo pessoal por padrão. A recuperação de visões de
  negócios sem conta explícita exige escolher a visão no contexto da
  conta de destino e preserva a entrada legada.
- Foi corrigida a cópia em português da ordenação de Negociações e da
  falha parcial da busca. As novas chaves usam o catálogo fonte.
- Vite completou o build local. Vitest passou em 47 testes. Chromium
  passou nos cenários de recuperação, compartilhamento, escopo,
  remoção e leitura de segmentos por segundo usuário. Foram verificadas
  capturas em tela grande clara e a 390 px no tema escuro. Roteiro em
  `tests/playwright/tests/e2e/ui/crm-saved-views.spec.ts` e evidências
  locais em `tmp/f42-playwright*`. O ambiente usa
  `http://127.0.0.1:31634`, clone `eixo_f42_visual` e
  `tests/playwright/fixtures/crm_saved_views.rb`.
- As duas migrações foram aplicadas, revertidas e reaplicadas no clone
  antes de criar novas visões. Em uma tabela temporária com 100 mil
  configurações e 25 mil na conta consultada, a consulta retornou 32
  linhas em 0,149 ms e usou os dois ramos do índice de visibilidade.
  Logs em `tmp/f42-migrations.log` e `tmp/f42-visibility-query-plan.log`.

## F4.3 — campos em Negociações

- Implementação em `4977a8ea82`, com arquivos em
  `git show --stat 4977a8ea82`. Configurações → Atributos personalizados
  ganhou a aba Negociação. A ficha reaproveita os editores para texto,
  número, data, lista, seleção múltipla, booleano e URL. Alterações
  individuais são mescladas sob bloqueio da negociação. A remoção de
  definições e opções preserva os dados existentes.
- A lista filtra por campo e valor antes da paginação e pode guardar o
  filtro em uma visualização, usando o ID da definição. Se o campo for
  removido, o filtro informa erro e pode ser limpo na lista.
- Sem migrações novas. O código usa a definição existente e os valores
  JSONB de cada negociação. Passaram 96 exemplos RSpec, RuboCop em nove
  arquivos, Vitest nas suítes do formulário, atributos e store, e o
  build Vite em laboratório. O Chromium confirmou os dois cenários de
  visualizações da F4.2 no bundle da F4.3. A verificação do filtro
  na interface continua no roteiro Chromium.

## F4.3 — campos em Empresas e Contatos

- Implementação em `00732daf92`. A seleção múltipla usa as mesmas
  definições e os mesmos editores em Contatos, no painel de atendimento
  e em Empresas. O filtro de Contatos também vale no segmento e na
  exportação. Empresas combina pesquisa, ordenação e filtro por
  campo. Contatos preserva os formatos legados aceitos pelo widget.
  Campos exclusivos do CRM e seleções múltiplas ficam fora das opções
  de pré-atendimento do widget.
- Passaram 114 exemplos RSpec e 105 testes Vitest no recorte integrado.
  Os casos incluem definições de outra conta, preservação de valores e
  filtros de exportação. RuboCop passou nos arquivos modificados após
  ajuste de tamanho no controlador. O Chromium confirmou gravação,
  reload e filtro na ficha de Negociações. Logs em
  `tmp/f43-crm-*.log` e `tmp/f43-playwright-deal-recheck.log`.
  Ainda falta a homologação Chromium dos campos em Empresas e Contatos.
- O plano sintético do filtro de seleção usa o índice por conta e data.
  Em 100 mil linhas, com 25 mil na conta, a primeira página de 25
  resultados levou 1,016 ms e o total levou 22,073 ms. Evidência em
  `tmp/f43-attribute-query-plan.log`.

## F4.4 — colunas nas listas comerciais

- Implementação em `200f644729`. Consultar `git show --stat 200f644729`
  para os arquivos da unidade. O seletor comum mostra, oculta, ordena
  e restaura colunas nas três listas. A identificação fica sempre na
  primeira coluna. As configurações usam IDs de definições e descartam
  referências indisponíveis ao renderizar. Contatos e Empresas usam
  a lista da beta.18 com as colunas padrão.
- As preferências da lista ficam no navegador, com chave por usuário,
  conta e módulo. As visões pessoais e compartilhadas persistem as
  colunas no servidor junto de filtros e ordenação. Empresas agora
  usa a mesma API de visualizações de Negociações e Contatos.
- Sem migrações novas. Passaram 30 exemplos RSpec, 48 testes Vitest,
  ESLint com avisos existentes, RuboCop e o build Vite. O roteiro
  Chromium integrado está em `tests/playwright/tests/e2e/ui/crm-saved-views.spec.ts`;
  o log final está em `tmp/f44-playwright-recheck.log`. Os quatro cenários
  passaram, incluindo colunas nas três listas e recuperação da busca
  global após falha simulada. O commit `904f507041` separa as ações
  de reordenação e restauração da confirmação do formulário e adiciona
  regressão no Vitest.

## Retomada da F4.5

Base recuperada em `6d20c2d367`. O diretório principal tinha duas alterações
locais de documentação, preservadas. A worktree da Fase 4 tinha nove arquivos
modificados fora do índice e quatro arquivos novos da edição em lote.

| Subfase | Estado na retomada | Evidência ou pendência |
| --- | --- | --- |
| F4.1 Busca global | Concluída e homologada | Chromium, Vitest e planos já registrados acima. |
| F4.2 Visualizações | Concluída e homologada | Migrações, escopo pessoal e compartilhado, recuperação legada e Chromium registrados acima. |
| F4.3 Campos personalizados | Implementada, aguardando validação | Falta concluir o cenário Chromium de Contatos e Empresas. |
| F4.4 Colunas | Concluída e homologada | Quatro cenários Chromium em `tmp/f44-playwright-recheck.log`. |
| F4.5 Edição em massa | Parcialmente implementada | Lote de Negociações recuperado. A confirmação atual de etiquetas em Contatos ocorre antes de o trabalho assíncrono terminar. |
| F4.6 Atalhos | Parcialmente implementada | A paleta já oferece navegação comercial. Faltam ações contextuais no CRM. |
| F4.7 Homologação integrada | Não iniciada | A candidata depende da validação das unidades finais. |

Laboratório reaberto no Docker Desktop com `eixo-f2-pg`, `eixo-f2-redis`,
`eixo-f42-dev` e `eixo-f42-loopback-http`. A aplicação do Chromium usa
o clone fictício `eixo_f42_visual` na porta local 31634. O RSpec usa
`eixo_f42_spec`. O container usa Ruby 3.4.13. As duas migrações de
visualizações já haviam sido exercitadas. A edição em lote reutiliza
a versão do registro e dispensa migração. Os logs recuperados
`tmp/f45-rspec-final.log` e `tmp/f45-vite-build.log` registram 49 exemplos
e um build bem-sucedido da sessão anterior.

Próxima ação exata: terminar a validação do lote de Negociações no
Chromium com `tests/playwright/tests/e2e/ui/crm-saved-views.spec.ts`,
incluindo os dois editores de campos que faltavam.

## F4.5 — backend e validação inicial

- Commit `777da52fac` com alterações de responsável, etapa aberta, data
  prevista e origem para até 25 negociações, com autorização e bloqueio
  por negociação. O servidor compara a versão lida na lista e retorna
  sucesso, revisão desatualizada, registro indisponível ou alteração inválida.
  A movimentação reaproveita o serviço que registra o histórico comercial.
- Contatos reaproveita etiquetas e regras de acesso da conta, com até 100
  contatos e 25 etiquetas por chamada. O resultado informa a gravação por
  contato, inclusive quando um registro da seleção já saiu da conta.
- 77 exemplos RSpec passaram, incluindo escopo por conta, propriedade da
  negociação, revisão desatualizada e compatibilidade do endpoint de lote
  existente. RuboCop em nove arquivos e 20 testes Vitest passaram. ESLint
  passou com três avisos existentes no cabeçalho de Contatos.
- Sem migrações nesta unidade. Logs em `tmp/f4-candidate-rspec.log`,
  `tmp/f4-candidate-rubocop.log` e `tmp/f4-candidate-vitest.log`.
- A primeira retomada do Chromium expôs caracteres inválidos em um
  bundle intermediário. Os catálogos foram corrigidos no código.
  A validação seguinte usa o bundle `vite-f4-candidate`.

Ação imediata: rodar os cenários da interface no Chromium no laboratório
31634, com a fixture `tests/playwright/fixtures/crm_saved_views.rb`.

## F4.5 e F4.6 — interface e atalhos

- A interface está em `b9aa87b3b2`. A seleção de Negociações vale para
  a página atual. O diálogo apresenta a falha de cada registro e a lista
  recarrega depois do lote. Contatos informa o resultado da gravação das
  etiquetas e abre os detalhes quando há falhas.
- Os atalhos contextuais reaproveitam a paleta, com ações para criar
  registros, salvar ou aplicar visualizações e configurar colunas.
  Os diálogos usam o título visível como nome acessível. A interface usa
  os catálogos em português brasileiro e inglês.
- Em uma tabela temporária de 100 mil negociações distribuídas entre quatro
  contas, os planos do agente e do administrador acessaram um ID pela
  chave primária e aplicaram os filtros de conta e responsável sobre essa
  linha. Cada plano levou menos de 0,1 ms no laboratório. A evidência
  está em `tmp/f45-bulk-query-plan.log`.

## F4.7 — candidata local 0.8.0-beta.19

- A versão está em `b2a9f074a0`. Durante a retomada, o overlay reaproveitado
  mostrou uma versão anterior do controlador de vínculos de conversas.
  A homologação final usa um export do commit inteiro em
  `/candidate-beta19` no container `eixo-f42-dev` e o bundle
  `public/vite-beta19`. O tar fonte com LF está em
  `tmp/f4-beta19-b2a9f074a0-lf.tar`.
- O build de produção terminou em 2m41s. O dashboard gerado tem
  1.274,41 kB em gzip. Vite ainda informa chunks acima de 500 kB.
  Logs em `tmp/f4-beta19-exact-build.log`.
- Passaram 114 exemplos RSpec, 20 testes Vitest e RuboCop em nove arquivos.
  ESLint em código do dashboard teve três avisos de chaves dinâmicas
  no cabeçalho de Contatos. Os checks estáticos reutilizaram os volumes
  de dependências em container temporário sem rede. Logs em
  `tmp/f4-beta19-exact-rspec.log` e `tmp/f4-beta19-exact-static.log`.
- O clone fictício usa `eixo_f42_visual`, Redis 13 e o proxy
  `eixo-f42-loopback-http` em `http://127.0.0.1:31634`. O PostgreSQL e o
  Redis estão em `eixo-f2-pg` e `eixo-f2-redis`. A revisão continua com
  as duas migrações de visualizações já exercitadas na F4.2. O estado
  aplicado no clone está em `tmp/f4-beta19-migrations-status.log`.

O servidor local usa o manifesto de produção gerado antes de iniciar.
No diretório da worktree, com os containers e o export já disponíveis:

```powershell
curl.exe -fsS http://127.0.0.1:31634/health
docker exec -w /candidate-beta19 -e VITE_RUBY_MODE=production -e VITE_RUBY_PUBLIC_OUTPUT_DIR=vite-beta19 eixo-f42-dev pnpm exec vite build --mode production
docker exec -w /candidate-beta19 -e RAILS_ENV=development -e POSTGRES_DATABASE=eixo_f42_visual -e REDIS_URL=redis://eixo-f2-redis:6379/13 eixo-f42-dev bundle exec rails runner tests/playwright/fixtures/crm_saved_views.rb
```

O roteiro `crm-saved-views.spec.ts` usa `F42_LOCAL_URL`, `F42_ACCOUNT_ID`,
`F42_OTHER_ACCOUNT_ID` e os IDs `F43_DEAL_ID`, `F43_CONTACT_ID` e
`F43_COMPANY_ID` retornados pela fixture. O roteiro comercial
`commercial-continuity.spec.ts` usa `F2_LOCAL_URL` e `F2_FIXTURE` com
uma conversa fictícia nova no mesmo clone. O preparo local dessa conversa
está em `tmp/f4-fresh-commercial-fixture.rb`.

## Homologação local concluída

| Subfase | Resultado |
| --- | --- |
| F4.1 Busca global | Concluída e homologada. O Chromium confirmou busca em Empresas e recuperação após falha parcial do Catálogo. |
| F4.2 Visualizações | Concluída e homologada. O Chromium confirmou legado, ordenação persistente, cópia pessoal, compartilhamento e escopo por conta. |
| F4.3 Campos personalizados | Concluída e homologada. O Chromium confirmou entrada e atualização de seleção múltipla em Contatos, Empresas e Negociações, além do filtro de Negociações. |
| F4.4 Colunas | Concluída e homologada. O Chromium confirmou as três listas e a independência entre preferências individuais e visões compartilhadas. |
| F4.5 Ações em massa | Concluída e homologada. Negociações tem edição por página e Contatos tem etiquetas em lote. A tentativa concorrente com a mesma revisão resultou em uma gravação e uma revisão desatualizada. |
| F4.6 Atalhos | Concluída e homologada. O Chromium confirmou abertura e saída do diálogo pelo teclado e a disponibilidade do comando apenas na lista. |
| F4.7 Candidata | Concluída e homologada no laboratório CE. A candidata 0.8.0-beta.19 está disponível localmente. |

Os nove cenários de CRM passaram no mesmo bundle. Sete ficaram no log
`tmp/f4-beta19-verified-playwright.log`. A rechecagem de dois cenários
ajustou a entrada no editor de Empresas e a navegação de lista para
ficha, com resultado em `tmp/f4-beta19-browser-recheck.log`. O lint dos
roteiros terminou com zero erros e 22 avisos sobre condições e execução
com fixtures, em `tmp/f4-beta19-playwright-eslint.log`.

A jornada comercial passou com uma conversa fictícia nova, reutilizando
o roteiro existente. O teste usa o ID público ao vincular a conversa e
o modo `F2_FOCUSED=1` cobre 390 e 1440 px nos temas claro e escuro.
O fluxo inclui proposta, dois Pix simulados, histórico e lançamento no
Financeiro. As 11 capturas e a contagem de requisições estão em
`tmp/f4-beta19-focused-commercial/` e o resultado em
`tmp/f4-beta19-focused-commercial.log`. O Chromium também registrou
as visões comerciais em desktop claro e mobile escuro em
`tmp/f4-beta19-verified-playwright/`.

O servidor local responde na porta 31634 e anuncia a versão 0.8.0-beta.19.
Para reabri-lo quando estiver parado, com o bundle já compilado:

```powershell
docker start eixo-f2-pg eixo-f2-redis eixo-f42-dev eixo-f42-loopback-http
docker exec -d -w /candidate-beta19 -e RAILS_ENV=development -e POSTGRES_DATABASE=eixo_f42_visual -e REDIS_URL=redis://eixo-f2-redis:6379/13 -e VITE_RUBY_MODE=production -e VITE_RUBY_AUTO_BUILD=false -e VITE_RUBY_PUBLIC_OUTPUT_DIR=vite-beta19 -e RAILS_SERVE_STATIC_FILES=true -e FRONTEND_URL=http://127.0.0.1:31634 -e DISABLE_MINI_PROFILER=1 -e LOG_LEVEL=warn eixo-f42-dev bundle exec rails server -b 0.0.0.0 -p 3000 -P /tmp/f4-beta19-browser.pid
curl.exe -fsS http://127.0.0.1:31634/app/login
```

A revisão da aplicação homologada é `b2a9f074a0`. Os ajustes posteriores
são de roteiro e registro. O hook do host Windows foi substituído
pelas verificações manuais no Docker porque o host não tem o Bundler.
A próxima ação autorizável é a revisão da candidata local. A publicação
depende de autorização explícita.

## Revisão da candidata em 22/12/2026

Retomada pelo Claude Code após a interrupção do Codex. A worktree estava
limpa em `c1e09dd169`. O diretório principal conserva as duas alterações
de documentação da beta.16, ainda sem commit. A entrada
`lint-staged automatic backup` no stash compartilhado foi preservada.

- As evidências conferem com o registro. O RSpec teve 114 exemplos sem
  falhas. O Playwright teve 7 + 2 cenários de CRM e a jornada comercial.
  O log `f4-beta19-exact-vitest.log` registra uma primeira tentativa sem
  `node_modules` ("Cannot find module"). A rodada válida, com 20 testes
  aprovados, está em `f4-beta19-exact-static.log`.
- Foi revisado o backend sensível: compartilhamento de visões, edição em
  lote de negociações e etiquetas de contatos. Não houve bloqueador.
  A visão compartilhada só é lida na mesma conta. Edição e remoção cabem
  apenas ao autor, e as listas continuam aplicando `visible_to` e as
  políticas do módulo. O lote respeita o escopo do agente, bloqueia a
  linha e compara a revisão. A etapa só pode mudar dentro do pipeline
  da própria negociação, porque o `MoveStageService` busca a etapa nesse
  pipeline. Uma etapa de outro pipeline volta como `unavailable`.
  O responsável segue a mesma validação de conta da edição individual.
- O Docker Desktop estava parado nesta retomada. Nenhum teste novo foi
  executado.
- Limitações reais: o Vite ainda avisa sobre chunks acima de 500 kB.
  Restam três avisos de ESLint, já existentes, no cabeçalho de Contatos.
  Faltam a validação em dispositivos físicos e a validação com
  tecnologias assistivas.

Estado: a Fase 4 está concluída e homologada no laboratório CE. A
candidata local 0.8.0-beta.19 tem a aplicação em `b2a9f074a0`.

Próxima ação exata: aguardar a autorização para push, merge e
publicação da beta.19, seguindo o roteiro de `BETA_18_PUBLICACAO_CONTROLADA.md`.
A Fase 5 não deve ser iniciada antes dessa autorização.

## Publicação da beta.19 (22/12/2026)

A beta.19 está em produção desde as 11h19 BRT. A revisão é `5bb0b02459`,
merge da branch no `main` com a tag `v0.8.0-beta.19`, e a imagem amd64 é
`sha256:d24b8306…`. O registro completo, com validação final, CI,
backup, corte, smoke e retorno, está em
[BETA_19_PUBLICACAO_CONTROLADA.md](BETA_19_PUBLICACAO_CONTROLADA.md).
Depois dela, o `main` recebeu a correção de teste `580bfe58ff`, em
`5a31119076`. A Fase 4 está encerrada. A continuidade segue em
[FASE_5_MATURIDADE_PRODUTO.md](FASE_5_MATURIDADE_PRODUTO.md).
