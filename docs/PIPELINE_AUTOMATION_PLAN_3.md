# Frente 3 — Canais oficiais (estilo Kommo): conectar com um clique e sincronizar

> Estado: **3.1 e 3.2 concluídas**. Decisões do usuário confirmadas. Próxima: 3.3.

## Objetivo

Dar ao CRM EIXO a experiência de conexão de canais do Kommo: o usuário escolhe o
canal, faz **login na conta que já tem** (OAuth / Embedded Signup, sem digitar
token), e o canal já fica **recebendo e enviando mensagens em tempo real**. Além
disso, deixar visível o **status de conexão** e como **reconectar** quando o token
expira.

## Decisões confirmadas (usuário)

- **Canais priorizados**: WhatsApp (Cloud API oficial + Evolution), Instagram DM,
  Facebook Messenger, Telegram.
- **Experiência**: OAuth / one-click na conta existente; sem colar tokens.
- **Sync**: apenas mensagens **novas em tempo real** (webhook). Sem histórico
  retroativo.
- **App da Meta**: a instalação **não tem (ou não sabemos se tem)** App aprovado.
  Então o primeiro caso de uso real é o que funciona **sem Meta**:
  **WhatsApp via Evolution (QR)** e, em seguida, **Telegram (bot token)**. Os
  canais Meta (Instagram/Facebook/WhatsApp Cloud) ficam prontos para quando
  houver App, mas não bloqueiam a entrega.
- **Ordem**: começar pela **3.1 — Hub de canais**.

## Diagnóstico do estado atual (o que já existe)

O EIXO já tem, herdado do Chatwoot:

| Canal | Como conecta hoje | Já é "one-click"? |
| --- | --- | --- |
| WhatsApp Cloud API | Embedded Signup (OAuth Meta) ou setup manual | Sim (Embedded) |
| WhatsApp Evolution | QR code + API URL/key | Quase (QR, não OAuth) |
| Instagram DM | OAuth (`instagram/authorization` + callback) | Sim |
| Facebook Messenger | OAuth (`callbacks#register_facebook_page`) | Sim |
| Telegram | Bot token (modelo do próprio Telegram) | Não aplicável |

Toda a fiação de webhooks, reautenticação (`Reauthorize.vue`) e
`InboxReconnectionRequired.vue` já existe. **Portanto, o trabalho não é criar
OAuth do zero**, e sim:

1. **Vitrine unificada "Conectar canal"** com cartões por canal e o provider
   certo por padrão (o caminho mais fácil primeiro).
2. **Status claro de conexão**: "Conectado · recebendo mensagens", "Reconectar
   necessária" visível no cartão do canal e na tela do inbox.
3. **Guias enxutos** em pt-BR para o que exige configuração externa (app Meta,
   app do Telegram), no mesmo espírito Kommo.

> ⚠️ **Pré-requisito de plataforma (fora do nosso código)**: Instagram,
> Facebook e WhatsApp Cloud dependem de um **App da Meta** aprovado (App ID,
> segredo, permissões e webhooks configurados no painel da Meta, por instalação
> ou no Super Admin). Sem essas credenciais o botão OAuth não funciona. O
> Evolution (QR) e o Telegram (bot token) **não** têm essa dependência.

## Desenho proposto (uma sub-fase por vez, plano antes de codar)

### 3.1 — Hub de canais (a "vitrine" Kommo) — ✅ CONCLUÍDA (`06ff67baf`)

**Onde já vive**: a rota `settings_inbox_new` renderiza `ChannelList.vue`, que
lista os canais em `ChannelItem.vue` (cartão `ChannelSelector`) e roteia para
`ChannelFactory.vue` por `sub_page`. O hub 3.1 é uma **evolução dessa tela**, não
uma tela nova.

**O que falta hoje**:

- A vitrine só serve para **adicionar** canal; não mostra quais já estão
  conectados nem o estado de sincronização.
- O caminho que funciona sem Meta (**Evolution / QR** e **Telegram**) está
  escondido no meio dos providers de WhatsApp.
- Sem indicação de "1 clique" vs. "requer config externa" por canal.

**Entrega da 3.1**:

