# EIXO — rodada 15: simulação de um dia real de secretaria + prontidão para uso

Data: 2026-12-03 · Branch: `main` · Base: `0f5c573ff`
Testes na GUI em `http://localhost:3100` — conta 1 "Aurora Ambientes"
(`pt_BR`, tema escuro, todos os módulos), stack `eixoot_modtest`.
Dados de teste preservados (inbox 179/180; nada foi limpo).

Objetivo: responder "o EIXO está pronto para uso real?". Em vez de testar tela a
tela, foi executado **um dia real de secretaria ponta a ponta** —
`contato → negócio → proposta → link público → Pix → página pública → financeiro`
— mais agenda, consultas, catálogo e rastreamento, conferindo persistência no
banco e erros de console.

---

## 1. O dia simulado (tudo criado pela GUI, conferido no Postgres)

| Passo | Tela | Registro criado | Conferência no banco |
|---|---|---|---|
| 1. Contato | `/contacts` → menu ⋮ → "Adicionar contato" | `Cliente Secretaria E2E` (`secretaria.e2e@aurora.test`, +55 61 99187 0277) | `Contact#107`, total 17 → 18 |
| 2. Negócio | `/crm/deals` → "Nova negociação" | `Serviço E2E - Validação Real`, R$ 3.200,00 (BRL), contato Mariana Souza | `Deal#120`, `status=open`, stage "Novo lead" |
| 3. Proposta | `/proposals/new` | `Proposta E2E - Validação Real`, item do catálogo "Mesa de Jantar Aurora" (R$ 2.490,00) | `Proposal#4`, `ORC-20261203-3820`, `total=2490.0` |
| 4. Link público | `/p/np6Fb-Hs61mW1bR5-BWq3Q` | cliente vê itens/totais e clica **Aceitar proposta** | `Proposal#4` vira `status=accepted` (lista do admin mostra "Aceita") |
| 5. Pix | `/pix/list` → "Nova cobrança" | `Cobrança E2E - Validação Real`, R$ 2.490,00 | `PixCharge#7`, `br_code` EMV válido (158 chars, começa `000201`, R$ 2.490,00, recebedor AURORA AMBIENTES) |
| 6. Página pública Pix | `/pix/eVTaw599N-L5ZDl3_w7w0A` | QR Code + código copia-e-cola para o cliente | renderiza com QR e status "PENDENTE" |
| 7. Financeiro | `/finance/overview` → "Novo lançamento" | despesa `Despesa E2E - Validação Real`, R$ 350,00, paga | `FinanceTransaction#3`, `kind=expense`, `status=paid`; Saldo recalculado R$ 4.732 → 4.382 |
| 8. Agenda | `/calendar/events` → "Novo evento" | `Reunião E2E - Validação Real`, 05/12 14:00–15:00, Showroom Aurora | `CalendarEvent#3`, `kind=meeting`, `status=scheduled` |
| 9. Consultas | `/consultations/list` → "Nova consulta" | consulta 08/12 09:30 para Mariana Souza | `Consultation#2`, `status=scheduled`, contact Mariana Souza |
| 10. Catálogo | `/catalog/products` → "Novo produto" | `Produto Secretaria E2E`, SKU `E2E-SEC-001`, R$ 189,90 (custo R$ 95) | produto listado com SKU/preço |
| 11. Rastreamento | `/tracking/links` → "Novo link" | `Link Secretaria E2E` → `/r/link-secretaria-e2e` | redirect a `wa.me` com `(cód. ZFRESXT)`; `TrackingClick` 0 → 1 (`source=whatsapp`, `medium=e2e`) |

O passo 11 foi testado com o número de teste permitido (+55 61 99187 0277): o link
redireciona de fato para `https://api.whatsapp.com/send/?phone=5561991870277&text=...`
com o código de rastreio anexado, e o clique fica registrado no banco.

---

## 2. Erros de console (0 em toda a navegação)

Varredura das 13 rotas restantes dos módulos com *listener* de console/`pageerror`:

`/catalog/{products,categories,suppliers}`, `/tracking/{overview,links,campaigns,journeys}`,
`/proposals/{templates,documents}`, `/finance/{accounts,categories}`,
`/calendar/connections`, `/crm/settings` → **0 erros**, cabeçalhos 100% em pt-BR.

Somados aos `/crm/{overview,pipeline,deals,settings}` já validados, os **8 módulos +
núcleo** abrem sem erro de console.

---

## 3. Bug encontrado e corrigido: página de erro do rastreamento em inglês

