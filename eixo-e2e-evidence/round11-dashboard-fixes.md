# EIXO — rodada 11: correções dos 5 achados da revisão do dashboard

Data: 2026-12-03 · Branch: `main` · Commit: `8bb22ac11`

Correção e verificação, item a item, dos cinco achados levantados na revisão do
dashboard (rodada 10). Testes na GUI em `http://localhost:3100`, conta
"Aurora Ambientes" (conta 1, locale `pt_BR`), tema escuro, sessão
`qa@acme.inc`.

---

## 1. Travamento do painel (IndexedDB / `cw-store`)

- **Causa raiz**: `CacheEnabledApiClient.getFromCache()` aguardava
  `DataManager.initDb()` (IndexedDB) sem limite de tempo. Quando havia uma
  conexão antiga bloqueando o upgrade do banco, a promise nunca resolvia e o
  painel ficava preso ("Carregando caixas de entrada...").
- **Correção** (`app/javascript/dashboard/api/CacheEnabledApiClient.js`): as
  leituras de IndexedDB (`initDb`, `validateCacheKey`, `get`) passam por
  `withTimeout(..., CACHE_READ_TIMEOUT_MS = 3000)`; ao estourar, `getFromCache()`
  cai para `getFromNetwork()`. As chamadas de **rede não são limitadas** — têm
  timeout próprio e não devem ser repetidas por causa de um travamento de IDB.
- **Teste**: novo caso "falls back to the network when the cache read stalls"
  em `app/javascript/dashboard/api/specs/CacheEnabledApiClient.spec.js`
  (avança o relógio em `CACHE_READ_TIMEOUT_MS` e confirma o fallback).
- **Verificação E2E**: o painel carrega as caixas de entrada (aba lateral com
  "Acme Support", "Aurora WhatsApp" / inbox 179 etc.) sem travar; a rota
  `/api/v1/accounts/1/cache_keys` responde 200.

## 2. Datas relativas em inglês (`dynamicTime`)

- **Causa raiz**: `dynamicTime` usava `formatDistanceToNow` (date-fns) **sem
  locale**, então tudo saía em inglês ("3 days ago", "2 years ago"); o formato
  compacto (`shortTimestamp`) fazia *parsing* de strings inglesas.
- **Correção** (`app/javascript/shared/helpers/timeHelper.js`): `dynamicTime`
  passa a usar `Intl.RelativeTimeFormat` com locale reativo
  (`relativeTimeLocale`, semeado por `window.chatwootConfig.selectedLocale` e
  atualizado em `App.vue#setLocale`). O compacto virou `shortTimeAgo(time,
  withAgo)` — gera "3d" / "há 3d" e "agora" a partir do timestamp, sem parse de
  texto. `shortenSnoozeTime` foi removida (não era mais necessária).
- **Chamadas atualizadas**: `TimeAgo.vue`, `ConversationCard.vue`,
  `InboxCard.vue`, `Files.vue`, `Media.vue`, `ReportDrilldownCard.vue`.
- **Testes**: `shared/helpers/specs/timeHelper.spec.js` (en/pt-BR, `shortTimeAgo`,
  entrada vazia), mock de `ReportDrilldownCard.spec.js` e remoção dos casos de
  `shortenSnoozeTime` em `snoozeHelpers.spec.js`.
- **Verificação E2E**: Empresas exibem "há 3 dias"; a Central de Ajuda exibe
  "há 2 anos".

## 3. Versão/commit exibidos desatualizados

- **Causa raiz**: `config/app.yml` já tinha `version: '0.2.0'`, mas o processo
  Rails não havia sido reiniciado e a cópia de execução (WSL, bind mount do
  container) estava no commit antigo.
- **Ação**: cópia de execução sincronizada para `origin/main` (`8bb22ac11`) e
  containers Rails/Vite reiniciados (sem rebuild). `GIT_HASH` vem de
  `config/initializers/git_sha.rb` (`git rev-parse HEAD`).
- **Verificação**: `/` e o `globalConfig` servem
  `APP_VERSION=0.2.0` e
  `GIT_SHA=8bb22ac11fefb0f18c0b593d6708f4eee24307fc`.

## 4. `404` silencioso em `/enterprise/api/v1/accounts/:id/limits`

- **Causa raiz**: `useCaptain.fetchLimits()` só checava `isEnterprise`, mas o
  endpoint `/limits` é **exclusivo da nuvem** (`check_cloud_env`); em instalações
  self-hosted a pasta `enterprise/` existe, então o pedido era sempre feito e
  retornava 404.
- **Correção**: o guard foi movido para a action (ponto de entrada comum)
  `store/modules/accounts.js#limits`, condicionado a
  `rootGetters['globalConfig/isOnChatwootCloud']`; `useCaptain.fetchLimits`
  apenas despacha a action.
- **Testes**: novos casos em
  `store/modules/specs/account/actions.spec.js` — não requisita em self-hosted;
  busca e grava em cloud.
- **Verificação E2E**: nas telas do Captain/dashboard **não há requisição a
  `/limits`** nem respostas 404/5xx no painel de rede; console sem erros.

## 5. Conteúdo de exemplo em inglês nos estados vazios

- **Causa raiz**: o "seed em inglês" eram conteúdos de exemplo embutidos nos
  componentes de estado vazio, não dados semeados.
- **Correção**: traduzidos para pt-BR, sem referências a Chatwoot/chatwoot.com:
  - `components-next/Campaigns/EmptyState/CampaignEmptyStateContent.js`
    (8 campanhas de exemplo);
  - `components-next/HelpCenter/EmptyState/Portal/portalEmptyStateContent.js`
    (14 artigos de exemplo).
- **Verificação E2E**: a aba Campanhas mostra "Ajuda Do Assistente Virtual",
  "Suporte Sobre Preços" etc.; a Central de Ajuda (`/portals/new`) mostra os 14
  artigos em português.

---

## Validação automatizada

- `npx eslint` nos 19 arquivos alterados: **0 erros** (apenas warnings
  pré-existentes de chave dinâmica/texto cru).
- `npx vitest run` focado em `timeHelper`, `snoozeHelpers`, `ReportDrilldownCard`,
  `useCaptain`, `actions.spec` (account) e `CacheEnabledApiClient`: **todos
  passam**, exceto 3 casos **pré-existentes** de `CacheEnabledApiClient.spec.js`
  ("cache is cold"/"cache key unchanged"/"bare array shape"), que já falhavam no
  código original antes das mudanças (confirmado com `git stash`).

## Observações

- **500 de ActiveStorage** (fora do escopo): a lista de Empresas gera um 500 em
  uma *variant* de imagem (`/rails/active_storage/representations/...`), por
  arquivo de blob ausente no disco (`DiskService#download`). Pré-existente,
  ligado a um logo de empresa de teste, não às correções desta rodada.
- **Infra da stack de teste**: a imagem compartilhada `chatwoot-vite:development`
  precede o `Gemfile.lock` atual (faltavam `prawn`, `matrix`, `ttfunk`,
  `pdf-core`, `prawn-table`). O entrypoint do serviço `vite` em
  `docker-compose.modtest.yaml` (arquivo local de teste, não versionado) foi
  ajustado para `bundle check || bundle install; exec bin/vite dev`. Nenhum
  identificador externo mudou (`eixoot/evolution-api`, stack `eixoot_modtest`).
- Instagram permanece adiado (exige app Meta + túnel HTTPS público).
