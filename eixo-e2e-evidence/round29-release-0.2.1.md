# Rodada 29 — Revisão crítica e release **0.2.1**

**Data:** 2026-12-04 · **Ambiente:** `eixoot_modtest-rails-1` (`RAILS_ENV=development`,
`DEFAULT_LOCALE=pt_BR`), instalação Enterprise.

Antes de fechar a versão, foi feita uma revisão crítica de ponta a ponta (rotas,
serviços, integrações, i18n, telemetria e concorrência). Este documento registra
o resultado e o que foi corrigido.

## Versionamento

- `config/app.yml` e `package.json` → **0.2.1** (confirmado por um processo Rails
  novo: `Chatwoot.config[:version]` ⇒ `0.2.1`).
- `CHANGELOG.md` ganhou a seção **0.2.1**; o `README.md` passou a indicar a
  versão atual e a incluir o resumo do release.
- O cache-bust dos ícones (`vueapp.html.erb`, `public/manifest.json`,
  `faviconHelper.js`) acompanhou a versão (`?v=0.2.1`).
- Tag `v0.2.1` publicada, para que o link da página **Sobre**
  (`…/eixo/releases/tag/v0.2.1`) não fique 404.

## Achados da revisão

| # | Severidade | Achado | Situação |
| --- | --- | --- | --- |
| 1 | **Alta** | `TrackingLink`: criação concorrente com o mesmo nome gerava `ActiveRecord::RecordNotUnique` → **500**. | **Corrigido** |
| 2 | Média | Aviso de atualização apontava para o repositório **Chatwoot** e comparava a versão do EIXO com a do hub do Chatwoot → banner 4.x falso. | **Corrigido** |
| 3 | Média | Telemetria/version-check ainda consultam `hub.2.chatwoot.com` (opt-out por `DISABLE_TELEMETRY`). | Reportado |
| 4 | Baixa | `/packs/js/sdk.js` dá 404 **em desenvolvimento** (o build só roda no `assets:precompile`). Produção não é afetada. | Reportado |
| 5 | Baixa | 500 de ActiveStorage na lista de Empresas é operacional (blob ausente no disco), não um defeito de código. | Reportado |

## Correções

### 1. Colisão de slug do `TrackingLink` (Alta)

- **Causa:** `assign_slug` verifica a unicidade (`while self.class.exists?`) e só
  então faz o `INSERT`. Dois pedidos simultâneos com o mesmo nome derivam o mesmo
  slug, passam pela validação e um deles bate no índice único → **500**.
- **Correção:** `TrackingLink.create_with_unique_slug!` regenera o slug e tenta de
  novo (até 3 vezes) quando o índice único dispara. Um slug **explícito** do
  cliente nunca é reescrito — nesse caso o erro continua aparecendo. O controller
  passou a usar esse método.
- **Regressão:** `spec/enterprise/models/tracking_link_spec.rb` cobre o retry
  (2ª tentativa persiste) e a não-reescrita do slug explícito.

### 2. Aviso de atualização apontando para o Chatwoot (Média)

- **Causa:** o hub devolve a versão do **Chatwoot** (4.x); comparada com a do EIXO
  (0.x) o banner aparecia sempre e o link ia para
  `github.com/chatwoot/chatwoot/releases`.
- **Correção:** `versionCheckHelper.hasAnUpdateAvailable` só considera atualização
  quando as duas versões estão na mesma linha **major** (o EIXO versiona a própria
  linha; a do hub é de outro produto). O link do banner passou a apontar para as
  releases do EIXO e `BuildInfo.vue` passou a reutilizar o helper (em vez de um
  `semver.lt` próprio). O indicador do console (`_brand.html.erb`) recebeu a mesma
  guarda.

## Validação

- **RuboCop:** 3 arquivos alterados, **0 ofensas**.
- **RSpec** (`DEFAULT_LOCALE=en`): `tracking_link_spec` + `links_controller_spec`
  → **16 exemplos, 0 falhas**.
- **ESLint:** `versionCheckHelper.js`, `UpdateBanner.vue`, `BuildInfo.vue` sem
  avisos.
- **Vitest:** `versionCheckHelper.spec.js` → **2 testes, 0 falhas**.
- **ERB:** `_brand.html.erb` compila (`ERB#src`).
- **Versão:** `bin/rails runner 'puts Chatwoot.config[:version]'` → `0.2.1`.

## Pendências registradas (não bloqueiam o release)

- **Telemetria:** `lib/chatwoot_hub.rb` ainda usa `hub.2.chatwoot.com` e envia
  métricas da instância uma vez ao dia, salvo `DISABLE_TELEMETRY=true`. Para uma
  instalação de marca própria, o ideal é desativar por padrão ou apontar para um
  hub do EIXO.
- **SDK em desenvolvimento:** rodar `pnpm build:sdk` (ou incluir no
  `Procfile.dev`) para o snippet de instalação do widget funcionar localmente; em
  produção o `assets:precompile` já o gera.
- **500 de Empresas:** decorrente de blob ausente no disco (dado órfão), não de
  uma rota de código. Convém limpar/expurgar blobs órfãos.
