# EIXO — rodada 16 (frente 1): marca residual + aviso Evolution

Data: 2026-12-04 · Branch: `main` · Base: `31f974cc1`
Testes na stack `eixoot_modtest` — conta 1 "Aurora Ambientes"
(`pt_BR`, tema escuro, todos os módulos) e console Super Admin.
Dados de teste preservados (inbox 179/180; nada foi limpo).

Objetivo: varrer o que ainda estampava o nome **Chatwoot** em lugares que o
administrador realmente vê (e-mails, links legais, console Super Admin e textos
de integração), sem mexer em identificadores externos nem na atribuição MIT da
landing. A segunda parte da frente — o **aviso de que o Evolution/Baileys é API
não oficial** — já existia e foi confirmada na GUI/idioma.

---

## 1. O que foi corrigido

### 1.1 E-mails transacionais

- Remetente padrão passou de `Chatwoot <accounts@chatwoot.com>` para
  **`EIXO <no-reply@example.com>`** (placeholder neutro) em
  `app/mailers/application_mailer.rb`,
  `app/mailers/conversation_reply_mailer.rb`,
  `app/models/concerns/email_address_parseable.rb` e
  `app/presenters/mail_presenter.rb`.
- `config/initializers/devise.rb` e `.env.example` com o mesmo remetente.
- Templates de exclusão de conta (inatividade / iniciada pelo usuário /
  compliance) usam `global_config['BRAND_NAME']`; os **assuntos** deixaram de
  dizer "Your Chatwoot account…" (`account_notification_mailer.rb`).
- E-mail de confirmação (Devise, OSS e Enterprise) e o layout `mailer/base.liquid`
  passaram a usar o **nome da instalação** como fallback, e não mais `'Chatwoot'`.

### 1.2 Links legais e cadastro

- `TERMS_URL`/`PRIVACY_URL` → `https://github.com/torresguilherme/eixo`
  (`config/installation_config.yml` e
  `enterprise/config/premium_installation_config.yml`).
- `signup.json` (en/pt_BR): `TERMS_ACCEPT` agora interpola `{termsUrl}` /
  `{privacyUrl}`; `Form.vue` monta o link a partir dos parâmetros do `t()`, sem
  substituir literais `chatwoot.com`.

### 1.3 Console Super Admin

- `_brand.html.erb`: nome exibido = `INSTALLATION_NAME` (fallback `EIXO`) e o link
  de versão aponta para o repositório do EIXO, não para `chatwoot/chatwoot`.
- `_standalone.html.erb`: título de aba `SuperAdmin | EIXO`.
- `settings/show.html.erb`: o alerta de configuração premium não mostra mais
  `sales@chatwoot.com` — aponta para o repositório de suporte.
- `users/_more_actions.html.erb`: fallback de marca do diálogo → `EIXO`.

### 1.4 Textos de integração e i18n de backend (`en` + `pt_BR`)

- Descrições de **Cloudflare RealtimeKit**, **Slack** e **Webhooks** e o aviso de
  cabeçalho reservado deixaram de citar "Chatwoot" (agora "a plataforma").
- Super Admin (`internal_description`, `unauthorized_changes`, `refresh_failed`,
  `contact_for_help`) sem marca.

### 1.5 Frontend (rodada anterior, consolidado aqui)

- `ShareModal.vue` (Year in Review): marca via `replaceInstallationName` e arquivo
  `eixo-year-in-review-{year}.png`.
- `signup/Index.vue`: `REGISTER.GET_STARTED` envolto em `replaceInstallationName`.
- Strings sem *wrapper* neutralizadas em `auditLogs`, `helpCenter`, `mfa`,
  `resetPassword` (pt) e `settings` (en/pt).

---

## 2. Aviso Evolution/Baileys (não oficial)

Confirmado que já está na UI e em pt-BR:

- Chave `INBOX_MGMT.ADD.WHATSAPP.EVOLUTION.WARNING`
  (`app/javascript/dashboard/i18n/locale/{en,pt_BR}/inboxMgmt.json`) — texto
  explícito de que a conexão é **não oficial**, via WhatsApp Web, pode violar os
  Termos do WhatsApp e **banir o número**, sem suporte oficial e com recursos
  limitados; recomenda número dedicado e uso por conta e risco.
