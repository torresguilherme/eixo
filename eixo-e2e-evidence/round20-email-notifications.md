# Rodada 20 — Envio de e-mail: tela de SMTP, Proposta e lembrete de Agenda

Data: 2026-12-04 · Stack de teste `eixoot_modtest` · `http://localhost:3100`

Continuação da [rodada 19](round19-smtp-email.md). O usuário pediu para implementar
e testar três recursos de envio de e-mail:

1. **Tela de SMTP global no Super Admin** — configurar o servidor SMTP pela
   interface, sem depender só de variáveis de ambiente.
2. **Enviar Proposta por e-mail** — disparar o documento da proposta ao e-mail do
   contato.
3. **Lembrete de Agenda por e-mail** — avisar contatos/profissionais sobre
   compromissos da Agenda.

---

## Task A — Tela de SMTP global no Super Admin

### A.1 O que foi feito

- **`app/services/global_smtp_config.rb`** (novo): resolve a configuração SMTP a
  partir do `InstallationConfig` (banco) e cai para as variáveis de ambiente.
  - `database_configured?` → verdadeiro só quando o endereço veio do banco.
  - `delivery_options` monta `address/port/user_name/password/domain/authentication/
    enable_starttls_auto/openssl_verify_mode/open_timeout/read_timeout`.
  - `sender_email` → `MAILER_SENDER_EMAIL` (banco > env).
- **`app/mailers/application_mailer.rb`**: o método `mail` agora funde
  `global_mail_overrides` (SMTP do banco + remetente) em todo e-mail. E-mails que já
  definem o próprio `delivery_method` (SMTP por caixa de entrada/OAuth) continuam
  vencendo, porque os cabeçalhos específicos são aplicados por último. No ambiente
  de teste o override é ignorado, mantendo os specs isolados.
- **`config/installation_config.yml`**: novas chaves `SMTP_ADDRESS`, `SMTP_PORT`,
  `SMTP_DOMAIN`, `SMTP_USERNAME`, `SMTP_PASSWORD` (secret), `SMTP_AUTHENTICATION`
  (select), `SMTP_ENABLE_STARTTLS_AUTO` (boolean), `SMTP_OPENSSL_VERIFY_MODE`
  (select) e `MAILER_SENDER_EMAIL`.
- **`app/controllers/super_admin/app_configs_controller.rb`**: grupo `smtp` em
  `CONFIG_MAPPING` (o mapa foi extraído para uma constante para não estourar o
  limite de tamanho do método).
- **`app/helpers/super_admin/features.yml`** + **`navigation_helper.rb`**: página
  "SMTP" no grupo *Channels* das configurações do Super Admin.
- **`app/views/super_admin/app_configs/show.html.erb`**: os campos ganharam
  `autocomplete` para evitar que o gerenciador de senhas do navegador preencha o
  usuário/senha do Super Admin nos campos de SMTP.

### A.2 Como funciona

Prioridade: **banco (Super Admin) > variável de ambiente**. Como o
`InstallationConfig` limpa o cache (`after_commit :clear_cache`), a mudança vale
**na hora**, sem recriar contêineres — diferente do SMTP só-ENV da rodada 19.

### A.3 Validação pela GUI (Super Admin)

1. Login em `/super_admin` (`john@acme.inc`).
2. **Configurações → Canais → SMTP** (`/super_admin/app_config?config=smtp`).
3. Preenchido: `SMTP_ADDRESS=mailhog`, `SMTP_PORT=1025`,
   `Sender Email=EIXO Teste UI <no-reply@ui.exemplo.com.br>`; salvo.
4. Flash: **"Smtp settings updated successfully"** (sem aviso de restart).
5. Banco confirmado:

   ```
   SMTP_ADDRESS=mailhog  SMTP_PORT=1025  SMTP_USERNAME=""  SMTP_PASSWORD=""
   MAILER_SENDER_EMAIL="EIXO Teste UI <no-reply@ui.exemplo.com.br>"
   database_configured?=true
   ```

