# Frente 4 — Enterprise (SSO, auditoria, SLA, backups)

> Estado: **concluída**. 4.1–4.5 entregues.
> Frentes 1–3 concluídas. Esta era a última frente do roadmap de paridade com o Kommo.

## Decisões confirmadas pelo usuário

1. **Destravar via `INSTALLATION_PRICING_PLAN=enterprise`** (caminho oficial do
   upstream para self-host), editável no Super Admin — sem chave/licença EIXO.
2. **Conta nova já nasce com tudo ativado**: todas as features de produto
   ligadas por padrão; o admin desativa o que não quiser. Inclui SAML.
3. **Ordem**: 4.1 → 4.2 → 4.3 → 4.4 → 4.5.
4. **Backups (4.5)**: entrega como **runbook de infra** em
   `docs/BACKUP_RESTORE_RUNBOOK.md` (o export de contatos por conta já existe no
   OSS; ampliar o export fica para frente própria).

## Objetivo

Dor do Kommo: para escalar, o cliente paga plano Enterprise e recebe **login único
(SSO/SAML)**, **trilha de auditoria** (quem mudou o quê), **SLA** por contrato e
**geração de relatórios/backup** dos dados. O EIXO **já tem o código** de SSO,
auditoria, SLA e perfis de acesso — herdado do Chatwoot `enterprise/` — mas ele
está **bloqueado** numa instalação self-host, porque o gating assume uma conta
paga na nuvem do Chatwoot (plano `community` desliga as features premium e o
"paywall" não tem para onde vender). Resultado hoje: o cliente vê a tela, vê
"upgrade", e **não consegue ativar**.

O objetivo da Frente 4 é **destravar o Enterprise no self-host do EIXO de forma
legítima e controlada**, deixando claro para o administrador o que está ligado, e
sem quebrar o comportamento da nuvem.

## Diagnóstico do estado atual (o que já existe)

O que **já está implementado** no fork e **funciona** assim que a feature da conta
está ligada (nenhum código novo é necessário nessas telas):

| Área | Código pronto | Onde | Como destrava hoje |
| --- | --- | --- | --- |
| **SSO/SAML** | `enterprise/models/account_saml_settings.rb`, `saml_settings_controller.rb`, `omniauth_saml.rb`, UI `settings/security/` | portal do admin (`/settings/security`) | feature `saml` na conta + `ENABLE_SAML_SSO_LOGIN` |
| **Auditoria** | `enterprise/models/enterprise/audit_log.rb`, `audit_logs_controller.rb`, UI `settings/auditlogs/` | portal do admin | feature `audit_logs` na conta |
| **SLA** | `enterprise/models/sla_policy.rb`, `applied_sla.rb`, `services/sla/*`, `jobs/sla/*`, UI `settings/sla/` | `/settings/sla` | feature `sla` na conta |
| **Perfis de acesso** | `custom_roles` (feature + policies) | `/settings/customRoles` | feature `custom_roles` na conta |
| **Backups** | **não existe** | — | — |

Como o gating realmente funciona:

1. **Backend** (fonte da verdade): as features são bit-flags por conta em
   `config/features.yml`. As "premium" estão listadas em
   `enterprise/config/premium_features.yml` (`audit_logs`, `sla`, `custom_roles`,
   `saml` etc.).
2. **No plano `community`, `Internal::ReconcilePlanConfigService` desliga todas as
   premium em todas as contas** (rodado pelo `CheckNewVersionsJob`). Ou seja,
   ligar a feature à mão **não gruda**: o job seguinte apaga.
3. **Frontend só lê** `account.features[feature]` (`isCloudFeatureEnabled` =
   `isFeatureEnabledonAccount`). **Não há gate de frontend a mudar** — se a conta
   tem a flag, a tela abre.
4. **Super Admin já permite** editar as features da conta via "Manually Managed
   Features" (`manually_managed_features`, `enterprise/.../super_admin/accounts_controller.rb`).
5. **Paywall self-host**: `BasePaywallModal` mostra "peça ao seu admin" / "faça
   upgrade", mas no self-host **não há caminho de compra** — é um beco sem saída.
6. **pt-BR já existe** para as telas `security` (chaves `SECURITY_SETTINGS.SAML.*`),
   `auditLogs.json`, `sla.json` e `customRole.json` — **diff de chaves: 0 faltando**
   (verificado por parse + flatten dos 4 arquivos) — não é trabalho de tradução.
