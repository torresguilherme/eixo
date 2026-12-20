# Fase 3 — Unificação visual

A branch local `feat/unificacao-visual-f3` parte do registro da publicação da
[beta.17](BETA_17_PUBLICACAO_CONTROLADA.md), commit `e947bd9c68`. A galeria usa
a aplicação CE com dados fictícios no ambiente Docker `eixo-f2-local`.

## F3.1 — Auditoria da interface

A referência principal é o Attio pela relação entre lista, seleção e
registro. Linear orienta a densidade e a hierarquia das ferramentas, Intercom
orienta a permanência do contexto no atendimento e Stripe orienta a leitura
de valores e estados financeiros. A identidade e a anatomia partem do
[DESIGN.md](../DESIGN.md).

| Elemento | Observação na beta.17 | Componente ou direção |
| --- | --- | --- |
| Tokens e temas | Fundo e texto já mudam em conjunto no shell. O fundo do menu de ordenação de Contatos depende de transparência e desfoque. | `n-surface-1`, `n-weak`, `n-slate-11/12`, `n-brand` e `n-brand-solid`. Usar cor semântica nos estados e superfície opaca em menus. |
| Tipografia, espaçamento e densidade | Contatos usa título maior com margem central e cartões altos. Propostas usa título de 16 px e linhas de aproximadamente 49 px. | Inter/InterDisplay e escala de 4 px. Alinhar módulos pelo eixo de entrada, auditar densidade de registros antes de compactar as linhas. |
| Cabeçalho de módulo | Busca, filtros e ações competem com o título em Contatos. No Chromium a 390 px o título e a ação de mensagem ficam cortados. | Extrair o cabeçalho usado por `ModulePageLayout` e reaproveitar em Contatos. |
| Cabeçalho de registro | A ficha usa `ContactsDetailsLayout`, a conversa tem cabeçalho contextual e os detalhes comerciais usam o cabeçalho do módulo. | Medir títulos longos, volta, ações e foco antes de alinhar ficha e detalhes comerciais. |
| Barra, botões e menus | Os módulos comerciais partilham Input, Select e Button, mas recompõem a busca e usam espaçamentos diferentes. Contatos usa outra composição e ícones sem nomes em parte dos controles. | Uma barra compacta, busca nomeada e foco visível, com as mesmas ações e permissões. |
| Tabelas e listas | Propostas, Pix e Financeiro usam tabelas locais com ações na linha. Contatos usa cartões expansíveis. O Financeiro trunca totais do resumo em 390 px. | Preservar o desenho semântico das tabelas e revisar navegação por teclado, divulgação das ações por toque e quebra dos valores. |
| Formulários | `Input`, `Select` e os diálogos existentes são reaproveitáveis. O seletor ainda tem tratamento de foco diferente do campo de busca. | Harmonizar foco, erro e desabilitado nos componentes existentes em uma passagem com regressão própria. |
| Abas e painéis | O painel da conversa e a ficha exibem contexto e histórico conforme largura e permissões. Os painéis preservam a negociação em foco. | Manter a montagem responsiva. Revisar raios, bordas e tipografia sem interferir nas leituras da ficha. |
| Vazio e carregamento | Módulos comerciais usam `EmptyStateLayout` e `Spinner`. Contatos usa `ContactEmptyState` e o atendimento tem estados contextuais. | Mapear vazio inicial, nenhum resultado e erro recuperável antes de rever as composições. |
| Indicadores de status | Situação da proposta, do Pix e do lançamento já usa texto com tokens semânticos. | Preservar estado por texto e cor, reservar a marca para ação, seleção e foco. |
| Navegação | A barra lateral em desktop vira controle flutuante em mobile. A lista e os painéis têm rolagens próprias. | Preservar rotas, navegação de retorno e posição de rolagem durante a unificação. |

A paleta mantém azul-marinho, laranja, areia, tinta e vermelho com os papéis
definidos no DESIGN. A primeira mudança usa as superfícies e o contraste do
tema existente. O peso visual fica com o título, a ação principal e os dados
de atendimento ou venda.

As capturas de referência ficam em `tmp/f3-evidencias/antes`. A matriz original
da Fase 2 continua em `tmp/fase2-worktree/tmp/f2-evidencias`.