1. **Seção "Seus canais conectados"** acima da lista de adicionar: um resumo por
   inbox existente com canal, nome, um **badge de status** e link para o inbox.
   (Os dados vêm do store de inboxes que a tela já carrega; sem endpoint novo.)
2. **Cartões de canal com rótulo de esforço**: "Conectar com 1 clique" (OAuth /
   QR) vs. "Requer configuração" (token manual), refletindo o que a instalação
   suporta (ex.: Meta só aparece como 1-clique se `window.chatwootConfig` tiver
   App ID configurado — a checagem que `ChannelItem` já faz).
3. **Destaque dos canais sem dependência da Meta**: dentro de WhatsApp, o
   provider **Evolution** aparece como caminho recomendado para self-host; o
   **Telegram** ganha a mesma ênfase.
4. **Sem novo backend**: composição sobre `ChannelList`, `ChannelItem`,
   `ChannelFactory` e o store de inboxes.

**Fora da 3.1** (fica para 3.2/3.3): a lógica fina de "reconectar token caído" e
os textos-guia longos de cada painel externo.

### 3.2 — Status de conexão e reconexão — ✅ CONCLUÍDA (`c2997eaf9`, pt-BR prévio `51e2fcb5b`)

**Decisões confirmadas (usuário)**:

- O painel de saúde aparece **nas duas telas**: na tela de escolher canal (evolução
  da 3.1) **e** na lista de caixas de entrada (`settings/inbox/Index.vue`), que é
  onde o agente de fato olha.
- Inclui um **terceiro estado** além de Conectado/Reconectar: **"sem mensagens há
  X dias"**, para flagrar canal parado que não caiu tecnicamente.
- **pt-BR é prioridade**: traduzir agora o bloco `CRM.*` que faltava (faixas do
  score — **Frio/Morno/Quente** no lugar de Cold/Warm/Hot —, tarefas, Salesbot) e
  o `INBOX_MGMT.CONNECTED.*`; e **tirar o pt-BR do fluxo do Crowdin** para o sync
  não sobrescrever a tradução.

**Entregue na 3.2**:

1. **Helper de status compartilhado** (`dashboard/helper/inboxStatus.js`): devolve,
   por inbox, `{ status, tone, days }` — `connected` (verde), `reconnect` (âmbar,
   `reauthorization_required === true`) e `stale` (cinza, sem atividade recente).
   Usado nas duas telas.
2. **Heurística de inatividade** conservadora: canal conectado mas sem mensagem há
   ≥ 14 dias vira "sem mensagens há X dias"; canal sem conversa ainda (recém-criado)
   fica **Conectado**, não é marcado.
3. **Ação de reconectar** direto da lista: no estado `reconnect` o botão vira
   **"Reconectar"** e abre a tela de configuração da caixa (`settings_inbox_show`),
   onde o `Reauthorize.vue`/`InboxReconnectionRequired.vue` já apresenta o fluxo
   OAuth/QR; nos demais estados mantém **"Gerenciar"**. (Não se adivinha o
   `sub_page` do canal: a própria tela da caixa já roteia para o provider certo.)
4. **Onde**: `ChannelList.vue`/`ConnectedChannelsSection.vue` (3 estados) e
   `Index.vue` (badge por inbox, mesmo helper).
5. **Backend mínimo**: `Inbox#latest_conversation` (`has_one ... order last_activity_at desc`)
   + `last_message_activity_at` no `index.json.jbuilder`, **preload** no
   `inboxes_controller#index` (sem N+1); campo somente no **index**.
6. **Cache do IndexedDB**: atividade de conversa **não** invalida a chave de cache
   `inbox`, então as duas telas leem a lista via nova action `inboxes/getFromNetwork`
   (rede), para o selo não congelar.
7. **Testes**: specs do helper (3 estados + bordas), componente das duas telas, a
   action `getFromNetwork` e o índice backend (`last_message_activity_at`).
   pt-BR completo no i18n; validação no navegador confirmou "Sem mensagens há 40 dias".

### 3.3 — Guias pt-BR e defaults para self-host — ✅ CONCLUÍDA (`424604c41`)

> Decisões do usuário: (1) guia **antes do formulário** de cada canal;
> (2) Super Admin **documentado** (sem mexer nas descrições dos campos agora);
> (3) guia completo para Evolution + Telegram e pré-requisito para Instagram/Facebook.

