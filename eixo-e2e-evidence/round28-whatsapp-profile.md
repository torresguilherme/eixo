# Rodada 28 — Nome salvo e foto do contato no WhatsApp (Evolution)

**Ambiente:** `eixoot_modtest-rails-1` (`RAILS_ENV=development`, `DEFAULT_LOCALE=pt_BR`) ·
instalação **Enterprise** · inbox WhatsApp com `provider: 'evolution'`.

## Sintoma

Ao conversar com alguém por WhatsApp, o contato aparecia **sem foto e sem o nome
salvo** — na prática, com o telefone (`+55 …`) no lugar do nome.

## Causa

Tudo está no adapter do Evolution, que traduz o webhook para o formato do
pipeline compartilhado do WhatsApp:

- **Foto ausente.** `Whatsapp::IncomingMessageEvolutionService#transformed_params`
  monta `contacts: [{ wa_id:, profile: { name: data[:pushName] } }]` e **nunca
  inclui `avatar_url`**. O pipeline só baixa avatar quando
  `contact_attributes[:avatar_url]` está presente, e apenas na criação do contato
  (`ContactInboxWithContactBuilder#update_contact_avatar`). Telegram, LINE,
  Instagram e Facebook injetam esse `avatar_url`; o Evolution não injetava nada.
- **Nome ausente.** O nome vinha **somente** do `data[:pushName]` do webhook
  `messages.upsert` — o nome que o próprio contato define no perfil do WhatsApp,
  que frequentemente vem vazio (contato não salvo, privacidade, conta business).
  Quando vazio, o helper cai no telefone como nome. O Evolution expõe o perfil
  (nome + foto) em `POST /chat/fetchProfile/{instance}`, que o adapter não chamava.

## Correção

1. `Whatsapp::Providers::EvolutionService#fetch_contact_profile(phone_number)`
   consulta `POST /chat/fetchProfile/{instance}` com `{ number }` (dígitos, sem
   `+`) e devolve `{ name:, picture: }` (aceita `picture` ou `profilePictureUrl`),
   descartando valores em branco.
2. `Whatsapp::IncomingMessageEvolutionService` passa a sobrescrever `set_contact`:
   após o pipeline resolver o contato — e **antes** da transação da mensagem, para
   não segurar transação durante I/O — ele busca o perfil e:
   - atualiza o nome **apenas quando o nome atual ainda é o telefone**
     (reusa `update_contact_with_profile_name`, então nome definido por operador
     ou pelo `pushName` nunca é sobrescrito);
   - enfileira `Avatar::AvatarFromUrlJob` com a foto, que respeita o rate-limit e
     a deduplicação por hash do próprio job e cobre contatos **existentes**.
3. Throttle de `PROFILE_SYNC_WINDOW = 10.minutes` por contato, registrado em
   `contact.additional_attributes['evolution_profile_synced_at']` (via
   `update_columns`). Sem isso, cada mensagem viraria uma chamada de perfil no
   Evolution.

Documentado em `docs/WHATSAPP_EVOLUTION_INTEGRATION.md` (seção *Inbound*).

## Validação automatizada

- **RuboCop**: 5 arquivos inspecionados, **0 ofensas**.
- **RSpec** (`DEFAULT_LOCALE=en`), 3 arquivos: **37 exemplos, 0 falhas.**
  - `spec/services/whatsapp/providers/evolution_service_spec.rb`: `#fetch_contact_profile`
    devolve nome+foto, aceita `profilePictureUrl` e devolve `nil` sem perfil.
  - `spec/services/whatsapp/incoming_message_evolution_service_spec.rb`: preenche
    o nome salvo e enfileira o avatar quando o webhook não trouxe nome; mantém o
    `pushName` e não o sobrescreve; e **não repete a consulta** dentro da janela de
    sincronização (`have_been_requested.once`).
  - `spec/jobs/webhooks/evolution_events_job_spec.rb`: stub do perfil adicionado
    ao fluxo de `messages.upsert` (o restante permanece verde).

### Nota sobre o banco de testes

A suíte ampla de `spec/services/whatsapp` roda, neste container, com
`RAILS_ENV=development` e aponta para o **banco de desenvolvimento** (com dados
semeados). Isso quebra specs que fazem asserções globais herdadas
(`Contact.count`, `Contact.all.first`), sem relação com esta mudança. Os specs
acima são escopados ao inbox/contato do exemplo e passam integralmente.

## Verificação ao vivo (conta conectada)

Ambiente de teste com uma inbox Evolution real pareada — `Teste 1` (conta 1),
número `556191870277`, instância `chatwoot-1-719f001c`, estado `open`.

- Em **04/12 17:23:25** chegou a mensagem "Teste" (mensagem 728, conversa 76
  exibida como #18). O `Webhooks::EvolutionEventsJob` processou o inbound e, em
  `set_contact`, o adapter chamou `fetchProfile`; o Evolution respondeu com a foto
  `https://pps.whatsapp.net/.../454232405_...jpg`.
- Às **17:23:29** o `Avatar::AvatarFromUrlJob` baixou e anexou a foto (blob 162);
  `additional_attributes` recebeu `evolution_profile_synced_at` (17:23:25) e
  `last_avatar_sync_at` (17:23:29).
- A conversa passou a exibir **nome + foto** do contato (evidência:
  `round28-conversation.png`).

O outro contato do inbox (`+5511999910621`, conta business da Claro) ainda aparece
sem foto porque **não recebeu mensagem depois do deploy** — o backfill é
preguiçoso (só na chegada de mensagem). O `fetchProfile` desse número retorna foto,
então ele será preenchido na próxima mensagem; o `name` retornado é `null`
(business), então o nome permanece o telefone, como esperado.

## Limitação

Não há como validar contra uma sessão Evolution real em CI (exige QR autenticado).
O contrato HTTP foi seguido pela documentação do Evolution API v2
(`POST /chat/fetchProfile/{instance}` → `{ name, picture }`); a resposta tolera
`picture`/`profilePictureUrl` porque o nome do campo varia entre releases.
