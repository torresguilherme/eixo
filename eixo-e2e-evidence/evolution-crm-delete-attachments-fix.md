# Evolution — anexos do CRM não abriam e exclusão "para todos" não era capturada

Ambiente: instância isolada `eixoot_modtest` (app `http://localhost:3100`, inbox **Teste 1**,
conversa 76, Evolution `chatwoot-1-719f001c`).

O usuário relatou, na conversa real de WhatsApp:
1. não conseguia **ouvir o áudio** nem **carregar a imagem**;
2. apagar a mensagem **"Zorra"** no celular não refletia no Chatwoot.

## Bug 3 — anexos apontavam para `http://rails:3000` (host interno, inalcançável)

**Sintoma:** `<img>`/`<audio>` do dashboard com `src="http://rails:3000/rails/active_storage/..."`
→ imagem em branco, player não carrega (`readyState: 0`).

**Causa raiz:** o compose de teste usava `FRONTEND_URL=http://rails:3000` para que o container
da Evolution conseguisse chamar o webhook de volta. Mas `FRONTEND_URL` também define
`Rails.application.routes.default_url_options`, que gera as URLs de anexo entregues ao
**navegador**. O navegador não resolve o nome interno `rails`.

**Correção:** separar as duas responsabilidades.
- Novo `EVOLUTION_WEBHOOK_URL` (base usada só para o callback da Evolution), com fallback
  para `FRONTEND_URL`.
- `FRONTEND_URL` volta a ser a URL pública/browser (`http://localhost:3100`).
- Os três composes (`docker-compose.yaml`, `.production`, `.test`) agora injetam
  `EVOLUTION_WEBHOOK_URL=${EVOLUTION_WEBHOOK_URL:-http://rails:3000}`; `.env.example` documenta.

**Verificado ao vivo (após recriar rails/sidekiq):**
```
default_url_options = { host: "http://localhost:3100" }
msg#104 audio file_url = http://localhost:3100/rails/active_storage/... (fetch 200, audio/ogg)
msg#105 pdf   file_url = http://localhost:3100/rails/active_storage/... (fetch 200)
<audio> readyState = 4 (pronto para tocar), erro = null
```
Antes: `src=http://rails:3000/...`, `readyState=0`, sem carga.

## Bug 4 — exclusão "para todos" ignorada (`data.id` plano)

**Sintoma:** apagar a mensagem "Zorra" no WhatsApp não a marcava como apagada no Chatwoot.
Nos logs do Sidekiq o evento `messages.delete` **chegou**, mas com o id em outro formato.

**Causa raiz:** a Evolution envia o id da mensagem de formas diferentes por evento:
- `messages.upsert` → `data.key.id`
- `messages.update` (status) → `data.keyId`
- `messages.delete` → **`data.id`** (campos da chave crus), que o helper não lia.

Payload real capturado:
```json
{"event":"messages.delete","data":
  {"remoteJid":"219163809325243@lid","remoteJidAlt":"556185495829@s.whatsapp.net",
   "fromMe":false,"id":"3ACE092B13AEE92DCFB3","addressingMode":"lid","status":"DELETED"}}
```

**Correção** (`app/jobs/webhooks/evolution_events_job.rb`): `message_source_id` agora lê
`key.id` → `keyId` → `id`.

**Verificado ao vivo** (replay do payload real da "Zorra"):
```
#108 antes:  deleted=nil,  content="Zorra"
#108 depois: deleted=true, content="Esta mensagem foi excluída"
```

## Testes

- `spec/jobs/webhooks/evolution_events_job_spec.rb` + `spec/services/whatsapp/evolution/channel_creation_service_spec.rb`
  → **20 exemplos, 0 falhas**
- `bundle exec rubocop` nos arquivos alterados → sem ofensas

## Observações

- Evidência complementar em `evolution-status-media-fix.md` (status de entrega, mídia base64,
  localização do placeholder).
- O `read`/lido segue limitado ao provider (a Evolution v2.3.7 não emite
  `message-receipt.update` por webhook).