7. **Gating no frontend é meta de rota + `usePolicy`**, não o router global:
   - **Auditoria, SLA e Perfis** têm `meta.featureFlag` + `installationTypes:
     ['cloud','enterprise']` na rota; a sidebar/command-bar escondem via
     `usePolicy.shouldShow(...)`; e a **página** decide o paywall lendo
     `account.features[feature]`.
   - **Segurança/SAML** é **só admin, sem `featureFlag` na rota** (a página também
     hospeda `EnforceMfa`, que é community). O gate do SAML é **na página**, via
     `usePolicy.shouldShowPaywall('saml')` + `isCloudFeatureEnabled('saml')`.
   - `installationTypes` já inclui **`'enterprise'`** nas rotas de auditoria/SLA/
     perfis — então, se o app se declarar Enterprise, as telas **não** são
     escondidas por tipo de instalação.
8. **Billing é cloud-only** (`billing.routes.js` → só `['cloud']`; `Index.vue`
   redireciona self-host para a home). Ou seja, no self-host o botão "upgrade" do
   paywall **não tem destino** — reforça a necessidade da 4.2.

**Conclusão do diagnóstico:** a Frente 4 **não é construir SSO/auditoria/SLA** —
eles existem. É **destravar e operacionalizar** o Enterprise no self-host.

## Decisões resolvidas (histórico do planejamento)

1. **Como destravar o Enterprise no self-host? → (a) `INSTALLATION_PRICING_PLAN=enterprise`.**
   A instalação se declara Enterprise; o `ReconcilePlanConfigService` para de
   desligar as premium e de reescrever a marca EIXOOT; é o caminho que o próprio
   Chatwoot usa para self-host pago. Não exige infra nova nem chave.
   (b) licença EIXO e (c) sempre-ligado ficaram descartadas por ora.
2. **Backups:** decisão adiada para a 4.5 (runbook de infra recomendado).
3. **Ordem:** 4.1 → 4.2 → 4.3 → 4.4 → 4.5.

## Desenho proposto (uma sub-fase por vez, plano antes de codar)

### 4.1 — Destravar as features premium no self-host — **CONCLUÍDA** (`fb07aa19c`)

Implementado exatamente sobre o caminho oficial, sem tocar no gating da nuvem:

1. **`config/installation_config.yml`**: `INSTALLATION_PRICING_PLAN` passa a ter
   `value: 'enterprise'` e `locked: false` (aparece e é editável no Super Admin →
   Configurações), com `display_title`/`description` em pt-BR. Com o plano
   `enterprise`, o `ReconcilePlanConfigService` **não** desliga as premium e **não**
   reescreve o branding de volta para "Chatwoot". `INSTALLATION_PRICING_PLAN_QUANTITY`
   também ficou editável.
2. **`config/features.yml`**: todas as features de produto passam a `enabled: true`
   por padrão (SLA, auditoria, `audit_log_ip_address`, perfis de acesso, `saml`,
   `disable_branding`, Captain, voz, auto-tradução, advanced search, monitors,
   campaign analytics, company enrichment, CRM pipeline, etc.). Ficaram **desligadas**
   apenas as `deprecated: true` e as `chatwoot_internal` de plumbing (`crm_v2`,
   `reply_mailer_migration`). Efeito: `ACCOUNT_LEVEL_FEATURE_DEFAULTS` herda a lista
   e **toda conta nova nasce com 73 features ligadas**; o admin desativa o que não
   quiser.
3. **`spec/models/account_spec.rb`**: ajustado o default de Captain (agora ligado) e
   incluído `feature_crm_pipeline` no mapa de flags `ext_1` (correção de spec
   pré-existente deixada pela Frente 1).

**Verificação realizada:**
- Probes no app (dev): plano `enterprise`/`locked=false`; reconcile rodado **não
  desligou nada**; conta **nova** criada com **73 features** (incl. `sla`, `saml`,
  `audit_logs`, `custom_roles`, `captain_integration`, `crm_pipeline`).
