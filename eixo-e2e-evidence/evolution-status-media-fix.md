# Evolution (WhatsApp não oficial) — status de entrega/leitura e envio de mídia

Ambiente: instância isolada `eixoot_modtest` (app `http://localhost:3100`, números de teste
61 99187 0277 / 61 98549582). Inbox **Teste 1** (id 180, channel 134, instância Evolution
`chatwoot-1-719f001c`, conexão `open`).

## Bug 1 — status travado em `sent` (nunca vira `delivered`/`read`)

**Sintoma:** mensagens enviadas pelo Chatwoot ficavam sempre em `sent`; o "lido" no celular
não atualizava o status; "apagar para todos" também não funcionaria.

**Causa raiz:** a Evolution v2.3.x envia os eventos `messages.update`/`messages.delete` com o
id da mensagem de forma **plana** (`data.keyId`), enquanto o job lia `data.key.id`.
O `source_id` ficava vazio e nenhum status era aplicado.

```json
{ "event": "messages.update",
  "data": { "keyId": "3EB04D21...", "fromMe": true, "status": "DELIVERY_ACK" } }
```

**Correção** (`app/jobs/webhooks/evolution_events_job.rb`): helper `message_source_id` que lê
`key.id` (upsert) ou `keyId` (update/delete).

## Bug 2 — envio de mídia falhava (`caption`/`Owned media`)

**Sintoma:** anexar imagem/PDF no Chatwoot → "Falha ao enviar".

**Causa raiz (duas):**
1. O provider enviava `media: attachment.download_url` (URL interna
   `http://rails:3000/...`). A Evolution valida com `isURL`, que exige host com TLD — `rails`
   não tem — então responde `400 {"error":"Bad Request","response":{"message":["Owned media must be a url or base64"]}}`.
2. Mesmo com mídia válida, o `caption` era enviado como `null` quando não havia texto, e a
   Evolution rejeita: `"caption is not of a type(s) string"`.

Além disso, a resposta de erro da Evolution tem `error` como **string**, e o módulo Enterprise
`Whatsapp::Providers::BaseService#parsed_error` chamava `.dig` nela → `NoMethodError`, mascarando
o erro real.

**Correção:**
- `app/services/whatsapp/providers/evolution_service.rb`: `send_attachment_message` envia
  `media` em **base64** (`attachment.file.blob.open`), e inclui `caption` só quando há texto.
- `extract_error_message` passou a lidar com `error` string e `response.message` em array.
- `enterprise/app/services/enterprise/whatsapp/providers/base_service.rb`: `parsed_error`
  só faz `dig` quando `error` é Hash.

## Evidência E2E (verificado ao vivo)

| Direção | Conteúdo | Resultado |
|---|---|---|
| Entrada | texto do celular | aparece em tempo real (conversa 76) |
| Saída | texto | `delivered` (antes ficava `sent`) |
| Saída | imagem + legenda | `delivered`, `source_id` definido |
| Saída | PDF (documento) | `delivered` |
| Saída | áudio (ogg) | enviado, `source_id` definido |

## Testes

- `bundle exec rspec spec/jobs/webhooks/evolution_events_job_spec.rb` → 12 exemplos, 0 falhas
- `bundle exec rspec spec/services/whatsapp/providers/evolution_service_spec.rb` → 12 exemplos, 0 falhas
- `spec/enterprise/.../providers/base_service_spec.rb` → cobre `error` como string
- `bundle exec rubocop` nos arquivos alterados → sem ofensas

## Matriz de mídia (verificada ao vivo)

| Direção | Tipo | Resultado |
|---|---|---|
| Entrada | texto | aparece em tempo real |
| Entrada | **áudio (voz)** | recebido, `audio/ogg`, 44 KB (base64 decodificado) |
| Entrada | imagem | recebida, `image/jpeg`, 23 KB |
| Entrada | documento | recebido, `application/pdf` (`pedro.pdf`), 102 KB |
| Saída | texto | `delivered` |
| Saída | imagem + legenda | `delivered` |
| Saída | documento (PDF) | `delivered` |
| Saída | áudio (ogg) | enviado |

## Status de leitura (`read`/lido)

- O código trata corretamente `READ`/`PLAYED` → `read` (provado com webhook de leitura
  sintético: `delivered` → `read` na msg #101).
- **Porém** a Evolution v2.3.7 não repassou nenhum evento de leitura das mensagens enviadas
  pelo dispositivo vinculado nesta sessão: apenas `DELIVERY_ACK` chegou (`messages.update`);
  recibos de leitura chegam à Evolution por `message-receipt.update`, que ela **não** envia
  por webhook (só atualiza o banco interno). Também não há log de recibo de leitura.
- Possíveis causas do lado do WhatsApp: confirmação de leitura desativada no aparelho do
  destinatário, ou comportamento de aparelho vinculado. É uma limitação do provider não
  oficial, não do Chatwoot.

## Mensagens apagadas ("para todos")

- Handler `messages.delete` validado com evento sintético: anexos removidos, `deleted = true`,
  conteúdo substituído pelo placeholder.
- Ajuste: o placeholder agora usa o **locale da conta** (`I18n.with_locale(channel.account.locale)`),
  então em pt_BR mostra "Esta mensagem foi excluída" em vez do inglês.

## Observações

- **CSAT:** não se aplica a inboxes Evolution. Como o provider não tem registro de templates
  (`get_template_status` → `{ success: false }`), o disparo de pesquisa de satisfação é ignorado.
- Baileys (WhatsApp Web não oficial) viola os Termos do WhatsApp e pode banir o número; usar
  número dedicado.
