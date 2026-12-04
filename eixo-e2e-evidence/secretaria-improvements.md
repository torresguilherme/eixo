# EIXO — análise de melhorias para secretarias

Documento de apoio (não é código de produto). Reúne a revisão de bugs dos módulos
novos, o que foi corrigido nesta rodada e as melhorias de fluxo pensando em como
uma **secretaria** usaria o sistema no dia a dia.

Data: 2026-12-02 (rodada 1) / 2026-12-03 (rodada 2) · Branch: `feat/catalog-module`

---

## 1. Fluxo real de uma secretaria (o que ela faz o dia inteiro)

1. Chega uma mensagem no WhatsApp (Evolution) → cai na conversa.
2. A atendente identifica/atualiza o **contato** e, se for orçamento, cria/usa um
   **negócio (Deal)** no CRM.
3. Monta uma **proposta** (itens, desconto, validade) e envia o link pelo WhatsApp.
4. Cliente aceita; a secretaria cobra com **Pix** (QR/copia-e-cola ou link).
5. Registra o recebimento no **Financeiro** (conta/categoria) e dá baixa.
6. Consulta o **Catálogo**/estoque para saber o que pode vender.
7. Agenda retornos/visitas no **Calendário** e acompanha campanhas de **Rastreamento**.

O gargalo não é o cadastro — é **levar o contato até a cobrança e o recebimento
sem retrabalho e sem erro humano**.

---

## 2. Bugs corrigidos nesta rodada (com regressão)

### Pix / Financeiro
- **[corrigido]** Cobrança Pix com valor em branco gerava um QR **sem valor**
  (o pagador escolhia quanto pagar) e o registro aparecia como R$ 0,00.
  Agora o valor é obrigatório e **maior que zero** (modelo + formulário).
- **[corrigido]** `txid` em branco era `''` e colidia no índice único → 500 na
  segunda cobrança sem txid. Agora é normalizado para `NULL`.
- **[corrigido]** `paid_at` não era limpo ao sair de "pago"; agora reflete o status.
- **[corrigido]** Lançamento financeiro aceitava **categoria de tipo incompatível**
  (despesa com categoria de receita), corrompendo os totais. Agora há validação no
  modelo e o seletor só oferece categorias do tipo (ou "ambos").
- **[corrigido]** Moeda da conta financeira não era normalizada (`brl` → 422).
- **[corrigido]** `expires_at` do Pix (input `datetime-local`) era lido como UTC e
  exibia/prazo deslocados; agora vai como instante ISO.
- **[corrigido]** Cidade do recebedor obrigatória no backend mas não validada na tela.
- **[corrigido]** A página pública da cobrança continuava exibindo o **código
  pagável** (copia-e-cola) depois de paga, cancelada ou expirada; agora o código
  só aparece enquanto a cobrança está **pendente**.

### Filtros e datas (Calendário, Financeiro, Consultas)
- **[corrigido]** Filtro de período com data inválida (`start_date`/`end_date`)
  chegava cru ao banco e gerava **500**. Agora é validado na borda da requisição e
  retorna **422** com mensagem clara; o resumo financeiro também passou a receber
  datas reais em vez de strings (evitava erro latente ao filtrar).

### Catálogo / Composição / Estoque
- **[corrigido]** Excluir um produto usado como **insumo de um kit** deixava a
  listagem/estoque disponível quebrando com 500 até a fila apagar a linha. Agora
  linhas órfãs são ignoradas com segurança.
- **[corrigido]** Movimentos de estoque concorrentes causavam **perda de atualização
  (oversell)**; a escrita agora trava a linha do produto.
- **[corrigido]** Preço/custo/estoque de **variante** aceitavam valores negativos.
- **[corrigido]** Ações de administrador (criar/editar/excluir produto e variantes)
  apareciam para **agentes** e só falhavam com 401; agora a UI respeita o papel.
- **[corrigido]** "Controlar estoque" vinha **desmarcado** na tela, mas o padrão do
  banco/API é `true` — um produto físico era criado sem rastreio sem a pessoa notar.

### CRM / Rastreamento
- **[corrigido]** `weighted_value` (valor ponderado) somava negócios **fechados**.
- **[corrigido]** Ao mover para um estágio **sem probabilidade**, o negócio mantinha
  a probabilidade do estágio anterior.
- **[corrigido]** Clique de rastreamento era registrado para link **sem número** de
  WhatsApp (não redirecionável), inflando a métrica.
- **[corrigido]** Moedas nulas entravam na lista de moedas e podiam marcar "misto"
  indevidamente.
- **[corrigido]** Reordenar cards de um estágio do funil retornava **500**: faltava
  a associação `Account#pipeline_stages` (usada pelo `ReorderService`); além disso
  ids de outros estágios consumiam a posição e deslocavam a ordem.
- **[corrigido]** Volta do OAuth do **Google Calendar** retornava **500**: o redirecionamento
  para o dashboard é um host diferente e exige `allow_other_host: true`.

### Propostas
- **[corrigido]** `ProposalItem` aceitava `catalog_product_id` de **outra conta**
  (falha de isolamento entre contas; o campo é permitido no controller).
- **[corrigido]** Desconto por percentual > 100 estourava o subtotal no preview;
  agora é limitado como no backend.

### Rodada 2 — permissões, moedas e Google Calendar (2026-12-03)
- **[corrigido]** Excluir registros de negócio/financeiros era liberado a **agentes**.
  Agora `destroy?` exige **administrador** em `PixCharge`, `FinanceTransaction`,
  `CalendarEvent`, `Consultation`, `FinanceAccount`, `FinanceCategory` e
  `ProposalDocument`; criar/editar continua liberado ao agente e a UI esconde só o
  botão de exclusão.
- **[corrigido]** Filtros de `status`/`kind` inválidos chegavam ao banco e devolviam
  **200 com lista vazia**; agora são validados na borda e retornam **422** com
  mensagem clara (conceito `Concerns::FilterValues`).
- **[corrigido]** O **Pix** (BR Code) emitia `POINT_OF_INITIATION=12` (uso único)
  mesmo sem `txid`, num payload estático reutilizável — o app do pagador podia
  recusar a 2ª leitura. O marcador só é emitido quando existe `txid` real.
