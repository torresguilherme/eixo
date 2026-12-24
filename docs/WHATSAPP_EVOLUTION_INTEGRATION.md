# WhatsApp via Evolution API

Chatwoot can connect a WhatsApp inbox through an external [Evolution API](https://doc.evolution-api.com)
instance. Evolution owns the WhatsApp session (instance lifecycle, QR pairing,
connection state and provider events); Chatwoot keeps owning accounts, users,
contacts, conversations, messages, permissions, inboxes and assignment.

Chatwoot never clones or forks Evolution. The integration is a thin adapter that
reuses the existing WhatsApp pipeline.

```
Agent reply ──▶ SendReplyJob ──▶ Whatsapp::SendOnWhatsappService
                                        │ Channel::Whatsapp#send_message
                                        ▼
                        Whatsapp::Providers::EvolutionService
                                        │ HTTP + apikey header
                                        ▼
                                  Evolution API ──▶ WhatsApp
                                        │ webhook (base64 media)
                                        ▼
      POST /webhooks/evolution/:instance_name
                                        │
                        Webhooks::EvolutionEventsJob
                                        ▼
              Whatsapp::IncomingMessageEvolutionService
                                        │
                    shared IncomingMessageBaseService pipeline
```

## Prerequisites

- A reachable Evolution API instance (v2.3.x is the tested contract), configured
  server-side through `EVOLUTION_API_URL` and `EVOLUTION_API_KEY`.
- A URL Evolution can reach for `/webhooks/evolution/...`, exposed to Evolution
  as `FRONTEND_URL` (the same variable the other WhatsApp providers use to build
  their webhook URLs).

### Bundled Evolution services (development)

The Evolution API runs as part of the same compose project as Chatwoot, so a
single `docker compose up` starts everything on one network — there is no
separate stack:

```bash
docker compose up -d
```

This brings up `evolution-api` (with its own `evolution-postgres` and
`evolution-redis`), reachable at `http://localhost:8080`. Configure it with the
`EVOLUTION_*` variables documented in `.env.example`; the defaults are fine for
local development.

Because Evolution joins the Chatwoot network it can reach the app as
`http://rails:3000`, so for local WhatsApp webhooks point `FRONTEND_URL` at an
address Evolution can resolve (`http://rails:3000`), or keep it browser-facing
and expose Chatwoot through a tunnel (ngrok, cloudflared). In production run
Evolution independently (or use a managed service) and protect it behind HTTPS.
Never expose the API key to the browser.

## Creating the inbox

1. Go to **Settings → Inboxes → Add Inbox → WhatsApp**.
2. Pick **WhatsApp via QR code**.
3. Enter the inbox name and confirm the risks (`risk_acknowledged: true`, required by the API too). The Evolution **API URL** and **API key** come from
   the deployment (`EVOLUTION_API_URL` / `EVOLUTION_API_KEY`), so the pairing flow
   never asks for them.
4. Submit. Chatwoot creates the Evolution instance, registers the webhook and
   returns a QR code. The WhatsApp phone number is not requested: Evolution only
   reports the paired number once the session is `open`, so Chatwoot captures it
   automatically (`Channel::Whatsapp#sync_evolution_phone_number!`).
5. Scan the QR code from the phone: **WhatsApp → Linked devices → Link a
   device**. The screen polls the instance state and redirects to agent
   assignment once WhatsApp reports the session as `open`.

The API key is stored in `Channel::Whatsapp#provider_config` and is never
serialized back to the browser (`Channel::Whatsapp#provider_config_for_display`
removes `api_key`, `webhook_token` and `api_url`). It is stored as plain JSON in the
database. The generic inbox endpoints refuse to create an Evolution channel or to
change its provider, number or connection data.

## Provider configuration keys

`Channel::Whatsapp#provider_config` for `provider: 'evolution'`:

| Key              | Meaning                                                        |
| ---------------- | -------------------------------------------------------------- |
| `api_url`        | Base URL of the Evolution API instance (from `EVOLUTION_API_URL`) |
| `api_key`        | Evolution global API key (from `EVOLUTION_API_KEY`)            |
| `instance_name`  | Evolution instance name (`chatwoot-<account_id>-<random>`)     |
| `webhook_token`  | Shared secret Chatwoot requires on inbound webhook requests    |
| `connection_state` | Last connection state observed (`open`/`connecting`/`close`) |
| `connection_state_at`, `connection_reason` | When it was observed and the reason code Evolution sent |

## Outbound (Chatwoot → WhatsApp)

`SendReplyJob` routes `Channel::Whatsapp` replies to
`Whatsapp::SendOnWhatsappService`, which calls `channel.send_message`, delegating
to `Whatsapp::Providers::EvolutionService`:

- text → `POST /message/sendText/{instance}`
- media → `POST /message/sendMedia/{instance}` (URL or base64 payload)
- interactive buttons/list → `POST /message/sendButtons` / `sendList`
- templates → rendered as plain text (`send_template`), since Baileys has no
  template concept.

The provider message id (`data.key.id`) is persisted as the message `source_id`
so status updates can be matched later.

## Inbound (WhatsApp → Chatwoot)

Evolution is registered with `base64: true` and `byEvents: false` — the field
names in Evolution's `InstanceDto.webhook` (the API echoes them back as
`webhookBase64`/`webhookByEvents`). `base64: true` is what makes inbound media
arrive inline, and Evolution pushes events to

