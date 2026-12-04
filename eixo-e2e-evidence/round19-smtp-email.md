# Rodada 19 — SMTP e envio de e-mail no EIXO

Data: 2026-12-04 · Stack de teste `eixoot_modtest` · `http://localhost:3100`

Pergunta do usuário: **o sistema aceita configurar um e-mail SMTP para envios
(propostas, agendas, mensagens etc.)?**

Resposta curta: **aceita envio por SMTP, mas não existe tela de admin para o SMTP
global** — ele vem de variáveis de ambiente. Existe tela de SMTP por caixa de
entrada, mas ela só aparece para **canais de e-mail** e serve para responder
conversas de e-mail. **Propostas e Agenda não enviam e-mail** hoje.

---

## 1. Como o envio de e-mail funciona

### 1.1 SMTP global (notificações do sistema) — só por variáveis de ambiente

`config/initializers/mailer.rb` monta o SMTP inteiro a partir de `ENV`:

| Variável | Papel |
| --- | --- |
| `SMTP_ADDRESS` | host do SMTP. **Se ficar vazio, cai em `sendmail`** (`postfix`), que não existe na imagem → envio falha. |
| `SMTP_PORT` | porta (default 587) |
| `SMTP_USERNAME` / `SMTP_PASSWORD` | credenciais |
| `SMTP_AUTHENTICATION` | `plain`/`login`/`cram_md5` |
| `SMTP_DOMAIN` | domínio HELO |
| `SMTP_ENABLE_STARTTLS_AUTO` / `SMTP_SSL` / `SMTP_TLS` | criptografia |
| `SMTP_OPENSSL_VERIFY_MODE` | verificação do certificado |
| `SMTP_OPEN_TIMEOUT` / `SMTP_READ_TIMEOUT` | timeouts |
| `MAILER_SENDER_EMAIL` | remetente (`Nome <email>`), default de código `EIXO <no-reply@example.com>` |

Não há página no Super Admin para esses campos. A tela **Super Admin → Configurações
→ E-mail** (`/super_admin/app_config?config=email`) só gerencia **entrada** e
**limites**, não o SMTP (`app/controllers/super_admin/app_configs_controller.rb`,
chave `email` = `MAILER_INBOUND_EMAIL_DOMAIN`, `ACCOUNT_EMAILS_LIMIT`,
`ACCOUNT_EMAILS_PLAN_LIMITS`).

### 1.2 SMTP por caixa de entrada (canais de e-mail)

`Channel::Email` guarda `smtp_enabled`/`smtp_address`/`smtp_port`/`smtp_login`/
`smtp_password`/`smtp_domain`/criptografia/`smtp_authentication`
(`app/models/channel/email.rb`) e o `ConversationReplyMailerHelper#set_delivery_method`
usa essas credenciais para enviar a resposta da conversa. A tela só é renderizada
quando o inbox é de e-mail (`ConfigurationPage.vue`, `v-else-if="isAnEmailChannel"`):
`app/javascript/dashboard/routes/dashboard/settings/inbox/SmtpSettings.vue`
(evidência: `round19-smtp-inbox-config.png`).

### 1.3 Quais recursos enviam e-mail

Enviam e-mail hoje (mailers): resposta de conversa de e-mail, transcrição de
conversa, notificações para agentes (nova conversa/atribuição), notificações para
administradores (integrações/canais/conta), verificação de dispositivo (Enterprise),
verificação de e-mail do Captain, conclusão de importação/exportação, e o
"e-mail de teste" do Super Admin.

**Não enviam e-mail:**
- **Propostas** (`enterprise/app/controllers/api/v1/accounts/proposals_controller.rb`)
  — não há mailer; a proposta vira PDF + link público e é compartilhada pelo
  WhatsApp (`SendRecordDialog.vue`).
- **Agenda** (`CalendarEvent`) — sincroniza com o Google Calendar (quando conectado)
  e notifica no app; não dispara e-mail.
- **Mensagens de WhatsApp** — saem pela Evolution API, não por SMTP.

## 2. Prova de runtime (SMTP → MailHog)

Há um MailHog na stack (`eixoot_modtest-mailhog-1`, SMTP `mailhog:1025`, UI `:8125`).
O container Rails está com `SMTP_ADDRESS=` **vazio** → `delivery_method=:sendmail`,
e o envio falha por não existir `/usr/sbin/sendmail`.

Execução dentro do container (`rails runner`):

```
delivery_method=:sendmail
--- attempt 1: current config ---
RESULT: error Mail::Sendmail::DeliveryError: Delivery failed with exitstatus 1
--- attempt 2: SMTP -> mailhog:1025 ---
RESULT: delivered (mailhog)
```

Consulta ao MailHog do stack (`http://mailhog:8025/api/v2/messages`):
`total=1`, mensagem com `From: Chatwoot <accounts@chatwoot.com>` e assunto
`Test email from EIXO support`. Ou seja, **quando o SMTP é apontado corretamente, o
e-mail sai**; o remetente e o assunto ainda carregam resíduo de marca/idioma (ver §4).