- **[corrigido]** O **saldo do Financeiro** somava todas as moedas e rotulava como
  BRL. Os totais/`by_account` agora são escopados a **uma moeda** (dominante por
  padrão), a API expõe `available_currencies`/`mixed_currency` e a tela oferece um
  seletor de moeda quando há mais de uma. Cada lançamento usa a moeda da sua conta.
- **[corrigido]** Os totais do **Kanban do CRM** somavam negócios de moedas
  diferentes sob o símbolo do primeiro. Agora cada coluna mostra **um total por
  moeda**.
- **[corrigido]** **Google Calendar**: reatribuir um evento fazia `PATCH` no
  `google_event_id` da agenda antiga (404, deixando a cópia presa) e excluir com
  responsável **sem conexão** orfanava o evento remoto. O evento agora guarda a
  **conexão dona** da cópia remota, é movido entre agendas na reatribuição e
  removido pela conexão de origem.

---

## 3. Backlog priorizado (encontrado, ainda não alterado)

Decisões de produto ou mudanças maiores — convém alinhar antes de mexer.

| Prioridade | Item | Onde | Observação |
|---|---|---|---|
| — | Menu lateral sem *gating* por feature flag/papel | `components-next/sidebar/*` | **Não reproduz.** Todas as rotas dos módulos já trazem `meta.featureFlag` + `installationTypes`; o `SidebarGroup` filtra cada filho por `isAllowed`→`shouldShow` (que, em instância *custom branded* como a EIXO, honra a feature flag). Com a flag desligada o grupo some do menu. Nenhuma mudança necessária. (Verificação via GUI ficou inconclusiva: o input do teclado não chegou ao navegador neste ambiente.) |
| Média | Resumo de **propostas** por moeda | serviços de resumo de propostas | O Financeiro já separa moedas; falta conferir propostas/documentos. |
| Baixa | `available_currencies`/peso de jornada sem limite | `tracking/*` | Performance em base grande. |
| Baixa | Colisão de slug sob concorrência | `tracking_link.rb` | 500 raro. |

Resolvidos na rodada 2: permissões de exclusão (admin), sincronização do Google
Calendar, saldo multi-moeda do Financeiro, totais multi-moeda do Kanban,
`POINT_OF_INITIATION` do Pix e filtros de status inválidos (422).

---

## 4. Melhorias de produto para secretarias (priorizadas)

### 4.1 Ganhos rápidos (alto impacto, baixo esforço)
- **Enviar Proposta/Pix direto da conversa** — já implementado nesta rodada
  (`SendRecordDialog`). É o maior ganho: acaba o "copiar link e colar".
- **Cobrar a partir da proposta aceita**: botão "Gerar Pix desta proposta" que
  pré-preenche valor/contato/negócio e já abre o envio no WhatsApp. Hoje é manual.
- **Baixa do Pix → lançamento financeiro automático** (status `paid` cria/atualiza
  o recebimento na conta padrão). Elimina a digitação dupla.
- **Validade e lembrete**: alertar proposta vencendo e Pix vencendo na lista de
  conversas (filtro "a vencer hoje").
- **Recibo/comprovante**: gerar comprovante simples (PDF/imagem) do Pix pago para
  enviar ao cliente.

### 4.2 Fluxo da secretaria (médio esforço)
- **Exportação CSV/PDF** do financeiro (fechamento mensal) e da lista de propostas.
  Hoje não há exportação — a secretaria redigita em planilha.
- **Importação de catálogo/clientes** (CSV) para carga inicial.
- **Recorrência**: lançamentos fixos (aluguel, mensalidade) e Pix recorrente.
- **Modelos de mensagem** já preenchidos com proposta/pix e dados do cliente
  (variáveis), para acelerar o atendimento.
- **Relatório de conversão**: proposta → aceite → Pix pago → recebido, por período
  e por atendente.

### 4.3 Estrutura organizacional (maior esforço)
- **Papéis claros**: atendente cria/envia; **financeiro/admin** dá baixa e exclui.
  (Ver backlog de permissões.)
- **Gateways de pagamento reais** (PSP) para conciliação automática, em vez de
  dependender só do status manual.
- **Calendário confiável** para agendamentos de visita (ver bug de reatribuição).
- **App/tela única "Meu dia"** para a secretaria: conversas aguardando, propostas
  abertas, Pix pendentes, retornos agendados.

### 4.4 Confiabilidade e avisos
- Deixar explícito na UI o aviso de que **Evolution/Baileys é API não oficial** e
  pode banir o número (risco já conhecido).
- **Instagram** permanece adiado até existir app Meta + URL HTTPS pública (túnel).
- **Testes de carga/corrida**: reprocessar os cenários de oversell e de calendário
  após as correções — **feito na Rodada 18** (ver `round18-concurrency-races.md`;
  o cenário de calendário revelou e corrigiu um bug de evento remoto duplicado).

---

## 5. Como validar o que foi corrigido

- Modelos/controllers enterprise: `bundle exec rspec spec/enterprise/models spec/enterprise/services/crm_pipeline spec/enterprise/controllers/public/api/v1/tracking_redirects_controller_spec.rb …`
- Frontend: `pnpm test` nos componentes de Pix/Finance/Proposals.
- Lint: `bundle exec rubocop <arquivos>` e `pnpm exec eslint <arquivos>`.
- E2E manual (computer/Playwright): Pix sem valor (bloquear), despesa com categoria
  de receita (sumir da lista), excluir insumo de kit (abrir kit sem erro),
  agente sem botões de edição/exclusão no Catálogo.

## 6. Resultado da validação (2026-12-02)

- `spec/enterprise` (rodada 2, após todas as correções): **5040 exemplos, 0 falhas,
  8 pending** (7 de MFA já existentes no ambiente e 1 que exige `OPENSEARCH_URL`).
  A rodada 1 (após os commits de data-filtros/Pix) fechou em 5001 exemplos, 0 falhas.
- Focados: 167 exemplos verdes; `PixChargeForm.spec.js` 6/6.
- ESLint: sem erros (só avisos de i18n já existentes). RuboCop: nenhuma ofensa nova
  (as 13 apontadas já existiam no HEAD).

Commits desta rodada (branch `feat/catalog-module`):