Ao abrir um link de rastreamento **sem destino de WhatsApp**, o cliente final
recebia uma página HTML crua **em inglês** e sem estilo:

```
WhatsApp destination is not configured for this link.
```

Causa: `enterprise/app/controllers/public/api/v1/tracking_redirects_controller.rb`
renderizava HTML fixo em inglês (`Link not found.` e o texto acima), enquanto as
páginas públicas de **Pix** e **Proposta** já usavam o shell de marca localizado
`public/api/v1/shared/not_found.html.erb` (com `SwitchLocale`).

Correção (mesmo padrão de Pix/Proposta):

- Controller passa a `include SwitchLocale` e renderiza o template compartilhado
  com mensagem via i18n, respeitando o **locale da conta** (`link.account.locale`)
  ou o `?locale=` da requisição.
- Novas chaves em `config/locales/tracking.en.yml` e `tracking.pt_BR.yml`:
  `tracking.not_found` e `tracking.missing_whatsapp_number`.

Depois da correção, na GUI:

- `/r/link-secretaria-e2e` (sem número) → **503** com "Página não encontrada —
  Este link de rastreamento não tem um destino de WhatsApp configurado."
- `/r/nao-existe-xyz` → **404** com "Página não encontrada — Link de rastreamento
  não encontrado."

### Regressão

`spec/enterprise/controllers/public/api/v1/tracking_redirects_controller_spec.rb`
ganhou 2 exemplos (página localizada no locale da conta e 404 localizado por
`?locale=`): **7 exemplos, 0 falhas**. RuboCop limpo nos 2 arquivos Ruby.

---

## 4. Auditoria estática dos módulos (varredura read-only)

Auditoria dos 103 arquivos-fonte das 8 área da fork + os 8 pares de locale:

- **Strings fixas em inglês nas telas**: nenhuma (tudo por `t('MODULE.*')`).
- **TODOs / "not implemented" / "coming soon" / handlers vazios**: nenhum.
- **Rotas/componentes quebrados**: nenhum (180 nomes de rota conferidos).
- **Chaves pt_BR faltando**: nenhuma (paridade exata en×pt_BR por módulo:
  crm 203, catalog 207, proposals 171, pix 89, finance 111, calendar 78,
  consultations 39, tracking 166).
- Única observação (baixa/cosmética): alguns nomes próprios/técnicos em
  `tracking.json` pt_BR seguem em inglês ("Google Ads", "UTM source", etc.) —
  aceitável.

---

## 5. Observações (não são bugs da fork)

- **`/contacts/new` cru dá 404**: a URL cai na rota `:contactId` (upstream
  Chatwoot) e dispara 404 nas sub‑rotas `…/new/labels|notes|conversations`. O
  fluxo real de criação **é por modal** (menu ⋮ → "Adicionar contato") e funciona;
  acessar a URL direto é caminho não suportado.
- **Título do modal de novo contato** diz "Alterar detalhes do contato"
  (`CONTACTS_LAYOUT.CARD.EDIT_DETAILS_FORM.TITLE`, linha fixa em upstream —
  `git log` só mostra o commit de importação). Não é regressão da fork.
- **Lentidão do servidor de desenvolvimento**: após *restart* do container, a
  primeira request reconstrói os bundles do Vite (~50–113 s). Listas como
  Negociações chegam a mostrar o estado vazio por ~10 s antes dos dados (é o
  bundle grande em dev, não um bug de dado — o 200 da API traz os 16 deals).
- **Instagram** continua adiado (precisa app Meta + túnel HTTPS público).

---

## 6. Veredito de prontidão

- Os **8 módulos da fork + núcleo** abrem em pt-BR, sem erro de console.
- O **fluxo completo de uma secretaria foi executado pela GUI e persistiu** no
  banco, incluindo as páginas públicas do cliente (proposta e Pix) e o
  rastreamento com clique registrado.
- Módulos de backend/frontend sem strings fixas, TODOs ou chaves i18n faltando.
- Achado real desta rodada (erro público em inglês no rastreamento) **corrigido e
  coberto por teste**.

Ressalva: a lentidão vista é do **servidor de desenvolvimento** (Vite sem
minificação). Em build de produção o carregamento é normal; recomenda-se validar
uma vez em imagem de produção antes do go-live.

---

## Comandos de validação

- `bundle exec rspec spec/enterprise/controllers/public/api/v1/tracking_redirects_controller_spec.rb` → 7/7.
- `bundle exec rubocop` nos arquivos alterados → 0 ofensas.
- GUI (Playwright): 11 passos do dia simulado + 13 rotas de smoke pass.
- `rails runner` para conferir cada registro no Postgres.