## F3.2 — Cabeçalhos e ferramentas compartilhadas

O commit `703099ff1a` extrai `ModulePageHeader` de `ModulePageLayout` e
adota o mesmo cabeçalho em Contatos. Contatos mantém as duas ações existentes
e leva busca, filtro, ordenação e menu para a barra abaixo do título.
Propostas, Pix e Financeiro também usam `ModuleToolbar` e
`ModuleSearchField`. A busca reutiliza `Input`, com rótulo acessível e foco
de teclado. O menu de ordenação de Contatos usa uma superfície opaca. A
mudança fica no dashboard e reaproveita os fluxos existentes.

No primeiro comparativo a 320 px, a inspeção encontrou a ação de aplicar
filtros parcialmente fora da tela. No commit `fedb537a5f`, o painel de
Contatos passou a usar recuo de 16 px nessa largura. As ações agora
quebram linha e o teste confere que o botão completo está dentro da área
visível.

### Evidências

O Playwright com Chromium registrou 38 pares de capturas entre a beta.17
e a Fase 3. Nos quatro módulos alterados, as 24 combinações de 320, 390
e 1440 px em tema claro e escuro mantiveram o cabeçalho dentro da área
visível. As buscas mediram 32 px de altura e o contraste dos títulos ficou
entre 15,7:1 e 16,3:1. O roteiro conferiu foco por teclado, hover do botão
de filtro, carregamento em Propostas e o estado vazio após uma busca sem
resultados. A regressão de Contatos passou nos dois temas com o bundle
final. O Vite concluiu o build e o ESLint terminou sem erros, com os
avisos de internacionalização dos módulos e de execução condicional do
teste local. O resumo financeiro ainda trunca valores em telas estreitas,
e a navegação móvel fica próxima da paginação de Contatos.

### Retomar a validação local

- A linha de base usa `http://127.0.0.1:31628` e a Fase 3 usa
  `http://127.0.0.1:31629`. Os contêineres da Fase 3 são `eixo-f3-web`
  e `eixo-f3-loopback`. O banco `eixo_f3_visual` é uma cópia da base
  fictícia da Fase 2. O Redis usa o índice 12. O bundle local está em
  `public/vite-f3`, produzido no contêiner `eixo-f3-build-polish` sem rede.
- A galeria lado a lado está em `tmp/f3-evidencias/index.html`. O roteiro
  `tmp/f3-captura.cjs` aceita `antes 31628` ou `depois 31629`, com nome
  de módulo opcional para atualizar uma parte da matriz. O
  script `tmp/f3-galeria.py` atualiza o índice após as capturas.
  A regressão versionada fica em
  [module-controls.spec.ts](../tests/playwright/tests/e2e/ui/module-controls.spec.ts)
  e usa `F3_LOCAL_URL=http://127.0.0.1:31629`.

## F3.3 — Listas, ações de linha e paginação

O commit `dea65e6ae2` usa `RecordTable`, `RecordTableLink` e
`RecordTableActions` nas listas tabulares de Negociações, Propostas,
Pix e produtos do Catálogo. A tabela mantém os slots nativos de cabeçalho e
corpo. Cada módulo continua responsável por colunas, ordenação, estado e
permissões. O link de detalhe usa a rota existente. O grupo de ações
reaproveita `Button` e `ConfirmButton`, aparece em repouso e mantém foco
e área de toque. O rodapé reaproveita `PaginationFooter` com nomes nas ações
e quebra de linha. Contatos e Empresas reservam espaço abaixo do rodapé
para a navegação flutuante.

Em Contatos, a seleção ficou disponível com teclado e toque e o formulário
recolhido sai da ordem de foco. Empresas usa os mesmos cabeçalho, busca e
barra de ferramentas da F3.2. A criação ficou acessível no cabeçalho e a
abertura do registro na lista usa um botão nativo. As telas de categorias e
fornecedores do Catálogo foram inspecionadas e ficaram para a próxima
passagem, junto das tabelas auxiliares de Propostas e Financeiro.

## F3.4 — Valores financeiros

