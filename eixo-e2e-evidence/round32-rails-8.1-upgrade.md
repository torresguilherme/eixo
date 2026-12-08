# Rodada 32 — Upgrade do runtime para Rails 8.1.4.1

**Data:** 2026-12-04 · **Ambiente:** `eixoot_modtest-rails-1`
(`RAILS_ENV=test` para as suítes, `RAILS_ENV=development` para o preflight),
instalação Enterprise.

Fecha a pendência do roadmap: o EIXO sai do Rails 8.0.5.2 para o **8.1.4.1**,
série com suporte de segurança até outubro de 2027. Nenhum formato persistido,
integração ou default de framework mudou — `config.load_defaults 7.0` segue.

## Mudanças

- `rails` e os gems do framework: **8.1.4.1**.
- Dependências acompanham: `acts-as-taggable-on` 13, `bullet` 8.3.1 (dev),
  `devise-two-factor` 6.4.1, `devise_token_auth` 1.3.0, `rails-i18n` 8.1.2,
  `responders` 3.2.1 e `action_text-trix` 2.1.19.
- Mantidos: `sidekiq` 7.3.10 (`~> 7.3.10`), `connection_pool` 2.5.5 (`< 3`) e
  `administrate` 1.0.0.
- `db/schema.rb`: apenas o cabeçalho `ActiveRecord::Schema[8.0]` → `[8.1]`.

## Regressões encontradas e corrigidas

1. **Reconfirmação de e-mail (`devise_token_auth` 1.3.0).** O gem renomeou o
   override que força a checagem de mudança de e-mail de
   `will_save_change_to_email?` para `devise_will_save_change_to_email?` — que é
   o hook lido pelo fluxo `reconfirmable` do Devise. Sem tratá-lo, a troca de
   e-mail era gravada na hora: `unconfirmed_email` ficava vazio e nenhum link era
   enviado. `app/models/user.rb` volta a reportar a mudança real nos dois nomes,
   com regressão em `spec/models/user_spec.rb`.
2. **Links de confirmação nos specs.** O ActiveSupport 8.1 passou a omitir o `=`
   de valores nulos em `NilClass#to_query`. Os specs de mailer chamavam
   `Devise::Mailer.confirmation_instructions(registro, nil, {})` e comparavam com
   outro token nulo, então só passavam por coincidência. Agora passam o token real
   e verificam o link de fato. Sem impacto em produção (o Devise sempre passa o
   token).

## Validação

- **Boot:** `zeitwerk:check` "All is good!"; `rails routes` compila; queue adapter
  `ActiveJob::QueueAdapters::SidekiqAdapter`.
- **Preflight (`script/rails_upgrade/preflight.rb`):**
  `EXPECTED_RAILS_VERSION=8.1.4.1 EXPECTED_CONFIG_DEFAULTS=7.0` → **todos PASS,
  0 falhas** (defaults 7.0, sidekiq 7.3.10, `connection_pool` 2.5.5,
  `active_storage.azure_adapter=AzureBlob`, rota do mailer, colunas e configs).
- **RuboCop:** arquivos alterados, **0 ofensas**.
- **Suíte completa — comparação exata base × 8.1:**
  - 8.0.5.2 (base `main`): **13563 exemplos, 14 falhas, 153 pendentes**.
  - 8.1.4.1 (branch): **13563 exemplos, 14 falhas, 153 pendentes**.
  - Diferença 8.1 − base: **vazia** (0 regressões).
  - As 14 falhas são idênticas nas duas versões (slack uploads, instalador de
    deploy, audit log, etc.) e já existiam antes do upgrade.
- **Schema:** `db:schema:dump` só muda o cabeçalho de versão; sem colunas, índices
  ou dados.

## Notas

- `ActiveSupport::Configurable` está deprecado no 8.1 (aviso no boot, origem
  `omniauth-rails_csrf_protection`); precisa ser resolvido antes do Rails 8.2.
- `bundle-audit` (pré-existente, também no `main`): `image_processing 1.12.2` e
  `oauth2 2.0.22` têm avisos críticos e não estão na lista de ignore. Não é
  regressão do upgrade; fica registrado para tratamento próprio.
- Guia de rollout e rollback: `docs/rails_upgrades/8_1.md`.