6. Envio real (`EmailDeliveryTestMailer`) → entrega no MailHog com
   `From: EIXO Teste UI <no-reply@ui.exemplo.com.br>`, provando que o valor do
   **banco venceu o env** (`EIXO <no-reply@aurora.exemplo.com.br>`).

Evidência: [`round20-smtp-admin.png`](round20-smtp-admin.png).

### A.4 Testes automatizados

`spec/services/global_smtp_config_spec.rb`,
`spec/controllers/super_admin/app_configs_controller_smtp_spec.rb`,
`spec/mailers/application_mailer_spec.rb` — 22 exemplos, 0 falhas; RuboCop limpo.
Bateria ampla de Super Admin/config: 59 exemplos, 0 falhas.

### A.5 Achado / endurecimento

Ao abrir a página, o Chrome **autopreencheu** o usuário e a senha do formulário com
as credenciais do Super Admin salvas no navegador — se o operador clicasse "salvar"
sem limpar, a senha do console viraria a senha SMTP. Corrigido com
`autocomplete="new-password"`/`off` nos campos.

---

## Task B — Enviar Proposta por e-mail

### B.1 O que foi feito

- **`enterprise/app/mailers/proposal_mailer.rb`** (novo): `proposal_email(proposal,
  recipient_email, message, subject)`.
  - Remetente com o **nome da conta** + e-mail do `GlobalSmtpConfig` (banco > env),
    reaproveitando `branded_from_address` (movido para o `ApplicationMailer`).
  - Anexa o **PDF** gerado por `Proposals::PdfGenerator` e inclui o **link público**.
  - `subject`/`message` opcionais, com fallback de i18n.
- **`enterprise/app/views/proposal_mailer/proposal_email.liquid`** (novo): template
  Liquid (views Enterprise resolvem **sem** o prefixo `mailers/`).
- **`.../api/v1/accounts/proposals_controller.rb`**: ação `email` (membro
  `POST proposals/:id/email`), permitindo `params[:email]` como **override** do
  destinatário; `422` quando o contato não tem e-mail e nenhum foi informado.
- **`.../policies/proposal_policy.rb`**: `email?` (admin/agente).
- **i18n** backend (`proposals.{en,pt_BR}.yml`) e frontend (`proposals.json`).
- **Frontend**: `ProposalsAPI.sendEmail`, store `sendEmail` + flag `sendingEmail`,
  `ProposalEmailDialog.vue`/`ProposalEmailForm.vue` e botão no detalhe da proposta.

### B.2 Validação pela GUI

Proposta **4** "Proposta E2E - Validação Real" (`#ORC-20261203-3820`, contato
`mariana@souzainteriores.com.br`) em `/app/accounts/1/proposals/4`:

1. Botão **"Enviar por e-mail"** abre o diálogo já com o destinatário preenchido.
2. Alerta de sucesso **"E-mail da proposta enviado"**.
3. MailHog recebeu:

   ```
   From:    Aurora Ambientes <no-reply@ui.exemplo.com.br>
   To:      mariana@souzainteriores.com.br
   Subject: Proposta ORC-20261203-3820 - Aurora Ambientes
   Tipo:    multipart/mixed
   Anexo:   application/pdf; filename=ORC-20261203-3820.pdf
   Corpo:   link público da proposta
   ```

Evidência: [`round20-proposal-email.png`](round20-proposal-email.png).
Specs: `spec/enterprise/mailers/proposal_mailer_spec.rb` + adições no
`proposals_controller_spec.rb` → verdes; RuboCop e Prettier limpos.
Commit: `5dd4cf119` (`feat(proposals): send proposal by email with PDF`).

---

## Task C — Lembrete de Agenda por e-mail

### C.1 O que foi feito