- `4aeae3c` fix(pix): require a positive amount and stop blank txids from colliding
- `04c784b` fix(finance): keep category, currency and paid_at consistent
- `46a38ce` fix(catalog): serialize stock writes and tolerate orphan components
- `d66c07c` fix(crm): repair deal reorder and summary metrics, skip dead tracking clicks
- `f1753bb` fix(calendar): allow the OAuth callback to redirect to the dashboard
- `82ec0cd` fix(proposals): reject cross-account catalog products and clamp the discount preview
- `5acc9a2` test(voice): skip the reindex example when searchkick is unavailable
- `ee50d03` fix(date-filters): reject malformed range filters with a 422
- `8a6c9a7` fix(pix): hide the payment code once a charge is no longer pending
- `a8ce61c` docs(e2e): version the EIXO module test evidence
- `3395f24` fix(filters): reject unknown status/kind filter values with a 422
- `1a9f961` fix(pix): only mark a BR Code single-use when it carries a txid
- `9201109` fix(policies): require an administrator to delete business records
- `1f8b282` fix(calendar): move and remove the synced Google event reliably
- `2049583` fix(finance): keep currencies separate in the summary totals
- `15a6659` fix(crm): show per-currency totals on the pipeline board

Nota: os commits de data-filtros/Pix público foram validados com 38 exemplos
focados verdes (Calendário, Financeiro, Consultas e página pública do Pix) e a
suíte `spec/enterprise` completa foi reexecutada depois deles (5001 exemplos, 0
falhas). Os commits da rodada 2 foram validados com exemplos focados
(Financeiro, Calendário/Google Calendar, filtros, Pix/BR Code e políticas) além
de `pnpm test` nos componentes de Kanban do CRM.

## 7. Rodada 3 — i18n completo e verificação de design (2026-12-03)

Objetivo: garantir o site **inteiro** em português (sem telas metade pt / metade
en) e confirmar que o design dos módulos está funcional, com o app rodando na
stack isolada (`eixoot_modtest`, `http://localhost:3100`).

### i18n que faltava

- Frontend: `app/javascript/dashboard/i18n/locale/pt_BR/crm.json` estava
  **ausente por completo** (203 chaves) — o funil/negociações caía no inglês de
  fallback. Criado com as 203 chaves (0 faltando / 0 sobrando vs. `en`).
- Frontend: `pt_BR/pix.json` recebeu `REQUIRED_AMOUNT`, `INVALID_AMOUNT`,
  `REQUIRED_RECEIVER_CITY`; `pt_BR/finance.json` recebeu `OVERVIEW.CURRENCY`.
- Frontend: `Input.vue` (v3, tela de login) tinha o `aria-label` do botão de
  senha fixo em inglês (`Show password` / `Hide password`). Movido para
  `COMMON.SHOW_PASSWORD` / `COMMON.HIDE_PASSWORD` em `en` e `pt_BR`.
- Backend: `config/locales/pt_BR.yml` não tinha 14 chaves `errors.*` da fork
  (`crm_pipeline.*` ×12, `date_range.invalid`, `filter.invalid`); inseridas para
  os 422 da API responderem em pt_BR (via `switch_locale_using_account_locale`).

### Locale pré-login

A tela de login (não autenticada) usa `DEFAULT_LOCALE` e não o locale da conta;
como a variável não estava definida, ela caía em `en`. Definido
`DEFAULT_LOCALE=pt_BR` no `.env.example` da fork (também define o idioma padrão
de novas contas). Confirmado no HTML do servidor: `selectedLocale: 'pt_BR'`.

### Verificação de design/UI (Playwright MCP + skill `ui-ux-review`)

Varredura das 20 rotas dos módulos (CRM Overview/Pipeline/Deals/Settings,
Catálogo, Rastreamento, Propostas, Pix, Financeiro, Agenda, Consultas): **0
erros de console** em todas e nenhuma string visível em inglês. O `Cancel`
detectado pelo heurístico era, na verdade, o rótulo `Cancelado` (pt). A tela de
login renderizou 100% em pt: "Entrar no EIXO", "E-mail", "Senha",
"Esqueceu-se da sua senha?", "Mostrar senha".

### Comandos de validação desta rodada

- `selectedLocale` no HTML: `docker exec ... curl -s http://localhost:3000/app/login`.
- Transform do Vite confirmando o `t('COMMON.SHOW_PASSWORD')` em `Input.vue`.
- Navegação Playwright módulo a módulo (snapshot + `browser_console_messages`).

Observação de paridade: o gap restante entre `en` e `pt_BR` é apenas o de
arquivos upstream sincronizados pelo Crowdin, fora do escopo da fork.

## Rodada 4 — Tema EIXO (paleta do logo) + redesign do login

### Paleta adotada (extraída do `logo.svg` da fork)

- Navy **`#172A3B`** (primária em modo claro).
- Aço **`#4C7FB0`** (primária em modo escuro, para contraste).
- Laranja **`#F2A65A`** (destaque).
- Creme **`#E9E5DC`** (neutro claro).

### Cor de marca global

A marca passou a ser um token única vez em `theme/colors.js`:

```js
brand: 'rgb(var(--brand) / <alpha-value>)',
```

`--brand` é definida em cada bloco de tokens (claro/escuro) de
`_next-colors.scss` (dashboard/portal/survey/v3), `super_admin/index.scss` e
`widget/assets/scss/woot.scss`. Assim `bg-n-brand`, `text-n-brand` e o foco
anteriormente `#2781F6` agora resolvem para a paleta EIXO em todos os pacotes.
Também alinhados: `--border-blue`, o botão `blue` do `Button.vue` (faded/
outline/ghost/link), `theme-color`/`msapplication-TileColor` do layout, o
`Logo.vue` padrão e os e-mails transacionais (base do mailer, confirmação e
verificação de dispositivo enterprise).

### Redesign da tela de login (`v3/views/login/Index.vue`)

Layout de duas colunas em telas grandes:

- **Painel de marca** (navy `#172A3B`): logo, nome da instalação, tagline e
  quatro destaques (Conversas/CRM/Financeiro/Agenda) com ícones em laranja, e
  rodapé. O painel é ocultado no mobile, permanecendo logo + formulário
  centralizados.
- **Formulário** em card `rounded-2xl`, título `Entrar no EIXO`, campos e
  botão "Entrar" na cor de marca.

Novas chaves i18n `LOGIN.BRAND.*` (TAGLINE, FOOTER e 4 `FEATURE_*`) em `en` e
`pt_BR`. Os rótulos são resolvidos por `getBrandFeatureLabel()` (switch
explícito) para não acionar o aviso `@intlify/vue-i18n/no-dynamic-keys`.