```
POST {FRONTEND_URL}/webhooks/evolution/{instance_name}?webhook_token={token}
```

Because Evolution inboxes are created before the number is known, the channel is
addressed by its instance name rather than the phone number.

`Webhooks::EvolutionController`:

1. resolves the channel by instance name and requires `provider == 'evolution'`;
2. compares `webhook_token` with `ActiveSupport::SecurityUtils.secure_compare`
   (constant time) and rejects missing/blank tokens with `401`;
3. enqueues `Webhooks::EvolutionEventsJob` and returns `200`.

The job routes:

| Event               | Action                                                     |
| ------------------- | ---------------------------------------------------------- |
| `messages.upsert`   | inbound message (skipped when `key.fromMe`)                |
| `messages.update`   | delivery/read status → `Messages::StatusUpdateService`     |
| `messages.delete`   | deleted "for everyone" → empties the stored message        |
| `connection.update` | persists `connection_state` (captures number when `open`)  |
| `qrcode.updated`    | keeps `connection_state` at `connecting`                   |

`Whatsapp::IncomingMessageEvolutionService` adapts the Evolution payload to the
Meta-style shape the shared pipeline expects and decodes inline base64 media into
a `Tempfile`, so contact/conversation resolution, dedup locking and identifier
sync are identical to the other WhatsApp providers.

The Evolution message webhook carries only the contact's own `pushName`, so a
contact that is not saved on the operator's phone arrives titled with its phone
number and without a picture. After resolving a contact, the adapter looks the
number up through `POST /chat/fetchProfile/{instance}` and backfills the saved
name (only while the contact still shows the phone number, so an operator-set
name is never overwritten) and the profile picture through the shared
`Avatar::AvatarFromUrlJob`. The lookup is throttled to one per contact per
`PROFILE_SYNC_WINDOW` (10 minutes), tracked in `contact.additional_attributes`, so
message throughput does not turn into one profile request per message.

## Security and multi-tenancy

- The Evolution API key and webhook token are stored server-side and removed from
  API responses (`provider_config_for_display`).
- Inbound webhooks are authenticated by a per-channel random token compared in
  constant time; there is no unauthenticated webhook path.
- Inbound channels are resolved by their unique Evolution instance name, and the
  instance-creation endpoint is admin-only and account-scoped
  (`Api::V1::Accounts::Evolution::InstancesController`).
- The Evolution API key is never written to logs.

## Failures and duplicates

- Every request has a timeout. When a send gets no answer, the message is marked as
  failed instead of being retried, because the server may already have delivered it.
- A 401 close means the session was logged out; a 403 means WhatsApp denied access,
  and EIXO pauses the inbox. See
  [WHATSAPP_CONSENTIMENTO_E_CONTROLES.md](WHATSAPP_CONSENTIMENTO_E_CONTROLES.md).

## Limitations

- **Baileys / WhatsApp Web engine only.** The adapter targets
  `integration: WHATSAPP-BAILEYS`. Meta Cloud API (`WHATSAPP-BUSINESS`) is not
  claimed to be compatible.
- **Templates** are sent as plain text; WhatsApp message templates (HSM) do not
  exist in the Baileys engine.
- **Voice calling** and other Meta-only features are not supported.
- Real-world validation requires a scanned, authenticated QR session against a
  live Evolution API instance, which cannot be performed in CI. The HTTP contract
  (instance create, QR/connect, connection state, webhook registration, delete)
  was exercised against a live Evolution API v2.3.7 server; inbound/outbound
  parsing and webhook authentication are covered by specs.