**Diagnóstico (o que já existia)**:

- O **pt-BR de `inboxMgmt.json` está 100% completo** (0 chaves faltando; as
  "iguais ao en" são nomes próprios — Twilio, WhatsApp, Instagram). Ou seja, o
  trabalho de 3.3 **não é traduzir chaves existentes**, e sim **criar os guias que
  não existem** e garantir os defaults de self-host.
- As telas de canal já tinham textos de ajuda pontuais em pt-BR (ex.: Telegram
  "token do BotFather", Instagram "Continuar com o Instagram", Evolution QR
  "Abra o WhatsApp → Dispositivos conectados"). Faltava o **guia curto de
  pré-requisitos** ("o que você precisa antes de conectar"), no espírito Kommo.
- **Infra de Super Admin já existe**: `FB_APP_ID`, `INSTAGRAM_APP_ID`,
  `WHATSAPP_APP_ID`, `FB_APP_SECRET`, tokens de verificação etc. em
  `config/installation_config.yml` (`locked: false` → editáveis no Super Admin →
  `_global_config`). **Não foi preciso backend novo** para as credenciais Meta.
- O `ChannelList.vue` já **esconde/esmaece** os canais Meta quando
  `window.chatwootConfig` não tem o App ID.

**Entregue na 3.3**:

1. **Componente reutilizável** `ChannelSetupGuide.vue`: recebe um namespace i18n,
   o número de passos e um link externo opcional; renderiza título, descrição,
   passos numerados e link. Genérico sobre o namespace (com `eslint-disable`
   escopado de chave dinâmica, na linha do que já se faz em `MonitorsIndex.vue`).
2. **Guias pt-BR por canal** (bloco `GUIDE.*` em `en` e `pt_BR`):
   - **Telegram**: criar bot no `{'@'}BotFather` (3 passos) + link para a doc.
   - **Evolution (WhatsApp)**: instância self-host + pareamento por QR (4 passos)
     + link para o projeto.
   - **Instagram** e **Facebook**: pré-requisito = app da Meta configurado (3 passos).
3. **Wire nas telas**: `Telegram.vue`, `EvolutionWhatsapp.vue`, `Instagram.vue`,
   `Facebook.vue` (o guia só aparece no passo de conexão, não no de QR/picker).
4. **Docs**: `docs/CHANNEL_CREDENTIALS_SUPER_ADMIN.md` mapeando **qual config do
   Super Admin** liga cada canal Meta.
5. **Testes**: `ChannelSetupGuide.spec.js` (4 testes — passos, contagem, link
   condicional e pt-BR); validação no navegador dos 4 guias em pt-BR.

## Fora de escopo

- Histórico retroativo de conversas.
- Implementar do zero um provedor que o Chatwoot não tenha (ex.: um canal novo).
- Criação/aprovação do App da Meta (é operacional do usuário, não código).

## Riscos e decisões resolvidas

- **Dependência da Meta**: a instalação não tem App confirmado, então o primeiro
  caso de uso é **Evolution (WhatsApp via QR)** e **Telegram**. Os canais Meta
  aparecem como 1-clique apenas quando `window.chatwootConfig` tiver App ID
  configurado; caso contrário ficam como "requer configuração".
- **Telegram** não é OAuth (é bot token por design); o "one-click" ali é colar o
  token do BotFather uma vez.
- **Evolution**: o equivalente self-hosted de "conectar conta existente e já
  sincronizando" é o **QR do Evolution**.

## Testes previstos

- Hub: roteia para o provider certo por canal; mostra status correto por inbox.
- Status/reconexão: badge correto para canal conectado, pendente e reconectar.
- Frontend: specs por componente; backend só se 3.3 mexer em config.

## Testes executados até agora

- 3.2: `inboxStatus.spec.js` (7), `ConnectedChannelsSection.spec.js` (6),
  `ChannelList.spec.js` (3), `inboxes/actions.spec.js` (24 — inclui
  `getFromNetwork`); backend `inboxes_controller_spec.rb` GET index (50 exemplos,
  0 falhas); RuboCop limpo; validação no navegador dos três estados em pt-BR.
