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