- Renderizada em
  `.../settings/inbox/channels/EvolutionWhatsapp.vue` (bloco de aviso acima do QR).

---

## 3. Validação

- **RuboCop**: 5 arquivos desta rodada, **0 ofensas**; também limpo nos specs e
  mailers tocados na frente.
- **YAML**: `config/locales/en.yml` e `pt_BR.yml` carregam sem erro.
- **RSpec focado**: `spec/mailers/confirmation_instructions_spec.rb`,
  `spec/enterprise/mailers/devise_mailer_spec.rb`,
  `spec/mailers/email_delivery_test_mailer_spec.rb` e
  `spec/mailers/administrator_notifications` → **59 exemplos, 1 falha**, sendo a
  falha restante **pré-existente de ambiente** (`EmailDeliveryTestMailer` "does not
  send when SMTP is not configured" — `smtp_config_set_or_development?` é `true`
  em `development`). A mesma falha ocorre no commit-base `12f94e6ef`.
- Specs ajustados para não depender da marca/remetente
  (`confirmation_instructions_spec.rb`, `devise_mailer_spec.rb`,
  `account_notification_mailer_spec.rb`, `email_delivery_test_mailer_spec.rb`).

### Falhas pré-existentes de ambiente (não regressão)

Confirmadas também no commit-base `12f94e6ef` (não têm relação com esta frente):
`ConversationReplyMailer` (custom domain / inbox address), `EmailDeliveryTestMailer`
(SMTP), `Captain::EmailVerificationMailer` e `Enterprise::DeviceVerificationMailer`
(SMTP / ActiveJob adapter em ambiente `development`).

---

## 4. Resíduos aceitos / pendências

Mantidos de propósito ou fora do caminho da secretaria:

| Item | Onde | Por quê |
|---|---|---|
| "construído sobre o Chatwoot" | `public/landing/index.html` + `landing.js` | Atribuição **MIT** — manter. |
| `CHANGELOG_API_URL` (`hub.2.chatwoot.com`) | `shared/constants/links.js` | Só usado quando `isOnChatwootCloud && !isACustomBrandedInstance`; **oculto** na EIXO. |
| Links Docs/Changelog do menu de perfil | `SidebarProfileMenu.vue` | `showOnCustomBrandedInstance: false` → **ocultos** na EIXO. |
| SDK Shopify (`baseUrl='https://app.chatwoot.com'`) e `ENABLE_IN_SHOPIFY` | `shopify/extensions/...` / `integrations.json` | Só relevantes para a integração Shopify; **pendência** se a loja Shopify for usada. |
| `helpCenter` en "pointing to chatwoot.help" (CNAME) | `i18n/locale/en/helpCenter.json` | Dica de domínio personalizado; en só aparece em conta en. |
| `support@chatwoot.com` | `app/controllers/public_controller.rb` | **Corrigido depois**: erro de domínio não registrado agora é neutro, sem e-mail da Chatwoot. |
| Corpo do e-mail de teste de SMTP | `mailers/email_delivery_test_mailer/delivery_test.liquid` | **Corrigido depois**: corpo por i18n (`en` + `pt_BR`). |
| Identificadores internos `ChatwootApp`/`ChatwootHub`/`Chatwoot.config` | views/rotas | Nomes de módulo (não renderizam texto de marca). |

---

## 5. Commits (frente 1)

- `1b5bf3445` fix(branding): remove remaining Chatwoot brand from mailers, legal
  links and copy
- `874d72f442` test(mailers): make confirmation spec brand and sender agnostic
- `ab7016d431` test(mailers): make enterprise devise spec brand agnostic
- `f17b2829bc` test(mailers): align account deletion subjects with de-branded copy
- `af7f7b3fe4` fix(branding): purge remaining Chatwoot references from admin
  console, mailers and locales

Base da frente: `31f974cc1` (a frente 2 desta rodada está em
[`round16-proposal-pix-autopay.md`](round16-proposal-pix-autopay.md)).
