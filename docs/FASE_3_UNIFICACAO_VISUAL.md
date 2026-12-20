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
