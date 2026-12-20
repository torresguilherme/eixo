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

O próximo recorte é alinhar tabelas e listas. Começar pelas ações de linha
em toque e teclado, pelo resumo financeiro truncado em telas estreitas e
pela densidade das linhas. Em Contatos, revisar a proximidade entre o
botão flutuante de navegação e a paginação em telas estreitas.
Depois avançar em cabeçalhos de registros, abas
e painéis de Contatos e Atendimento com a matriz da Fase 2 como referência
para preservar o contexto comercial.
