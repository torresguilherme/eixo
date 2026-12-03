# EIXOOT — Análise de lacunas (o que ainda falta)

Levantamento read-only dos módulos da fork (Propostas, Pix, CRM, Catálogo,
Financeiro, Rastreamento, Agenda, Consultas) e da integração de mensageria.
Data: rodada 4/5 do plano de E2E.

## 1. Envio de Proposta/Pix por WhatsApp — já existe (validado)

O envio **não** é um endpoint dedicado: usa o compositor de conversa.

- Menu: `app/javascript/dashboard/components/widgets/conversation/MoreActions.vue`
  (`send_proposal`, `send_pix_charge`) → `SendRecordDialog.vue`.
- Monta a mensagem com o link público (`helper/sharing/linkMessages.js`,
  `window.location.origin` + `public_path`) e dispara
  `sendMessageWithData` (mensagem `content_type: text` comum).
- Templates: `i18n/.../proposals.json` → `"Olá! Segue a proposta … {link}"`;
  `pix.json` → `"Olá! Segue a cobrança Pix … {link}"`.

**Validação E2E (Playwright + banco):** conversa 76 (Guilherme Torres, inbox 180
"Teste 1", Evolution). Enviadas proposta e cobrança Pix pela GUI; mensagens
`MSG 114` e `MSG 115` gravadas como `outgoing` e **`status=delivered`**.

## 2. Lacunas por módulo

### Propostas
- Sem geração de PDF (nenhum Prawn/wkhtmltopdf/wicked_pdf/Grover no Gemfile).
- Página pública (`/p/:token`) só imprime (`window.print()`); **sem aceitar/recusar**.
- `ProposalDocument#file` (upload) **nunca é compartilhado** — sem rota/UI de envio.

### Pix
- **Sem integração com PSP/banco**: status é **manual** (via `update`).
- `br_code` é EMV estático (`Pix::BrCode`, `STATIC_TXID = '***'`), single-use/reusable.
- Sem webhook de pagamento e sem confirmação automática.
- Sem job de expiração (apesar de `overdue?`/`expires_at`).
- Página pública do pagador **não mostra QR**, só o copia-e-cola (o QR é gerado
  no cliente da tela interna com a lib `qrcode`).

### UI / gating
- `Sidebar.vue` (`menuItems`) e `MoreActions.vue` adicionam os 8 grupos/itens da
  fork **sem checar feature flag nem tipo de instalação**, embora as rotas
  (`meta.featureFlag`, `installationTypes`) sejam gated. Em instalações com o
  flag desligado, o item aparece e a rota é rejeitada.

### Cobertura de testes (frontend)
- CRM tem specs (7 componentes + 3 stores).
- Pix: 1 spec (`PixChargeForm`).
- Propostas: helpers + `SendRecordDialog`.
- **Catálogo, Financeiro, Rastreamento, Agenda, Consultas**: cobertos na rodada 5
  (badges + formulário principal de cada módulo; 13 arquivos, 50 exemplos). Antes
  da rodada, esses módulos não tinham spec de frontend.
- Backend: specs enterprise presentes para os módulos.

### i18n
- Módulos da fork **limpos** (sem strings/aria-label em inglês).
- Gaps fechados nesta rodada: strings de "não encontrado" das páginas públicas
  (`proposal_previews_controller.rb`, `pix_charges_controller.rb`) agora usam
  `I18n.t('proposals.not_found')` / `I18n.t('pix.not_found')` (en + pt_BR).
  Na rodada 6, o "não encontrado" passou a usar um **shell de marca** compartilhado
  (`public/api/v1/shared/not_found.html.erb`) com título `public.not_found.title`
  (en + pt_BR), em vez de `<p>` cru.

### Responsividade (rodada 6)
- Dashboard, conversa e os 8 módulos da fork renderizam **sem rolagem horizontal**
  em celular (390×844) e tablet (820×1180); tabelas largas rolam dentro do
  contêiner; diálogos caem dentro do viewport.
- **Corrigido**: a página pública da proposta (`/p/:token`) estourava a largura no
  celular por causa da tabela de itens; agora a tabela rola em `.table-wrap` e há
  `@media (max-width: 640px)` para paddings/cabeçalho/toolbar/totais.
- Observação: mensagens "This message was deleted" legadas em inglês são **dado**
  histórico (excluídas antes do locale pt_BR); `Webhooks::EvolutionEventsJob` já
  resolve com `I18n.with_locale(channel.account.locale)`.

### Marca (rodada 7)
- Produto renomeado para **EIXO CRM** (`INSTALLATION_NAME`/`BRAND_NAME`) e nova
  logo aplicada em `public/brand-assets/*` + 30 PNGs de ícone regenerados.
- Pendências: `BRAND_URL`/`WIDGET_BRAND_URL` ainda em `chatwoot.com` (domínio
  oficial a definir) e re-render do filme/animático em `brand/` com o novo símbolo.

## 3. Recomendações priorizadas

1. **(P1) Gating do menu lateral** por feature flag/instalação, alinhado às rotas.
   → **Feito** (`c327f20`): `useForkModules.js` + `Sidebar.vue` + `MoreActions.vue`.
2. **(P1) QR na página pública do Pix** (reusar a lib `qrcode` no servidor ou
   renderizar no HTML público) e indicador de status.
   → **Feito** (`8008838`): entrypoint `pix_public.js` (QR client-side) + status.
3. **(P2) PDF da proposta** (dependência nova — avaliar `wicked_pdf`/`Grover`) e
   aceitar/recusar na página pública.
   → **Feito** (`95ab86e`, `44bc82b`): aceitar/recusar idempotente + PDF com
   **Prawn** (sem binário de sistema) + formatação pt-BR (`R$ 2.490,00`).
4. **(P2) Confirmação automática do Pix** (PSP/webhook + job de expiração).
   → **Feito** (`f0114ce`): `POST /webhooks/pix/:webhook_token` idempotente,
   `Pix::ExpireOverdueChargesJob` agendado e URL de confirmação na tela.
5. **(P3) Specs de frontend** para Catálogo, Financeiro, Rastreamento, Agenda e
   Consultas. → **Feito** (`7bfae55`): badges (tipo/situação/canal) + formulário
   principal de cada módulo; 50 exemplos verdes.