O commit `7c1d5704c2` reordena o resumo em linhas abaixo de `lg` e mostra
os desdobramentos de receita, despesa e saldo sem elipse. A tabela usa a
mesma região rolável das demais listas. O vencimento acompanha a descrição
em telas estreitas. O formatador existente continua a produzir BRL e as
outras moedas da conta em português brasileiro.

A amostra local adiciona um recebimento de R$ 0,01, um lançamento de
R$ 0,00 e uma despesa prevista de R$ 9.876.543.210,98. O saldo negativo é
resultado do resumo da aplicação, com os cálculos e as regras da beta.17.
Os registros pertencem ao banco fictício `eixo_f3_visual`.
No ajuste `dbb2bbdd4d`, a tabela ganhou espaço de leitura no celular.
Valor fica ao lado da descrição, situação e tipo aparecem juntos do
vencimento, e as ações permanecem acessíveis na rolagem horizontal.

## F3.5 — Registros, atendimento e formulários

O commit `44df27bf4a` ajusta cabeçalhos da ficha de Contatos, ficha de
Empresas e detalhe de Negociações. As ações podem quebrar linha e títulos
longos ganham espaço. Os detalhes de Propostas e Pix continuam usando
`ModulePageLayout`. O cabeçalho da conversa passou a usar altura conforme
o conteúdo. Mensagens, compositor, abas e contexto comercial permanecem
nos componentes existentes. O seletor compartilhado usa o mesmo token de
foco dos campos e alinhamento lógico para os dois sentidos do texto.

### Retomar este recorte

- Use `http://127.0.0.1:31629` no ambiente local da Fase 3. O roteiro
  `tmp/f3-listas.cjs` registra as comparações em `tmp/f3-listas`. O
  argumento `depois` pode ser seguido pelos módulos a atualizar.
- Os fixtures complementares estão em `tmp/f3-list-fixture.rb` e
  `tmp/f3-list-user.rb`. Eles validam o banco antes de gravar e criam
  dados comerciais fictícios e uma operadora para a regressão. A suíte
  [record-lists.spec.ts](../tests/playwright/tests/e2e/ui/record-lists.spec.ts)
  usa `F3_LOCAL_URL=http://127.0.0.1:31629` e autentica uma vez por worker.
- O Chromium restringe as requisições ao próprio loopback. A galeria
  `tmp/f3-listas/index.html` é gerada por
  `tmp/f3-listas-galeria.py`. A galeria dos 38 pares anteriores continua em
  `tmp/f3-evidencias/index.html`.

### Validação deste recorte

- O Chromium registrou 132 pares, com 11 superfícies em 320, 390, 768,
  1024, 1440 e 1920 px, nos dois temas. Nenhuma amostra excedeu a largura
  do documento. A rolagem horizontal das tabelas largas ficou dentro
  da região. A primeira linha a 1440 px passou de 49 para 41 px em
  Propostas, Pix, Financeiro e Catálogo. Em Negociações, passou de 65
  para 49 px, com a etapa e a data legíveis.
  Na captura financeira a 320 px, a estimativa de contraste por cor
  amostrada ficou entre 4,52:1 e 10,02:1 para receita e saldo negativo.
- As cinco regressões passaram no bundle final. Elas conferem valores
  monetários, navegação por teclado, seleção de contato, abertura do
  formulário Pix por toque e acesso ao compositor e contexto comercial.
  Foram registradas também ordenação, busca vazia, carregamento e falha
  simulada. A falha de listagem em Propostas ainda usa um aviso temporário
  junto do estado vazio. O tratamento persistente de erro fica pendente.
- O build de produção passou e o ESLint terminou sem erros. O arquivo
  principal do dashboard passou de 1.251,06 para 1.251,37 kB em gzip,
  com 0,31 kB de diferença. A validação usa a aplicação CE local.

O próximo recorte é aplicar a densidade e as ações acessíveis nas listas de
categorias e fornecedores do Catálogo. Depois, comparar os detalhes de
Propostas e Pix com as fichas já ajustadas e revisar a relação entre
compositor, lista de conversas e painel comercial em 768 e 1024 px.

## F3.6 — Fechamento da candidata beta.18

