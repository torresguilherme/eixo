# Rodada 10 — Revisão de UI/UX do dashboard, módulo a módulo (2026-12-03)

Revisão **somente de leitura** (nenhuma alteração de produto). Instância de teste
`http://localhost:3100`, conta 1 "Aurora Ambientes", idioma pt-BR, usuário
`qa@acme.inc`. Varredura automatizada (Playwright) de 18 módulos + inspeção do
DOM/Vuex/rede. Screenshots desta rodada em `round10-dashboard-review/`.

## Cobertura

Painel/Caixa de Entrada, Conversas, Captain, Chamadas, Contatos, Empresas, CRM,
Catálogo & Estoque, Rastreamento & Atribuição, Propostas & Documentos, Pix,
Financeiro, Agenda, Consultas, Relatórios, Campanhas, Central de Ajuda,
Configurações (Geral, Caixas de Entrada, Agentes, Integrações).

## O que está bom

- Todos os módulos **renderizam** (sem tela em branco permanente) e os rótulos de
  interface estão em **pt-BR**, com bons estados vazios (Catálogo, Pix,
  Financeiro, Agenda, Consultas, Propostas, Chamadas).
- Marca/favicon consistentes: título "EIXO", `<link>` de ícone com `?v=0.2.0`.
- "Conversas" e "Caixa de Entrada" apontam para o mesmo painel em
  `/app/accounts/1/dashboard` (alias esperado, não é defeito).

## Achados (priorizados)

### 1. Alta — Painel pode ficar preso em "Carregando caixas de entrada"

Sintoma: ao abrir o app `/app/accounts/1/dashboard`, o painel esquerdo mostra as
abas de conversa, mas o painel direito fica **indefinidamente** em
`Carregando caixas de entrada`, com spinner. Reproduzido em reloads simples
(`page.goto`).

Diagnóstico (estado vivo do Vuex + rede):
- `inboxes/getUIFlags.isFetching === true` travado e `getInboxes().length === 0`.
- Nenhuma chamada de rede a `/api/v1/accounts/1/inboxes` é feita.
- A ação `inboxes/get` usa `InboxesAPI.get(true)` → `CacheEnabledApiClient.getFromCache()`
  (IndexedDB `cw-store-<account>` via `DataManager`). Se o `openDB`/operação de
  cache **não resolve**, a promise da ação nunca conclui, o flag fica `true` e
  **não há timeout, erro nem fallback para a rede**.
- Prova: dispatando `inboxes/get` manualmente no store vivo → `resolved:true`,
  `inboxCount: 5`. E, ao **apagar o IndexedDB** (`cw-store-1`) e recarregar, o
  painel carrega normalmente (5 caixas de entrada). Também observado
  `deleteDatabase('cw-store-1')` retornar `blocked` (conexão aberta).

Impacto: a **tela inicial** deixa de funcionar para o usuário afetado até limpar
os dados do site. Contorno manual: limpar armazenamento/IndexedDB do site.

Direção de correção (a decidir): adicionar timeout/`onblocked` e fallback para a
rede em `CacheEnabledApiClient.getFromCache()`/`DataManager.initDb()`, garantindo
que `isFetching` sempre volte a `false` e a UI mostre estado ou dados.

### 2. Alta — Datas relativas em inglês ("3 days ago", "about 2 years ago")

Empresas e Central de Ajuda exibem tempo relativo em **inglês**:
- Empresas: `3 days ago` em cada linha.
- Central de Ajuda: `about 2 years ago` nos artigos.

Causa: `app/javascript/shared/helpers/timeHelper.js` → `dynamicTime()` usa
`date-fns` `formatDistanceToNow` **sem locale** → sempre inglês. A lista de
conversas "esconde" isso porque usa `shortTimestamp()` (vira "3d"). Qualquer
superfície que mostre o `dynamicTime` completo vaza inglês.

Direção: passar o locale ativo (date-fns) para `dynamicTime` ou trocar por
formatação via i18n; validar Empresas, Central de Ajuda e demais listas.

### 3. Média — Versão exibida `v0.1.0` (esperado 0.2.0)

Configurações → Conta mostra `v0.1.0 Build 4129fa8`. O arquivo `config/app.yml`
do processo em execução **já contém `version: '0.2.0'`**, mas
`APP_VERSION = Chatwoot.config[:version]` só é lido no boot → **o Rails não foi
reiniciado** após a mudança. Além disso, o copy de execução (WSL/container) está
no commit antigo `4129fa8` (histórico pré-rewrite), diferente do repositório
publicado (`d4375a3b2`).

Direção: sincronizar o copy de execução com o repo e reiniciar o Rails
(restart/recreate permitido, sem rebuild).

### 4. Média — 404 `enterprise/api/v1/accounts/1/limits` em todas as páginas

Toda página registra no console:
`404 /enterprise/api/v1/accounts/1/limits`.

Causa: `useCaptain.fetchLimits()` chama `accounts/limits` sempre que
`isEnterprise` é verdadeiro. Como a pasta `enterprise/` existe,
`ChatwootApp.enterprise?` é `true` e `isEnterprise` fica `true`; porém o endpoint
é **cloud-only** (`before_action :check_cloud_env` → 404 em self-hosted). O
frontend engole o erro (`// silent error`), então não há impacto visível — apenas
ruído de console.

Direção: trocar o guard de `isEnterprise` para `chatwootCloud`/cloud feature
antes de buscar `limits`.

### 5. Baixa — Conteúdo de exemplo (seed) em inglês

- Campanhas de chat ao vivo: "Chatbot Assistance", "Hello! 👋 …", "PaperLayer
  Website", "Alexa Rivera".
- Central de Ajuda: artigos "Setup & Configuration", "Onboarding", etc.

É **dado** de exemplo (não string de UI), mas mistura inglês num produto pt-BR.
Direção: localizar/substituir o seed ou não exibi-lo em produção.

### 6. Baixa — Estados de carregamento longos / rótulos pontuais

- Vários "carregando" demoram a resolver (Agentes "Buscando lista de agente",
  Integrações "Obtendo integrações", Relatórios "Carregando métricas de …").
  Resolvem, mas passam sensação de lentidão; considerar skeletons.
- Captain mostra `Credits` (termo em inglês) — verificar se é intencional.

## Pendências herdadas (não re-testadas nesta rodada)

- ~~`TERMS_URL`/`PRIVACY_URL` ainda apontando para `chatwoot.com`.~~ Resolvido na
  rodada 16 (repositório do EIXO).
- Animático em `brand/` com o "X" antigo.
- Rodar `impeccable init` (PRODUCT.md) e `document` (DESIGN.md).