- **Migration `20261204033528_add_reminder_to_calendar_events.rb`**: colunas
  `reminder_minutes_before` (int) e `reminder_sent_at` (datetime).
- **`enterprise/app/models/calendar_event.rb`**:
  - `REMINDER_MINUTES = [15, 30, 60, 120, 1440]` com validação de inclusão.
  - `scope :pending_reminders` (agendado + contato + antelação, ainda não avisado).
  - `#reminder_due?(now)` — verdadeiro quando a antelação chegou e o evento ainda
    não começou.
  - `before_save`: reagendar (ou mudar a antelação) **zera** `reminder_sent_at`,
    permitindo um novo lembrete.
- **`enterprise/app/mailers/calendar_event_mailer.rb`** + view
  `enterprise/app/views/calendar_event_mailer/reminder.liquid`: e-mail para o
  **e-mail do contato**, remetente com o nome da conta, horário renderizado no
  `reporting_timezone` da conta quando configurado (senão UTC) — para bater com o
  que a equipe vê na agenda.
- **`enterprise/app/jobs/calendar/send_event_reminders_job.rb`** (novo): lote
  limitado (500), enfileira `deliver_later` e carimba `reminder_sent_at`
  (**idempotente**). Chamado no tick de 5 min já existente
  (`TriggerScheduledItemsJob`).
- Controller (`permit` de `reminder_minutes_before`) + jbuilder expõem os campos.
- **Frontend**: seletor **"Lembrete por e-mail"** no formulário da Agenda
  (`CalendarEventForm.vue`, `constants.js`) e i18n `en`/`pt_BR`.

### C.2 Validação pela GUI (ponta a ponta)

1. Agenda → **Novo evento** "Lembrete E2E - Retorno de avaliação", contato
   **Mariana Souza** (`mariana@souzainteriores.com.br`), início dentro da janela e
   **"1 hora antes"**; salvo e listado como *Agendado*.
2. Banco confirmado: `lead=60`, `sent=nil`, `due_now=true`.
3. Job de lembrete executado → **MailHog total 6 → 7**:

   ```
   From:    Aurora Ambientes <no-reply@ui.exemplo.com.br>
   To:      mariana@souzainteriores.com.br
   Subject: Lembrete de agendamento: Lembrete E2E - Retorno de avaliação
   Corpo:   Appointment/Compromisso, When, Where (Rua das Flores, 100),
            descrição (Confirmar presença...) e fecho
   ```

4. **Idempotência**: segunda execução não reenviou (total continuou **7**) e o
   carimbo `reminder_sent_at` ficou gravado (`due_now=false`).
5. **Caminho real de produção**: com o evento rearmado, o tick agendado
   `TriggerScheduledItemsJob` enfileirou `Calendar::SendEventRemindersJob` (visto
   no log do Sidekiq) → `CalendarEventMailer` → **MailHog 8**.

Evidência: [`round20-calendar-reminder.png`](round20-calendar-reminder.png)
(formulário de edição com o lembrete "1 hora antes" selecionado).

### C.3 Testes automatizados

- Focados (modelo, job, mailer, controller, `proposal_mailer`,
  `application_mailer`, `schedule`): **59 exemplos, 0 falhas**; RuboCop limpo.
- Complementares (`trigger_scheduled_items`, política/conexão do Calendar, job do
  Pix): **16 exemplos, 0 falhas**.
- Frontend: ESLint **0 erros** (avisos `no-dynamic-keys` no mesmo padrão dos
  selects já existentes de Tipo/Status) e Prettier limpo.

### C.4 Ajuste durante a validação

O primeiro envio saiu com o horário em **UTC** (o `Time.zone` do app), enquanto a
tela mostra o horário local do navegador. Passou a usar o
**`reporting_timezone` da conta** quando definido (e UTC como padrão), com specs
para os dois casos. A conta de teste **1** não tem fuso configurado, então segue
em UTC — configurar o fuso da conta alinha o e-mail à agenda.