A retomada reaproveitou os 132 comparativos de listas e registros e as
capturas preliminares de `tmp/beta18-evidencias/antes`. A aplicação e os
fixtures continuaram no ambiente CE local, com banco `eixo_f3_visual`,
Redis 12 e interface em `http://127.0.0.1:31629`.

- Categorias e Fornecedores adotam `RecordTable`, pesquisa local e ações
  acessíveis. Os formulários exibem validação conforme o uso do campo.
- As fichas de Propostas e Pix agrupam estado, valores, vínculos e
  compartilhamento. A ficha de Produto reaproveita o padrão de tabela
  nas informações auxiliares.
- `ListLoadError` mostra falha recuperável com nova tentativa e trata
  HTTP 403 como falta de permissão. `useListLoad` cancela requisições de
  buscas substituídas. O utilitário de API preserva o tipo e a mensagem
  de erro esperados pelos consumidores e guarda a origem em `cause`.
- O campo compartilhado preserva as descrições recebidas do formulário
  e associa a mensagem própria enquanto ela estiver renderizada.
- A navegação móvel ganhou nome acessível e estado expandido no botão.
  Os links da barra fechada saem da ordem de foco. A revisão de Início,
  Configurações e Central aproveitou as telas existentes.

### Homologação local

- O build de produção do Vite passou em contêiner sem rede em 2 min 20 s.
  O bundle do dashboard foi `dashboard-BA8Xctjt.js`, com 1.253,74 kB
  em gzip. O Vite ainda informa chunks acima do limite recomendado.
  O hook do commit ajustou a ordem de um atributo e quebras de linha
  em dois templates depois da homologação do bundle.
- O ESLint registrou 0 erros e 33 avisos no recorte do dashboard e 0 erros
  e 20 avisos nos três roteiros Playwright. O Vitest passou em 77 testes
  de 8 arquivos, incluindo o campo compartilhado, o cancelamento de
  buscas, consumidores do utilitário de erro e o store de Negociações.
  O Vitest foi executado no Docker por causa da resolução de caminhos em
  `node_modules` no worktree Windows.
- As oito regressões de registros passaram no Chromium. Exercitaram
  busca e validação no Catálogo, estados e recuperação de Propostas,
  seleção de contato e compositor, edição de Pix por toque, valores
  financeiros e navegação móvel por teclado. As duas regressões de
  Contatos a 320 px também passaram nos temas claro e escuro.
- A jornada integrada com dados fictícios passou da conversa e
  negociação à proposta aceita, aos dois Pix simulados e ao lançamento
  no Financeiro. O resultado incluiu 27 capturas das conversas, fichas e
  registros e a contagem das chamadas de histórico, em
  `tmp/beta18-commercial-final-results/`.
- A [galeria local](../tmp/beta18-evidencias/index.html) reúne 192 capturas
  de 16 superfícies em 320, 390, 768, 1024, 1440 e 1920 px, nos dois temas.
  Nenhuma combinação apresentou rolagem horizontal no documento. A
  galeria inclui Configurações, Central, Início, Catálogo, detalhes
  comerciais e os estados simulados de falha e falta de permissão.
- O ambiente validado foi CE com Chromium local. A homologação não
  incluiu dispositivos físicos, leitores de tela ou pagamentos reais.
  A Central foi revisada com a conta fictícia pausada. Os logs da
  candidata estão em `tmp/beta18-build.log`,
  `tmp/beta18-eslint.log`, `tmp/beta18-eslint-playwright.log`,
  `tmp/beta18-vitest-docker.log`, `tmp/beta18-regressoes-final.log`,
  `tmp/beta18-contatos-final.log` e `tmp/beta18-commercial-final.log`.

### Plano da Fase 4

1. Após autorização para publicar a beta.18, registrar a linha de base
   homologada e colher retorno sobre as tarefas mais frequentes em
   atendimento, vendas e recebimento.
2. Priorizar dificuldades reproduzíveis de navegação, acessibilidade ou
   tempo de resposta. Definir para cada item a rota, o perfil, o cenário
   de teste e o critério de aceite.
3. Validar os ajustes priorizados com os mesmos fixtures e usar testes
   em dispositivos reais e tecnologias assistivas nos fluxos afetados.
   A Fase 4 começa com esse recorte aprovado.