> No `.env` de teste, `MAILER_SENDER_EMAIL=Chatwoot <accounts@chatwoot.com>` (default
> antigo). O default de **código** já é `EIXO <no-reply@example.com>`; como o `.env`
> tem precedência, o remetente em execução fica "Chatwoot". Trocar a variável e
> recriar o container resolve.

## 3. Como configurar (produção)

```env
SMTP_ADDRESS=smtp.seuprovedor.com
SMTP_PORT=587
SMTP_USERNAME=seu-usuario
SMTP_PASSWORD=sua-senha
SMTP_AUTHENTICATION=login
SMTP_DOMAIN=seu-dominio.com
SMTP_ENABLE_STARTTLS_AUTO=true
MAILER_SENDER_EMAIL=EIXO <nao-responder@seu-dominio.com>
```

Depois do `.env`, é preciso **recriar** os containers web/worker (as variáveis são
lidas no boot) — `docker compose up -d --force-recreate rails sidekiq`. Para e-mail
por canal (caixa de entrada), basta configurar o SMTP no próprio inbox, sem recriar.

## 4. Defeitos encontrados e corrigidos

### 4.1 Super Admin → Configurações dava erro 500

`app/views/super_admin/settings/show.html.erb` comparava
`user_count > ChatwootHub.pricing_plan_quantity`. O Hub pode devolver a quantidade
como **string** (`INSTALLATION_PRICING_PLAN_QUANTITY = "100"`), e
`Integer > String` levanta `ArgumentError` — derrubando a página inteira (que é a
porta de entrada para configurar o E-mail no Super Admin).

Correção (`lib/chatwoot_hub.rb`): normalizar `pricing_plan_quantity` para Integer.

```ruby
def self.pricing_plan_quantity
  return 0 unless ChatwootApp.enterprise?

  InstallationConfig.find_by(name: 'INSTALLATION_PRICING_PLAN_QUANTITY')&.value.to_i
end
```

Regressão: `spec/controllers/super_admin/settings_controller_spec.rb`
(`GET /super_admin/settings` com plano enterprise e quantidade `"100"`).
Verificação negativa: com a implementação antiga, as 2 especificações **falham**
(500); com o fix, passam. O mesmo método alimenta
`Enterprise::Concerns::User#ensure_installation_pricing_plan_quantity`.

### 4.2 Título da aba do Super Admin com "Chatwoot"

`app/views/layouts/super_admin/application.html.erb` usava `application_title`
(helper do Administrate = `Rails.application.class.module_parent_name.titlecase` →
`Chatwoot`), então as abas apareciam como `Dashboard - Chatwoot` e
`Configure Settings - Email - Chatwoot`. A página de login já usava o nome da
instalação; o layout interno não.

Correção: usar o mesmo padrão localizado de `_brand.html.erb`/`_standalone.html.erb`:

```erb
<title><%= content_for(:title) %> - <%= GlobalConfig.get_value("INSTALLATION_NAME").presence || "EIXO" %></title>
```

Coberto pelo segundo exemplo novo da spec de settings (não contém `- Chatwoot</title>`).

## 5. Validação

- `spec/lib/chatwoot_hub_spec.rb` + `spec/controllers/super_admin/settings_controller_spec.rb`
  → **16 exemplos, 0 falhas** (5 novos).
- Verificação negativa: sem o fix de `pricing_plan_quantity`, os 2 exemplos de
  `GET /super_admin/settings` **falham** (página de exceção 500).
- RuboCop nos 3 arquivos Ruby: **sem ofensas**.
- SMTP→MailHog: mensagem entregue (`total=1`).
- GUI após restart (container Rails em `afdf8520`): **Super Admin → Configurações
  carrega (200)** com título de aba `Settings - EIXO`, `Dashboard - EIXO` e o card
  **Email** acessível; nenhum `- Chatwoot` no título. (Único erro de console:
  `/packs/js/sdk.js` 404, pré-existente e fora do escopo.)
- Inbox de e-mail de teste criado para a verificação: `E-mail Secretaria (teste SMTP)`
  (id 452, `secretaria@aurora.exemplo.com.br`) — mantido.
- Nenhum rebuild de imagem; apenas restart/recreate dos containers.

## 6. Testes de ponta a ponta executados (rodada 19b)

A prova da §2 foi só um `rails runner`. Nesta rodada o SMTP do stack de teste foi
**de fato configurado** e o envio foi exercitado **pela GUI**, com entrega
confirmada no MailHog.

### 6.1 Configuração aplicada no stack de teste

No `.env` (untracked, ambiente de teste):

```env
SMTP_ADDRESS=mailhog
SMTP_PORT=1025
MAILER_SENDER_EMAIL=EIXO <no-reply@aurora.exemplo.com.br>
```

`rails` e `sidekiq` foram **recriados** (`docker compose up -d --force-recreate`)
para reler as variáveis. Confirmado no container:

```
delivery_method=:smtp
smtp_address="mailhog"
from="EIXO <no-reply@aurora.exemplo.com.br>"
```