### Validação (Playwright MCP)

- Login desktop claro: painel navy + formulário pt, **0 erros de console**.
- Login mobile claro e escuro: painel oculto, logo visível, botão de marca.
- Dashboard (claro/escuro) + CRM: pt_BR, sem erros novos (só o 404 conhecido de
  `/enterprise/api/v1/accounts/1/limits`, inerente à edição OSS).
- ESLint/Prettier limpos em `Index.vue`, `App.vue` e `Button.vue`.

### Pendências de marca (resolvidas na rodada 6)

As páginas estáticas de erro (`public/404.html`, `422.html`, `500.html`) usavam o
azul antigo e textos em inglês — passaram para o azul-marinho da marca (`#172A3B`)
e pt-BR. Também alinhados ao tema: o preview de widget (`Widget.vue`),
`commandbar.vue`, o gráfico do Super Admin (`Index.vue`), as bordas do tema do
Super Admin (`index.scss`), o fallback de cor do widget (`ChatInputWrap.vue`), o
ícone da chamada Dyte e a cor padrão de novos portais de ajuda.

## Rodada 5 — fechamento das lacunas priorizadas (2026-12-03)

Continuação do backlog de lacunas (`gap-analysis.md`), um item por vez e cada um
validado na GUI (Playwright) na stack `eixoot_modtest` (`http://localhost:3100`).

### P1 — Gating do menu lateral por feature flag (`c327f20`)

Novo `useForkModules.js` espelha as rotas (`featureFlag` + `installationTypes` +
permissões) e o `Sidebar.vue` filtra os 8 grupos da fork; `MoreActions.vue` esconde
"Enviar Proposta/Pix" quando a flag está desligada. Spec atualizado (9 exemplos
verdes). No ambiente de teste (conta 1, todos os flags ligados) nada fica oculto.

### P1b — QR na página pública do Pix (`8008838`)

Novo entrypoint Vite `pix_public.js` renderiza o QR client-side com a lib `qrcode`
já existente (sem dependência nova) e a página `pix/:token` passou a exibir o QR e
o código copia-e-cola só enquanto a cobrança está **pendente**. Spec do controller
público reforçado (4 exemplos verdes).

### P2 — PDF + aceitar/recusar da proposta pública (`95ab86e`, `44bc82b`)

- A proposta pública (`/p/:token`) ganhou **Aceitar/Recusar** (idempotente: uma
  decisão já registrada não é sobrescrita) e o aceite foi validado na GUI.
- **PDF server-side** com **Prawn** (gem pura Ruby, sem binário de sistema; a gem
  `matrix` entrou porque o Prawn ainda a exige no Ruby 3.1+). O entrypoint já roda
  `bundle install`, então restarts/recreates não quebram. Botão "Baixar PDF" na
  página pública; `application/pdf` validado (`%PDF-1.3`, 5,2 KB, texto com acentos).
- Formatação **pt-BR**: novo `config/locales/pt_BR.locale_formats.yml` (separadores,
  símbolo `R$` e nomes de meses/dias) — a página agora mostra **R$ 2.490,00** em vez
  de "BRL 2,490.00". Arquivo separado para o Crowdin não sobrescrever.

### P2 — Confirmação automática do Pix (`f0114ce`)

- Coluna `webhook_token` por cobrança (migração + backfill) e endpoint público
  **`POST /webhooks/pix/:webhook_token`** que marca a cobrança como paga de forma
  **idempotente** (o banco/automação chama a URL ao receber). O token é aleatório e
  distinto do link do pagador, então quem tem o link público **não** confirma.
- Job agendado **`Pix::ExpireOverdueChargesJob`** (`config/schedule.yml`, a cada
  5 min) expira cobranças pendentes vencidas (lote limitado a 500).
- A tela de detalhe da cobrança mostra a seção **"Confirmação automática"** com a
  URL para copiar.
- E2E: cobrança nova — webhook válido → **200** e status `paid`; repetição → **200**
  (mantém `paid_at`); token inválido → **404**. Job: vencida → `expired`, ainda
  válida → `pending`. Tela exibiu "Pago" + URL correta.

### P3 — Specs de frontend dos módulos restantes (`7bfae55`)

Catálogo, Financeiro, Rastreamento, Agenda e Consultas não tinham spec de
frontend. Foram cobertos:

- **Badges** (rótulo i18n + cor do design system + fallback para valor
  desconhecido): `ProductTypeBadge`; `FinanceStatusBadge`/`FinanceKindBadge`;
  `ChannelBadge`; `CalendarEventStatusBadge`/`CalendarEventKindBadge`/
  `CalendarSyncBadge`; `ConsultationStatusBadge`.
- **Formulário principal** de cada módulo: `ProductForm`,
  `FinanceTransactionForm`, `CampaignForm`, `CalendarEventForm`,
  `ConsultationForm` — submit de criação (id indefinido), validação dos campos
  obrigatórios, rejeição de valor inválido e pré-preenchimento/edição com id.

13 arquivos, **50 exemplos verdes** (`pnpm test`); ESLint limpo.

### Validação desta rodada

- RSpec focado: proposta pública 9, Pix (modelo/controller/job/webhook) + agenda do
  schedule = 44 exemplos, **0 falhas**.
- Vitest: 13 arquivos / 50 exemplos dos módulos de P3, **0 falhas**.
- RuboCop e ESLint limpos nos arquivos alterados (só o aviso de i18n dinâmico
  pré-existente em `PixChargeDetailPage.vue`).
- GUI: proposta pública (aceite + PDF), detalhe do Pix (Pago + confirmação
  automática). Instância `eixoot_modtest`; dados de teste preservados.
- Pendência conhecida (fora do escopo): verdadeira conciliação com um **PSP** exige
  credenciais do provedor; o webhook já é o ponto de entrada para essa integração.

## Rodada 6 — responsividade em celular e tablet (2026-12-03)

Validação pela GUI (Playwright) em viewport de celular (390×844) e tablet
(820×1180), seguindo o fluxo real (lista → conversa → módulos) e depois por
acesso direto. Medida objetiva: `documentElement.scrollWidth > clientWidth`.

