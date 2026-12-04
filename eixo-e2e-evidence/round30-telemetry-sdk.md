# Rodada 30 — Telemetria opt-in e SDK no desenvolvimento

**Data:** 2026-12-04 · **Ambiente:** `eixoot_modtest-rails-1` (`RAILS_ENV=development`
para o app, `RAILS_ENV=test` para a suíte), instalação Enterprise.

Fecha as duas pendências que sobraram do release 0.2.1: a telemetria que ainda
falava com o hub do Chatwoot e o 404 de `/packs/js/sdk.js` em desenvolvimento.

## 1. Telemetria opt-in (média)

- **Antes:** a instância enviava métricas (contagens de contas, usuários, inboxes,
  conversas e mensagens), registro e eventos para `hub.2.chatwoot.com`, bastando
  não definir `DISABLE_TELEMETRY`. O opt-out dependia de o operador conhecê-lo.
- **Agora:** `ChatwootHub.telemetry_enabled?` é **desligado por padrão**. Nada sai
  para o hub a menos que `ENABLE_CHATWOOT_TELEMETRY` esteja ligado. `DISABLE_TELEMETRY`
  continua funcionando como desligamento forçado para instalações que já o usam.
- **Pontos de saída cobertos:**
  - `sync_with_hub` (checagem diária de versão): não é chamado sem telemetria;
    uma atualização explícita de cobrança feita no Super Admin
    (`refresh_billing: true`) continua passando, mas **sem** as métricas.
  - `register_instance` (onboarding): não registra sem telemetria.
  - `emit_event` (eventos de instância): não envia sem telemetria.
- **Especificação:** `spec/lib/chatwoot_hub_spec.rb` cobre o padrão desligado, a
  ativação por env, a precedência de `DISABLE_TELEMETRY`, a ausência de métricas
  no refresh explícito e a inclusão das métricas quando ligada.

### Efeitos colaterais (documentados)

- Com a telemetria desligada, `LATEST_CHATWOOT_VERSION` deixa de ser gravado (não
  há mais consulta diária). Consequência desejada: o aviso de atualização nem
  aparece — e, quando aparecesse, a comparação por linha *major* (rodada 29) evita
  o falso update do Chatwoot 4.x.
- `INSTALLATION_PRICING_PLAN`, quantidade e status de assinatura deixam de ser
  atualizados automaticamente pelo hub. Para uma instalação self-hosted do EIXO o
  plano é definido localmente; o botão **Atualizar** do Super Admin continua
  sincronizando sob demanda. Vale registrar que `Internal::ReconcilePlanConfigService`
  desabilita features premium quando o plano está `community`, então um install
  empresarial precisa manter `INSTALLATION_PRICING_PLAN=enterprise` configurado.

## 2. SDK no desenvolvimento (baixa)

- **Antes:** `/packs/js/sdk.js` só era gerado no `assets:precompile` (produção),
  então o snippet de instalação do widget dava 404 em dev.
- **Agora:** `package.json` ganhou `build:sdk:watch` (`vite build --config
  vite.lib.config.ts --watch`) e o `Procfile.dev` passou a subir um processo
  `sdk:` que mantém o arquivo atualizado. Produção continua igual
  (`before_assets_precompile` chama `build:sdk`).
- **Por que um script dedicado:** `pnpm build:sdk -- --watch` repassa o `--`
  literal para o Vite, que então faz um build único e termina. O script dedicado
  elimina essa ambiguidade de repasse de argumentos.

## Validação

- **RuboCop:** `lib/chatwoot_hub.rb` + `spec/lib/chatwoot_hub_spec.rb` → **0 ofensas**.
- **RSpec:** `spec/lib/chatwoot_hub_spec.rb` → **17 exemplos, 0 falhas**.
  Complementos executados isolados com `RAILS_ENV=test` (evita poluição entre
  arquivos): `check_new_versions_job` (2+7), `trigger_daily_scheduled_items_job`
  (3+4), `onboarding_controller` (6), `super_admin/settings_controller` (4),
  `reconcile_plan_config_service` (7), `enterprise/chatwoot_hub` (2) — **todos verdes**.
- **JSON:** `package.json` validado (`JSON.parse`).
- **SDK:** `pnpm build:sdk:watch` em execução destacada fica em *watching for file
  changes* e gera `public/packs/js/sdk.js` (22 KB, + `.br`/`.gz`).

> Observação: rodar os specs com o `RAILS_ENV=development` padrão do container
> polui `InstallationConfig` entre arquivos (violação de `INSTALLATION_NAME`). Não
> é regressão; rodando com `RAILS_ENV=test` ou por arquivo, tudo passa.
