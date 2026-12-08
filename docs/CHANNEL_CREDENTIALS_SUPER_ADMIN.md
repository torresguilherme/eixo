# CREDENCIAIS DE CANAIS NO SUPER ADMIN

Este documento mapeia **qual configuração do Super Admin** liga cada canal que
depende de credenciais externas. Só os canais "um clique" via Meta (Instagram,
Facebook, WhatsApp Cloud) dependem desses campos; **Evolution (QR)** e
**Telegram (bot token)** não precisam de nada disto.

As configurações ficam em **Super Admin → Configurações** (as definidas em
`config/installation_config.yml` com `locked: false`). Os valores chegam ao
frontend via `window.chatwootConfig` (ver `app/views/layouts/vueapp.html.erb`).

## Facebook Messenger

| Campo no Super Admin | Mostrado como | Observação |
| --- | --- | --- |
| `FB_APP_ID` | Facebook App ID | Sem ele, o cartão do Facebook aparece como "Precisa de configuração". |
| `FB_APP_SECRET` | Facebook App Secret | Segredo do app, usado para validar o webhook. |
| `FB_VERIFY_TOKEN` | Facebook Verify Token | Token de verificação do webhook do Messenger. |
| `FACEBOOK_API_VERSION` | Facebook API Version | Versão da Graph API (padrão `v18.0`). |

## Instagram DM

| Campo no Super Admin | Mostrado como | Observação |
| --- | --- | --- |
| `INSTAGRAM_APP_ID` | Instagram App ID | Sem ele, o cartão do Instagram aparece como "Precisa de configuração". |
| `INSTAGRAM_APP_SECRET` | Instagram App Secret | Segredo do app, usado na autenticação do Instagram. |
| `INSTAGRAM_VERIFY_TOKEN` | Instagram Verify Token | Token de verificação do webhook do Instagram. |

> Para Instagram com **Login Unificado**, use os campos
> `INSTAGRAM_UNIFIED_APP_*` e `INSTAGRAM_CONFIGURATION_ID` no lugar dos acima.

## WhatsApp Cloud API (Embedded Signup)

| Campo no Super Admin | Mostrado como | Observação |
| --- | --- | --- |
| `WHATSAPP_APP_ID` | WhatsApp App ID | Sem ele, o Embedded Signup cai para o **setup manual**. |
| `WHATSAPP_APP_SECRET` | WhatsApp App Secret | Necessário para o Embedded Signup. |
| `WHATSAPP_CONFIGURATION_ID` | WhatsApp Configuration ID | Necessário para o Embedded Signup. |
| `WHATSAPP_API_VERSION` | WhatsApp API Version | Versão da API (padrão `v22.0`). |

## O que NÃO depende do Super Admin

- **WhatsApp via Evolution**: precisa apenas de uma instância Evolution acessível
  e da chave de API dela. O guia na tela explica o passo a passo.
- **Telegram**: precisa apenas de um bot criado no `@BotFather`. O guia na tela
  explica o passo a passo.

## Aparência no hub de canais

- Canal Meta **com** o App ID configurado → "Conectar em um clique".
- Canal Meta **sem** o App ID → "Precisa de configuração" (cartão esmaecido).
- Evolution e Telegram → "Conectar em um clique" (não dependem de credenciais de
  instalação).
