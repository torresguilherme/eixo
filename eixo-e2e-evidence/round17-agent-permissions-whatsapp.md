# Rodada 17 — Prontidão (Frente 3): permissões com agente → WhatsApp → produção

Data: 2026-12-03/04 · Stack de teste `eixoot_modtest` · `http://localhost:3100`

Frente 3 do plano de prontidão: confirmar que um **agente** (não admin) consegue
atender no WhatsApp pelo Evolution sem ver ações que não pode executar, que a
conexão Evolution é observável pelo admin e que o **frontend compila em modo de
produção** antes do go-live. Tudo validado pela GUI (Playwright) e pelo backend,
com os dados de teste preservados (inbox 179, conversas/inbox 180).

---

## 1. Matriz de permissões (agente vs. admin)

Usuário de teste: `agente.e2e@acme.inc` (`id 948`, papel **agent**, conta 1,
confirmado), membro da caixa de entrada 180 ("Teste 1", WhatsApp/Evolution).

Verificação das policies (conferidas na GUI e nos arquivos
`enterprise/app/policies/*`):

| Domínio | Criar/editar | Excluir |
|---|---|---|
| Catálogo — produtos, variantes, categorias, fornecedores | **admin** | **admin** |
| Catálogo — movimentos de estoque | membro (intencional) | — |
| Rastreamento — links, campanhas | **admin** | **admin** |
| CRM/negócios, Financeiro, Pix, Agenda, Consultas, Propostas e documentos | **agente** | **admin** |

A sidebar esconde rotas admin-only via `SidebarGroup.visibleChildren`/`isAllowed`
(ex.: Catálogo deixa só "Produtos" para o agente) e as políticas devolvem **401/403**
para quem não pode.

## 2. Correções de gating (CTAs de admin visíveis a agentes)

Três estados vazios ofereciam uma ação que o agente não pode executar. Todos agora
respeitam `useAdmin`:

- `catalog/pages/ProductsPage.vue` — "Novo produto" no estado vazio ganhou `v-if="isAdmin"`.
- `crm/pages/PipelinePage.vue` — "Ir para configurações" (rota admin-only
  `crm_settings_index`) ganhou `v-if="isAdmin"`.
- `crm/pages/OverviewPage.vue` — mesmo "Ir para configurações", mesmo gating.

Commit: `87217c5c9` — `fix(crm,catalog): hide admin-only empty-state actions from agents`.
ESLint limpo (só avisos pré-existentes de chave i18n dinâmica).

## 3. WhatsApp (Evolution) — agente responde ponta a ponta

Inbox 180 está ligada à instância Evolution `chatwoot-1-719f001c`
(`connection_state: open`, número `556191870277`). Conversa **18** (display_id) =
mensagens id 76, contato `+556185495829` (61 98549582) — os dois números permitidos.

1. **Agente vê a conversa** (`/app/accounts/1/conversations/18`): carrega mensagens,
   etiquetas, histórico. Sem erro de console.
   - Observação: a rota do dashboard usa o **`display_id`** (18), não o id primário.
     Acessar `/conversations/76` devolve 404 — comportamento esperado do upstream.
2. **Janela de 24h**: a conversa estava com a janela fechada (última mensagem do
   cliente > 24h antes), então o editor aparece desabilitado com o aviso em pt-BR
   "Você só pode responder a esta conversa usando um modelo de mensagem devido a
   Restrições de janela de mensagem de 24 horas". Isso vem de
   `Conversations::MessageWindowService`, que aplica 24h a **todo** `Channel::Whatsapp`,
   **inclusive Evolution** (comportamento do upstream, não é regressão da fork).
3. Reabrimos a janela com um evento **real** no webhook do próprio EIXO
   (`POST /webhooks/evolution/<instance>?webhook_token=…`, `messages.upsert`,
   `fromMe:false`, `remoteJid 556185495829@s.whatsapp.net`). A mensagem entrou como
   *incoming* (id 274) e a janela reabriu (`can_reply? = true`).
4. **Agente responde pela GUI**: o editor habilita e envia. A mensagem 275
   (outgoing) foi aceita pela Evolution: `source_id = 3EB00DC0A46C1F0752C7C3`,
   `status = sent`, **sem `external_error`** — ou seja, a Evolution confirmou o envio.

## 4. Inbox de Evolution: configuração/conexão visível ao admin

O `ConfigurationPage.vue` já sabia renderizar a URL/instância/estado do Evolution,
mas a aba **"Configuração"** nunca era adicionada para inboxes Evolution em
`Settings.vue` (a condição só cobria Twilio/API/e-mail/Website/Cloud). O resultado
prático: o admin **não via** o estado da conexão WhatsApp em lugar nenhum depois do
pareamento.

- Correção: incluir `isEvolutionWhatsAppChannel` na lista de abas
  (`Settings.vue`), com teste de regressão em `specs/Settings.spec.js`.
- Commit: `467eaa314` — `fix(inbox): expose Evolution WhatsApp configuration tab`.
- Validado na GUI: a aba "Configuração" aparece e mostra
  **URL da Evolution API** `http://evolution-api:8080`,
  **Instância da Evolution** `chatwoot-1-719f001c` e
  **Estado da conexão** `open` (secrets nunca expostos —
  `provider_config_for_display` filtra `api_key`/`webhook_token`).

## 5. Produção — build do frontend

Executado dentro do container Rails (`bundle exec vite build` pulado por cache do
`vite_ruby`; força via `NODE_ENV=production vite build`), **sem rebuild de imagem**:

```
✓ built in 47.87s   (bundle minificado + gzip; sem erros)
```

O bundle de produção (incluindo os 8 módulos da fork) compila sem erros. A aplicação
segue servindo normalmente após o build (0 erros de console no dashboard).

## 6. Validação

- `npx vitest run …/specs/Settings.spec.js` → **4/4 verdes**.
- ESLint limpo em `Settings.vue`/`Settings.spec.js` (só warning pré-existente de
  texto literal `·`) e nos 3 componentes de CRM/Catálogo.
- GUI: agente atende no WhatsApp; admin confere config/estado do Evolution.
- Backend: mensagem enviada aceita pela Evolution (`source_id` retornado).

## 7. Observações / pendências

- **Janela de 24h no Evolution**: por ser API **não oficial** (Baileys), a Evolution
  *consegue* enviar fora da janela, mas o EIXO herda o bloqueio de 24h do Chatwoot
  para todo canal WhatsApp. Se a secretaria precisar responder livremente após 24h
  de silêncio do cliente, é preciso decidir (produto) se o Evolution deve isentar a
  janela. **Não alterado** nesta rodada.
- O aviso de que a **Evolution/Baileys é API não oficial** e pode banir o número já
  existe na tela de criação do canal (pt-BR).
- Instagram permanece adiado (app Meta + URL HTTPS pública/túnel).