- Navegador (pt-BR, conta 1): **SLA** ("Acordo de Nível de Serviço"), **Auditoria**
  ("Logs de Auditoria"), **Segurança/SAML SSO** e **Perfis de acesso** ("Funções
  Personalizadas") abrem **sem paywall**; Captain e Empresas no menu.
- **RSpec**: `account_spec.rb` + billing (reconcile/stripe) + `crm/` +
  `featurable_spec` + `config_loader_spec` + super admin/platform accounts = **todos
  passam**. Suíte `spec/enterprise` inteira: 4792 exemplos, **6 falhas todas
  ambientais/pré-existentes** (SAML `FRONTEND_URL` `localhost` vs `0.0.0.0`; contagem
  de auditoria por DB sujo; modelo LLM do `config/llm.yml` do ambiente; `reindex` de
  voz sem OpenSearch).

**Observação de comportamento:** com `pricing_plan != 'community'`, o login passa a
exibir a opção **SAML** (`allowed_login_methods`); sem IdP configurado, o clique leva
à tela de SSO por conta — comportamento Enterprise esperado.

### 4.2 — Paywall self-host coerente

Hoje o `BasePaywallModal` no self-host manda "peça ao admin" mas não diz o que o
admin faz; e no self-host o botão "upgrade" leva a uma tela de billing que
**redireciona de volta para a home** (billing é cloud-only). Ajustes:

1. Quando **não for nuvem**, trocar a mensagem de "faça upgrade" por **"recurso
   Enterprise — fale com quem administra a instalação"**, com o caminho real
   (Super Admin → Conta → Recursos).
2. Garantir que o `shouldShowPaywall` da página reflete a **feature ligada**
   (liga a tela, não o paywall) — comportamento que já existe via
   `account.features[feature]`.
3. Texto pt-BR próprio, sem promessa de compra na nuvem do Chatwoot.

### 4.3 — SSO/SAML guiado (pt-BR)

A tela existe (`security/`), com `SamlSettings`/`SamlInfoSection`/
`SamlAttributeMap` e o paywall `SamlPaywall`. Falta o guia operacional (o Kommo
vende isso como "login único"):

1. Revisar `settings/security/` (SSO/SAML) para o admin ver passo a passo: o que é
   `ACS URL`, `SP Entity ID`, `Metadata URL`, certificado.
2. Garantir que, com a feature `saml` ligada e `ENABLE_SAML_SSO_LOGIN` ativo, a
   página **não** mostra o paywall e o login exibe a opção SAML.
3. Confirmar pt-BR em `SECURITY_SETTINGS.SAML.*` (já completo por chaves).
4. Testes de componente da tela + validação no navegador.

### 4.4 — Auditoria e SLA operacionais (pt-BR)

1. Garantir que, com a feature ligada, as telas `/settings/auditlogs` e
   `/settings/sla` abrem **sem paywall** (`isFeatureEnabledonAccount` true) e em pt-BR.
2. Observação: a coluna de auditoria alterna entre **IP cru** e **localização**,
   conforme a flag `audit_log_ip_address` — decidir se liga por padrão no self-host.
3. Nota: a rota de billing já é cloud-only; nada a fazer além de esconder promessas.
4. Testes/validação no navegador.

### 4.5 — Backups — *(concluída: runbook de infra)*

- **Entrega (a)**: `docs/BACKUP_RESTORE_RUNBOOK.md` — runbook pt-BR com `pg_dump`
  do Postgres (volumes `postgres_data`), backup do `storage/` (anexos
  ActiveStorage, volume `storage_data`), `.env`/segredos, restauração (restore do
  dump + `pgvector` + anexos + reconciliação de `SECRET_KEY_BASE`) e agendamento
  (cron/systemd). Sem código de app.
- **Nota (b)**: o export de **contatos** por conta já existe no OSS
  (`DataExport`, `settings/data/`, gate = administrador, sem paywall). Ampliar o
  export (ex.: conversas) fica como **frente própria**, fora desta entrega.

## Fora de escopo

- Reescrever o gating da nuvem do Chatwoot (não regredir `chatwoot_cloud?`).
- Billing/Stripe self-host (não há cobrança local).
- Desenvolver um provedor SAML próprio (usa OmniAuth já existente).
- Criação do IdP (é do cliente — Azure AD, Okta, Google Workspace).

## Riscos e decisões a resolver

- **Regressão na nuvem**: qualquer mudança no gating deve manter o comportamento
  quando `chatwoot_cloud?`. Testar as duas edições.
- **Reconcile volta a desligar**: se o plano não for `enterprise`, o job apaga as
  flags. A solução precisa ser persistente (plano + config), não um toggle solto.
- **Backup de infra ≠ código**: não confundir "export de dados" com "backup de
  instância"; decidir explicitamente.
- **Telemetria / `hub.2.chatwoot.com`**: o `ChatwootHub` ainda chama a nuvem para
  ping/billing; em self-host com `DISABLE_TELEMETRY` isso é silencioso. Avaliar se
  `pricing_plan=enterprise` dispara chamadas indesejadas.

## Testes previstos

- RSpec: `ReconcilePlanConfigService` (enterprise não desliga; community desliga),
  controllers de SLA/auditoria/SAML com feature ligada (200) e desligada (403/paywall).
- Vitest: telas `security`/`auditlogs`/`sla` renderizam sem paywall com a feature
  ligada e em pt-BR.
- Validação no navegador: ligar a feature no Super Admin e confirmar as telas.
- `bundle exec rubocop`, `npx eslint`, suítes focadas.