### 6.2 Defeito bloqueante: Sidekiq subia com gems faltando

O envio da transcrição pela GUI enfileirou `ActionMailer::MailDeliveryJob`, mas o
job nunca rodava: o container `sidekiq` morria no boot.

```
bundler: failed to load command: sidekiq
Could not find matrix-0.4.3, prawn-2.4.0, prawn-table-0.2.2,
pdf-core-0.9.0, ttfunk-1.7.0 in locally installed gems (Bundler::GemNotFound)
```

As gems `prawn/pdf` (usadas pelo módulo de **Propostas**) não estão na imagem-base:
o entrypoint do Rails roda `bundle install`, o do Sidekiq **não**. Correção no
`docker-compose.modtest.yaml` (arquivo local do ambiente de teste, não versionado):

```yaml
command: ["sh", "-c", "bundle check || bundle install; exec bundle exec sidekiq -C config/sidekiq.yml"]
```

Depois disso o Sidekiq sobe e processa a fila (jobs agendados, IMAP, monitores
etc.). **Sem sidekiq, nenhum e-mail assíncrono (transcrição, notificações) sai** —
e os webhooks da Evolution também param.

### 6.3 Teste 1 — mailer do sistema (`rails runner`)

`EmailDeliveryTestMailer.delivery_test('secretaria@aurora.exemplo.com.br', ...)`:
entregue no MailHog com `From: EIXO <no-reply@aurora.exemplo.com.br>`.

### 6.4 Teste 2 — transcrição pela GUI

Fluxo real: conversa `#18` → **Mais ações → Enviar Transcrição → outro endereço →
`secretaria@aurora.exemplo.com.br` → Enviar**. O modal é pt-BR
(`round19-transcript-modal.png`), envia `POST /conversations/18/transcript`,
enfileira `ActionMailer::MailDeliveryJob` e o Sidekiq entrega. Resultado no
MailHog: `Subject = [#18] Transcrição da conversa` (pt-BR).

Antes da correção, o `From` era `Agente E2E de Teste 1 <accounts@chatwoot.com>`:
para **caixas não-email**, o `Email::FromBuilder` usa o `support_email` **da
conta**. A conta 1 ("Aurora Ambientes", usada pelo E2E) tinha esse campo gravado
como `Chatwoot <accounts@chatwoot.com>` — resíduo de marca que a Frente 1 (rodada
16) não pegou, porque as contas 2 e 736 caem no fallback do env (`EIXO ...`).

Correção (dado da conta 1, ambiente de teste): `support_email` →
`EIXO <no-reply@aurora.exemplo.com.br>`. Reenvio confirmou o novo `From` no MailHog.

### 6.5 Total de mensagens no MailHog ao final

```
total=4
- From=Agente E2E de Teste 1 <no-reply@aurora.exemplo.com.br>  To=secretaria@...  [#18] Transcrição da conversa
- From=Agente E2E de Teste 1 <accounts@chatwoot.com>           To=secretaria@...  [#18] Transcrição da conversa   (antes do ajuste)
- From=EIXO <no-reply@aurora.exemplo.com.br>                    To=secretaria@...  Test email from EIXO support
- From=Chatwoot <accounts@chatwoot.com>                         To=eixo-smtp-test@example.com  Test email from EIXO support
```

## 7. Observações e achados (avaliar correção)

- **Sem tela de admin para SMTP global** (env-only, herdado). Dá para expor uma
  tela em Super Admin, se desejado.
- **Propostas/Agenda não enviam e-mail** (compartilham por WhatsApp / notificam no
  app / sincronizam com Google Calendar).
- **`support_email` da conta não é editável na GUI** nesta configuração: o campo
  "E-mail de Suporte" em *Configurações → Conta* só aparece com o recurso de
  inbound/custom reply e-mail habilitado, e o Super Admin não expõe o campo. É ele
  que define o `From` dos e-mails do sistema para caixas não-email. Hoje só dá para
  ajustar por API/baixo nível. **Candidato a tela no Super Admin.**
- **`DEFAULT_LOCALE=pt_BR` não vira `I18n.default_locale`.** O env é aplicado
  **por requisição** (`SwitchLocale`); mailers em background sem locale explícito
  caem em `:en`. Por isso o e-mail de teste do Super Admin sai em inglês
  (`Test email from EIXO support`); o de transcrição sai em pt-BR porque o mailer
  usa o locale da conta/contato. O super admin também não tem campo `locale`.
  O e-mail de teste, porém, só existe com o recurso SES (`Email::SesSuppressionService`),
  indisponível em SMTP simples — impacto real baixo.
- **Resíduo de marca em dados legados** (ex.: conta 1 `support_email`) não é coberto
  por correções de código; vale um seed/onboarding que já crie com EIXO.

## 8. Commits

- `c8514738a` fix(super-admin): normalize plan quantity and brand console title
- `afdf8520c` docs(e2e): record round 19 SMTP findings
- `db62fbbe2` docs(e2e): record round 19 SMTP GUI validation
- `docs(e2e): record round 19 SMTP end-to-end send tests`