- **Painel interno**: dashboard, conversa (inbox de teste 180) e os 8 módulos da
  fork (CRM, Catálogo, Rastreamento, Propostas, Pix, Financeiro, Agenda,
  Consultas) renderizam sem rolagem horizontal em 390 e 820; nenhum erro novo de
  console além do 404 conhecido de `/enterprise/.../limits` (edição OSS).
- **Diálogos**: o formulário de criação cabe no viewport (ex.: "Novo produto"
  366×820 em 390×844), campos empilhados e mensagens de validação em pt-BR.
- **Tabelas largas** (produtos, cobranças, lançamentos) rolam dentro do próprio
  contêiner, sem estourar a página.
- **Detalhe da cobrança Pix**: QR, copia-e-cola e metadados sem overflow.

### Correções no site público (cliente final)

- **Proposta (`/p/:token`)**: em celular a página estourava a largura
  (`scrollWidth` > viewport) por causa da tabela de itens de 5 colunas e do
  cabeçalho em linha. Em `proposal_previews/show.html.erb`:
  - contêiner `.table-wrap { overflow-x: auto }` com `min-width` na tabela —
    rola apenas a tabela, não o documento;
  - `@media (max-width: 640px)`: paddings menores, cabeçalho empilhado, toolbar
    com botões flexíveis e de largura total, `.totals { width: min(280px, 100%) }`.
  - Verificado em 390 e 820: `overflowX=false`, tabela rolando internamente.
- **Páginas "não encontrada"** de proposta e Pix eram HTML cru sem estilo
  (`<p>…</p>`). Agora usam o shell de marca compartilhado
  `public/api/v1/shared/not_found.html.erb`, com título localizado
  (`public.not_found.title`, en + pt_BR) e layout responsivo; `?locale=` continua
  respeitado.

### Validação desta rodada

