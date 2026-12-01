# Conectar Facebook Messenger e Instagram (guia de configuração)

Os canais **Facebook** e **Instagram** não têm credenciais próprias dentro do
Chatwoot: eles dependem de um **app Meta** (Facebook for Developers). Numa
instalação nova esses dois cartões aparecem desativados em
**Configurações → Caixas de Entrada → Adicionar** simplesmente porque nenhum app
Meta foi configurado ainda — não é um bug.

Este guia deixa a instalação pronta: assim que as credenciais forem preenchidas,
os dois canais passam a funcionar sem qualquer alteração de código.

## O que é necessário

1. Um app em https://developers.facebook.com/apenas com os produtos
   **Messenger** e/ou **Instagram** adicionados.
2. Uma URL pública **HTTPS** apontando para esta instalação (o Meta não aceita
   `http://localhost` como webhook).
3. Reiniciar os processos `web` e `worker` depois de salvar as credenciais
   (algumas chaves são carregadas no boot).

## Onde configurar

Painel de **Super Admin → App Config**, abas **Facebook** e **Instagram**. As
chaves também podem ser definidas diretamente em `InstallationConfig`
(`RAILS_ENV=production bundle exec rails runner`), mas o Super Admin é o caminho
recomendado.

> As chaves já existem em `config/installation_config.yml` (destravadas) e já
> aparecem no Super Admin, então nada precisa ser criado — só preenchido.

## Facebook Messenger

Chaves (aba **Facebook**):

| Chave | Descrição |
|---|---|
| `FB_APP_ID` | App ID do app Meta |
| `FB_APP_SECRET` | App Secret do app Meta |
| `FB_VERIFY_TOKEN` | Token de verificação do webhook (você escolhe uma string) |
| `FACEBOOK_API_VERSION` | Versão da Graph API (padrão `v18.0`) |

No app Meta:

- **Webhook URL:** `https://SEU_DOMINIO/bot`
  (rota montada em `config/routes.rb` pelo `Integrations::Facebook::WebhookServer`)
- **Verify Token:** o mesmo valor de `FB_VERIFY_TOKEN`
- **Permissões:** `pages_show_list`, `pages_messaging`,
  `pages_manage_metadata`, `pages_read_engagement`, `business_management`
- Assine os eventos de webhook `messages`, `message_echoes`, `messaging_postbacks`
  e `message_deliveries`.

## Instagram

Primeiro escolha o método de login (aba **Instagram**), em
`INSTAGRAM_LOGIN_METHOD`:

- `instagram_login` (padrão) — app "Instagram Login";
- `unified_login` — **recomendado para apps Meta novos** (Instagram API com
  Facebook Login for Business).

Chaves para `instagram_login`:

| Chave | Descrição |
|---|---|
| `INSTAGRAM_APP_ID` | App ID do Instagram |
| `INSTAGRAM_APP_SECRET` | App Secret do Instagram |
| `INSTAGRAM_VERIFY_TOKEN` | Token de verificação do webhook |

Chaves para `unified_login`:

| Chave | Descrição |
|---|---|
| `INSTAGRAM_UNIFIED_APP_ID` | App ID do app Meta |
| `INSTAGRAM_UNIFIED_APP_SECRET` | App Secret do app Meta |
| `INSTAGRAM_CONFIGURATION_ID` | Configuration ID do Facebook Login for Business |
| `INSTAGRAM_VERIFY_TOKEN` | Token de verificação do webhook |

No app Meta:

- **OAuth redirect URI:** `https://SEU_DOMINIO/instagram/callback`
- **Webhook URL:** `https://SEU_DOMINIO/webhooks/instagram`
- **Verify Token:** o mesmo valor de `INSTAGRAM_VERIFY_TOKEN`
- **Permissões:** `instagram_basic`, `instagram_manage_messages`,
  `pages_manage_metadata`, `pages_show_list`, `business_management`
- Assine o evento de webhook `messages`.

## Passo a passo

1. Preencha as chaves no **Super Admin → App Config** (abas Facebook e Instagram).
2. Configure a Webhook URL e o Verify Token no app Meta e valide a verificação.
3. Reinicie `web` e `worker`.
4. Recarregue o dashboard. Os cartões **Facebook** e **Instagram** ficam
   clicáveis. Selecione a página/conta e conclua a criação da caixa de entrada.

## Observações

- `DISABLE_META_INBOX_CREATION` / `DISABLE_META_MESSAGE_SENDING` existem como
  proteção contra incidentes do Meta e **só têm efeito no Chatwoot Cloud**
  (`DEPLOYMENT_ENV=cloud`). Em instalações self-hosted elas são ignoradas.
- As features de conta `channel_facebook` e `channel_instagram` já vêm ligadas por
  padrão (`config/features.yml`), então não é preciso habilitá-las manualmente.
- O App Secret nunca é enviado ao frontend nem aparece nos logs; só é usado no
  servidor para validar o webhook.