- RSpec focado nas páginas públicas: **16 exemplos, 0 falhas** (novos: "não
  encontrado" com marca para proposta e Pix, e `table-wrap` da proposta).
- RuboCop limpo nos 4 arquivos Ruby alterados.
- GUI: proposta pública em 390 e 820 (`overflowX=false`) e "não encontrada"
  localizada/marcada.

## Rodada 7 — rebrand para **EIXO** (2026-12-03)

O produto deixou de se chamar EIXO e passou a **EIXO**, com a nova logo
(o feixe de linhas que converge para um eixo) colocada pelo usuário em `logo/`.

### Nome

- `config/installation_config.yml`: `INSTALLATION_NAME` e `BRAND_NAME` →
  `EIXO`; espelhado em `enterprise/config/premium_installation_config.yml`.
- `public/manifest.json`, `app.json`, `package.json` (`eixo`), `.env.example`,
  `README.md` e comentários de tema (`_next-colors.scss`, `super_admin/index.scss`,
  `woot.scss`, `theme/colors.js`, `commandbar`, `CreatePortalDialog`, `useForkModules`).
- Alt da marca no Super Admin (`_standalone.html.erb`) → `EIXO`.
- Na instância em execução, `InstallationConfig` (`INSTALLATION_NAME`,
  `BRAND_NAME`) foi atualizado e o cache do `GlobalConfig` limpo — o título, o
  login, o widget e os e-mails passam a exibir **EIXO** sem rebuild.

### Logo

- `public/brand-assets/logo.svg` ← versão preta (`logo/eixo-logo-preto.svg`).
- `public/brand-assets/logo_dark.svg` ← versão branca (`logo/eixo-logo-branco.svg`).
- `public/brand-assets/logo_thumbnail.svg` ← símbolo em quadrado navy
  (`public/landing/assets/eixo-simbolo.svg`).
- **30 PNGs** (favicon 16/32/96/512, `apple-icon-*`, `android-icon-*`,
  `ms-icon-*` e `favicon-badge-*`) regenerados a partir do novo símbolo; os
  `badge` mantêm o ponto vermelho de notificação.
- Material de marca (`brand/`): arquivos renomeados e textos atualizados;
  `brand/README.md` descreve o novo símbolo.

### Validação

- GUI: login (`Entrar no EIXO`, logo claro/escuro) e landing (`EIXO ·
  atendimento, vendas e IA num só lugar`) com a marca nova; `/brand-assets/*` e
  os PNGs respondem **200**.
- RSpec `reconcile_plan_config` + `installation_config`: **11 exemplos, 0 falhas**;
  RuboCop limpo; YAMLs válidos.

### Pendências do rebrand

- `BRAND_URL`/`WIDGET_BRAND_URL` resolvidos na rodada 8 (apontam para o
  repositório do projeto).
- O filme/animático em `brand/` ainda ilustra o **X** antigo: precisa de
  re-render com o novo símbolo.
- "Aurora Ambientes" é o **nome da conta de teste** (dado), não a marca —
  mantido.

## Rodada 8 — renome para **EIXO** e versão **0.2.0** (2026-12-03)

O produto passa de **EIXO CRM** para **EIXO**, com a logo "sem CRM" que o usuário
preparou em `logo/sem crm/`.

### Nome e arquivos

- `INSTALLATION_NAME`/`BRAND_NAME` → `EIXO` (instância e cache atualizados);
  `BRAND_URL`/`WIDGET_BRAND_URL` → `https://github.com/torresguilherme/eixo`.
- Logo: `public/brand-assets/logo.svg`/`logo_dark.svg` agora usam
  `logo/eixo-logo-preto.svg`/`logo/eixo-logo-branco.svg` (viewBox sem a palavra
  CRM); a landing usa `assets/eixo-logo.svg`, `eixo-logo-branco.svg`,
  `eixo-simbolo.svg` e `eixo-og.png`.
- Pastas e arquivos renomeados: `brand/EIXO-CRM-*` → `brand/EIXO-*`,
  `eixo-crm-*` → `eixo-*`, `eixoot-e2e-evidence/` → `eixo-e2e-evidence/` e a pasta
  `logo/sem crm/` promovida para `logo/`.
- Mantidos por serem identificadores externos: a imagem Docker
  `eixoot/evolution-api`, a URL do repositório no GitHub e o nome da stack de
  teste (`eixoot_modtest`).

### Versão e changelog

- `config/app.yml` e `package.json` → **0.2.0** (`name` = `eixo`).
- Criado `CHANGELOG.md` com o detalhamento de **0.2.0 vs 0.1.0** (módulos de
  negócio, Evolution API, pt-BR, marca) e o resumo no `README.md`.

### Validação

- RSpec focado (Pix BR Code/modelo/controller, `reconcile_plan_config`,
  `installation_config`): **53 exemplos, 0 falhas**; RuboCop e ESLint limpos.
- GUI: login (logo/`Entrar no EIXO`, dark e light) e `/landing/` com a nova
  marca; `/brand-assets/*` e `/manifest.json` respondem **200** com o novo
  conteúdo.
- Commits publicados na `feat/catalog-module` e tag **`v0.2.0`**.

## Rodada 9 — favicon/ícones do site e skill **impeccable** (2026-12-03)

### Marca

- O símbolo do EIXO é exatamente o ícone que o usuário enviou em `logo/igreja/`
  (mesmas *paths* de `public/brand-assets/logo_thumbnail.svg` e
  `public/landing/assets/eixo-simbolo.svg`); confirmado por comparação de
  renderização — a diferença é só antialias de redimensionamento.

### Favicon

- **Causa raiz**: `/favicon.ico` **não existia** (respondia 404 → HTML). Os
  navegadores pediam essa URL e mantinham o favicon antigo do Chatwoot em cache;
  além disso os PNGs de ícone nunca mudaram de nome desde o rebrand.
- Criado `public/favicon.ico` (16/32/48/64 px) a partir do símbolo.
- **Cache-bust**: os `<link>` de ícone em `app/views/layouts/vueapp.html.erb` e as
  `src` de `public/manifest.json` levam `?v=0.2.0`; `faviconHelper.js` mantém o
  mesmo token ao alternar para o badge de notificação (o badge não regride para o
  cache antigo).
- A **meta description** (antes em inglês, texto do Chatwoot) foi reescrita em
  pt-BR com o nome de instalação.

### Validação

- `/favicon.ico`, `/favicon-*.png` e `/manifest.json` → **200**; o `<head>` do
  login renderiza todos os ícones com `?v=0.2.0`; a landing serve
  `assets/eixo-simbolo.svg` e `assets/eixo-logo.svg` (alt "EIXO", carregados).
- ESLint limpo em `faviconHelper.js`.

### Skill **impeccable**

- `npx impeccable install --providers=opencode --scope=project` → instala
  `.opencode/skills/impeccable/` + `.opencode/commands/impeccable.md`
  (engine v0.1.35).
- `impeccable detect` na landing: o único achado renderizado é
  `span.profiler-reqs` (overlay do Vue DevTools, ~10px) — **não é defeito do
  site**. A varredura de *fonte* apontou contraste/glow que, em contexto (o
  `.ex-grifo` fica no hero escuro e `.ex-sobre-laranja` está morto no CSS), são
  **falsos positivos**.

### Pendências

- ~~Rodar `impeccable init` (`PRODUCT.md`) e `document` (`DESIGN.md`) para
  ancorar as melhorias; decidir se a skill é versionada no repositório.~~
  Resolvido na rodada 25: `PRODUCT.md` (produto) e `DESIGN.md` (sistema visual
  atual) criados na raiz e reconhecidos pelo `impeccable context`; a skill
  (`.opencode/skills/impeccable/`, 66 arquivos) já é versionada no repositório.
- ~~`TERMS_URL`/`PRIVACY_URL` ainda apontam para `chatwoot.com`.~~ Resolvido na
  rodada 16: apontam para `https://github.com/torresguilherme/eixo`.

---

## Rodada 3 (2026-12-03) — correções da revisão do dashboard

Detalhe completo em [`round11-dashboard-fixes.md`](round11-dashboard-fixes.md).

- **Painel travado**: leitura de IndexedDB agora tem timeout (3s) e cai para a
  rede; não trava mais em `cw-store` bloqueado. (Inbox 179/180 preservados.)
- **Datas em pt-BR**: `dynamicTime` e o formato compacto usam `Intl` com locale
  reativo; "há 3 dias" / "há 2 anos" no lugar de "3 days ago".
- **Versão/commit**: cópia de execução sincronizada; app passa a exibir
  `0.2.0` e o commit `8bb22ac11`.
- **`limits` (404)**: guard trocado de `isEnterprise` para cloud; sem chamadas a
  `/limits` em self-hosted.
- **Conteúdo de exemplo** dos estados vazios (Campanhas e Central de Ajuda)
  traduzido para pt-BR, sem referências a Chatwoot.

---

## Rodada 12 (2026-12-03) — roadmap de instalação guiado ("Primeiros passos")

Detalhe completo em [`round12-setup-guide.md`](round12-setup-guide.md).

- **Página do guia** (`/getting-started`, item "Primeiros passos" no menu do
  perfil, só admin): 12 etapas em 3 seções, cada uma abrindo uma tela existente,
  com progresso, "Verificar de novo" e marcação de concluído/pulado.
- **Detecção automática** de perfil, canais, equipe, equipes, etiquetas e
  central de ajuda a partir dos stores do dashboard.
- **Persistência** em `account.custom_attributes.setup_guide` via novo
  `PATCH /onboarding/setup_guide` (admin).
- **Handoff self-hosted**: ao concluir os detalhes da conta, o administrador cai
  direto na página do guia (a nuvem segue para o passo de inbox).
- **Testado na GUI**: pular/concluir persistem após recarregar, navegação abre as
  rotas certas, transferência do onboarding confirmada; console sem erros.
  Conta 1 restaurada (inbox 179/180 preservados).
- **Instalação limpa (conta nova)**: ao concluir os detalhes da conta, o admin
  cai automaticamente na página do guia; pular uma etapa persiste após
  recarregar. Console sem erros, interface 100% em pt-BR.

---

## Rodada 13 (2026-12-03) — "Configurar" direto no formulário + instalação com acesso total

Detalhe completo em
[`round13-guided-setup-deeplinks.md`](round13-guided-setup-deeplinks.md).

- **"Configurar" com menos cliques**: etapas **pendentes** do guia abrem o
  **formulário de criação** do recurso (rota dedicada ou `?new=1` no modal da
  listagem); etapas concluídas continuam abrindo a tela de trabalho. Vale para as
  12 etapas.
- **Composable `useOpenNewFromQuery`**: lê `?new=1`, abre o diálogo e limpa o
  parâmetro da URL. Ligado em agents, automações, respostas prontas, etiquetas,
  CRM, catálogo, financeiro e agenda.
- **Correção de remount**: `SettingsWrapper` mantinha a chave do `router-view` em
  `fullPath`; ao limpar `?new=1` a página remontava e fechava o modal. Rotas
  `canned_list`, `labels_list` e `agent_list` passaram a declarar
  `meta.reuseOnQueryChange`.
- **Instalação com acesso total**: `config/features.yml` liga por padrão os 8
  módulos da fork (`crm_pipeline`, `catalog`, `tracking`, `proposals`, `pix`,
  `finance`, `calendar`, `consultations`). Conta nova nasce com todos habilitados
  — o admin criado na VPS já tem acesso total e só cadastra a equipe.
- **Testado na GUI**: todos os "Configurar" abrem o formulário certo; fluxo real
  do guia confirmado; simulação do `AccountBuilder` da instalação gera
  `SuperAdmin` + **8/8** módulos, em transação revertida. Console 0 erros; dados
  de teste preservados.

---

## Rodada 14 (2026-12-03) — WhatsApp "sem conteúdo", marca na barra lateral e login

Detalhe completo em
[`round14-branding-login-whatsapp.md`](round14-branding-login-whatsapp.md).

- **WhatsApp "sem conteúdo" corrigido**: o adapter Evolution só lia
  `conversation`/`extendedTextMessage.text`. Passa a extrair texto de
  **templates de empresa** (`hydratedTemplate`), botões, listas e respostas, e a
  **desembrulhar contêineres** (`ephemeralMessage`, `viewOnceMessage`,
  `viewOnceMessageV2{,Extension}`, `documentWithCaptionMessage`). `ptvMessage`
  (vídeo-nota) entra como mídia. A mensagem 116 (fatura Claro) saiu de vazia para
  o texto do template (reparada em lugar a partir do payload real do Evolution,
  já que o pipeline ignora um `source_id` repetido; a correção do código vale
  para mensagens novas).
- **Regressão**: 2 exemplos novos no spec do adapter (template + view-once);
  limpeza do lock de dedup do Redis no `after` para o spec ser idempotente.
  **5 exemplos, 0 falhas**.
- **Auditoria da marca**: logo nova já presente em logo/logo_dark/thumbnail,
  favicons/PNGs, manifesto, landing e Super Admin. Ajuste em `browserconfig.xml`
  (`TileColor` → `#172A3B`).
- **Barra lateral "só a igreja"**: `Logo.vue` renderiza o glifo da igreja puro,
  theme-aware (`logo_mark.svg` / `logo_mark_dark.svg`, cópias exatas de
  `logo/igreja/`), `size-4` → `size-5`.
- **Login**: logo maior (`h-16 xl:h-20`), título `text-5xl`, marca d'água da
  igreja e logo mobile `h-12`.
- **Testado na GUI**: sidebar em tema escuro, login e guia sem erros no console;
  ESLint/Prettier limpos; dados de teste preservados.

---

## Rodada 15 (2026-12-03) — dia real de secretaria ponta a ponta + prontidão

Detalhe completo em [`round15-real-day-e2e.md`](round15-real-day-e2e.md).

- **Dia simulado pela GUI**: contato → negócio → proposta → link público (aceite) →
  Pix → página pública (QR) → lançamento financeiro → agenda → consulta →
  catálogo → link de rastreamento. **Todos os registros persistidos** no banco
  (conferidos por `rails runner`) e o link de rastreamento redirecionou a `wa.me`
  com o código, registrando o clique.
- **Bug corrigido** (rodada): a página de erro do link de rastreamento era HTML cru
  **em inglês** (`WhatsApp destination is not configured for this link.`,
  `Link not found.`). Passou a usar o shell de marca localizado
  (`public/api/v1/shared/not_found` + `SwitchLocale`), com chaves
  `tracking.not_found` / `tracking.missing_whatsapp_number` em `en` e `pt_BR`.
  2 exemplos novos de regressão (**7/7 verdes**); RuboCop limpo.
- **Smoke pass**: 13 rotas restantes dos módulos → **0 erros de console**,
  cabeçalhos em pt-BR.
- **Auditoria estática**: 103 arquivos dos módulos — sem strings fixas em inglês,
  sem TODOs/handlers vazios, sem rotas quebradas e sem chaves pt_BR faltando
  (paridade exata en×pt_BR por módulo).
- **Observações não-fork**: `/contacts/new` cru cai na rota `:contactId` (404
  esperado; criação é por modal) e o título do modal de novo contato é fixo em
  upstream. A lentidão de carregamento é do Vite em dev (bundles sem minificação),
  não de dado — recomenda-se um teste em build de produção antes do go-live.

---

## Rodada 16 (2026-12-03/04) — marca residual + Pix da proposta + baixa automática

Detalhes completos em [`round16-residual-branding.md`](round16-residual-branding.md)
e [`round16-proposal-pix-autopay.md`](round16-proposal-pix-autopay.md).

### Frente 1 — marca residual + aviso Evolution

- **E-mails** deixaram de sair como `Chatwoot <accounts@chatwoot.com>`: remetente
  padrão `EIXO <no-reply@example.com>`, templates de exclusão de conta sem marca e
  e-mail de confirmação usando o nome da instalação como fallback.
- **Links legais** (`TERMS_URL`/`PRIVACY_URL`) → repositório do EIXO; cadastro
  monta os links por parâmetros de i18n.
- **Console Super Admin**: nome/marca e link de versão pelo nome da instalação,
  título de aba e alerta de suporte sem `sales@chatwoot.com`.
- **Descrições de integração** (Cloudflare/Slack/Webhooks) e i18n de backend
  Super Admin sem "Chatwoot" (`en` + `pt_BR`).
- **Aviso Evolution/Baileys** confirmado na UI (pt-BR): conexão não oficial,
  risco de banimento, sem suporte oficial.
- Validado: RuboCop/YAML limpos; **59 exemplos focados, 1 falha pré-existente de
  ambiente** (SMTP em `development`). Resíduos aceitos (atribuição MIT da landing,
  SDK Shopify, changelog hub oculto) documentados no arquivo da frente.

### Frente 2 — Pix da proposta + baixa automática

- **"Gerar Pix desta proposta"**: proposta **aceita** ganha o botão que abre a
  cobrança **pré-preenchida** (descrição, valor, contato, negociação e vínculo da
  proposta); a secretaria só informa a chave Pix do recebedor.
- **Baixa automática**: marcar a cobrança como **paga** (tela ou webhook do banco)
  lança a **receita paga** no financeiro, vinculada por
  `finance_transactions.pix_charge_id` (índice único). Idempotente, com a conta
  financeira escolhida pela moeda e **pulado em silêncio** se o Financeiro ainda
  não tem conta.
- **Validado na GUI**: proposta aceita → Pix → Pago → lançamento
  `Proposta E2E - Validação Real` (Receita/Pago/R$ 2.490) na Visão financeira;
  confirmado no banco (`PixCharge#84`, `FinanceTransaction#87`). 53 exemplos
  focados verdes; RuboCop limpo (`c9a3c044d`).

---

## Rodada 17 (2026-12-04) — prontidão (Frente 3): permissões → WhatsApp → produção

Detalhe completo em
[`round17-agent-permissions-whatsapp.md`](round17-agent-permissions-whatsapp.md).

- **Gating de agente** (`87217c5c9`): estados vazios de Catálogo e CRM
  ("Novo produto", "Ir para configurações") deixam de aparecer para agentes.
  A matriz de policies (admin × agente) foi conferida; a sidebar já filtra as
  rotas admin-only.
- **WhatsApp/Evolution ponta a ponta**: o agente **responde** pela GUI na conversa
  do inbox de teste (mensagem aceita pela Evolution, `source_id` retornado, sem
  `external_error`). A janela de **24h** do `Channel::Whatsapp` vale também para o
  Evolution (herança do upstream) — reaberta com um evento real no webhook do EIXO.
- **Config/estado do Evolution visível ao admin** (`467eaa314`): a aba
  "Configuração" não era criada para inboxes Evolution; agora exibe URL, instância
  e `connection_state` (`open`), sem expor segredos. 4/4 specs verdes.
- **Build de produção** do frontend (`NODE_ENV=production vite build`):
  **✓ built in 47.87s**, sem erros (inclui os 8 módulos da fork).

---

## Rodada 18 (2026-12-04) — prontidão (Frente 4): carga e corrida

Detalhe completo em
[`round18-concurrency-races.md`](round18-concurrency-races.md).

- **Oversell de estoque**: teste de carga com **20 saídas simultâneas** contra
  estoque 10 → exatamente 10 committed, saldo 0, nunca negativo. Sem o lock do
  produto, os 20 passam (oversell). Também coberto no caminho de **variante**.
- **Calendário — bug real corrigido** (`ad303ce3a`): duas sincronizações
  concorrentes do mesmo evento criavam **dois eventos remotos** no Google
  Calendar (um órfão). O `GoogleCalendar::EventSync#upsert` agora trava a linha do
  evento e faz `PATCH` na segunda execução → 1 create + 1 patch.
- **Verificação negativa**: com os locks removidos no checkout de teste, as duas
  specs de corrida falham (20 > 10 no estoque; 2 eventos remotos) — regressões de
  verdade. Regressão focada: 55 exemplos, 0 falhas; RuboCop sem ofensa nova.
- **Observação de produto**: `Consultation`/`CalendarEvent` não bloqueiam
  double-booking do mesmo profissional/horário (não é corrida; é decisão de
  produto). Não alterado.

---

## Rodada 19 (2026-12-04) — prontidão: SMTP e envio de e-mail

Detalhe completo em [`round19-smtp-email.md`](round19-smtp-email.md).

- **Como se configura SMTP hoje**: global só por **variáveis de ambiente**
  (`SMTP_ADDRESS`/`PORT`/`USERNAME`/`PASSWORD`/... + `MAILER_SENDER_EMAIL`), sem
  tela de admin; por **caixa de entrada** há tela, mas só para **canais de e-mail**.
- **O que envia e-mail**: respostas e transcrição de conversa, notificações para
  agentes/admins, verificação de dispositivo/Captain, import/export. **Propostas e
  Agenda não enviam e-mail** (WhatsApp / Google Calendar).
- **Envio validado pela GUI**: com o SMTP apontado para o MailHog, a **transcrição**
  da conversa `#18` foi entregue (`To secretaria@aurora.exemplo.com.br`,
  `Subject [#18] Transcrição da conversa`, pt-BR).
- **Defeitos corrigidos**:
  - **Super Admin → Configurações dava 500** (`Integer > String` na quantidade do
    plano) — normalizado para Integer (`c8514738a`).
  - **Título da aba do Super Admin** ainda com "Chatwoot" — agora usa o nome da
    instalação.
  - **Sidekiq quebrado** no ambiente de teste (gems `prawn/pdf` ausentes, usadas
    pelo módulo de Propostas) — passou a instalar gems no boot, como o Rails.
  - **Resíduo de marca no `From`**: e-mails de caixas não-email usam o
    `support_email` da conta; a conta de teste tinha `Chatwoot <accounts@chatwoot.com>`
    gravado — ajustado para `EIXO <no-reply@aurora.exemplo.com.br>`.
- **Achados em aberto**: `support_email` não é editável na GUI sem o recurso de
  inbound; `DEFAULT_LOCALE=pt_BR` não vira `I18n.default_locale` (e-mails de
  background sem locale explícito caem em inglês).

---

## Rodada 20 (2026-12-04) — envio de e-mail: SMTP, Proposta e lembrete de Agenda

Detalhe completo em
[`round20-email-notifications.md`](round20-email-notifications.md).

- **Tela de SMTP global no Super Admin** (`d6e7738e8`): servidor SMTP
  configurável pela interface (`Super Admin → Canais → SMTP`), com prioridade
  **banco > variável de ambiente** e aplicação imediata (sem recriar contêineres).
  SMTP por caixa de entrada/OAuth continua vencendo.
- **Enviar Proposta por e-mail** (`5dd4cf119`): botão no detalhe da proposta abre
  diálogo pré-preenchido com o e-mail do contato; o e-mail leva **PDF** e link
  público, saindo com o nome da conta. Validado no MailHog.
- **Lembrete de Agenda por e-mail**: nova antelação por evento
  (`15 min` a `1 dia`), job agendado no tick de 5 min e e-mail ao contato
  (**idempotente**, sem reenvio). Ajuste de fuso pelo `reporting_timezone` da
  conta. Focados: **59 + 16 exemplos, 0 falhas**; RuboCop/ESLint limpos.
- **Estado de teste preservado**: dados da conta 1 e caixas 179/180 mantidos.
