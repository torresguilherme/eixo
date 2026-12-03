# Testes E2E dos 7 módulos — rodadas 2 e 3 (CRUD profundo)

- Instância isolada `eixoot_modtest` (app `http://localhost:3100`, conta 1, `qa@acme.inc`).
- Branch `feat/catalog-module`. Conta 1 com todos os módulos habilitados.
- Tudo via GUI (Playwright) e conferido no banco via `rails runner`.

## Matriz executada

| Módulo | Fluxo testado | Resultado (banco) |
| --- | --- | --- |
| CRM | Criar estágio (`New stage`), fechar deal como ganho, reabrir escolhendo estágio | `PipelineStage 1488 "E2E Stage" prob=40`; `Deal 119` → `won` → `open` no estágio `E2E Stage` |
| Catálogo | Categoria, fornecedor, variante, movimentação de estoque, edição de produto | `CatalogCategory 2 "E2E Categoria"`; `CatalogSupplier 2 "E2E Fornecedor"` doc `12.345.678/0001-99`; `CatalogProductVariant 2 "Variante E2E"` preço 220, estoque 8; `CatalogStockMovement 3` entrada 3; produto 2 preço → R$ 210,00 |
| Rastreamento | Criar/editar campanha, criar link, redirect público (`/r/:slug`) | `TrackingCampaign 2 "Campanha E2E"` (meta_ads, orçamento 1000→1500); `TrackingLink 3 "Link E2E 2"` investimento 0; redirect gravou `TrackingClick 2` e encaminhou para `api.whatsapp.com` com o número e o conteúdo |
| Propostas | Criar modelo, criar documento, criar proposta com item | `ProposalTemplate 3 "Modelo E2E"` (kind proposal, position 0); `ProposalDocument 2 "Documento E2E"`; `Proposal 3` `ORC-20261202-1238` subtotal/total 600 com `ProposalItem 3` (2×300) |
| Financeiro | Criar categoria e lançamento | `FinanceCategory 2 "Categoria E2E"` (receita); `FinanceTransaction 2` valor 250, conta 2, categoria 2 |
| Agenda | Editar status, excluir, sincronizar com Google | `CalendarEvent 2` `Agenda → Concluído`; exclusão → `CalendarEvent.count = 0`; sync sem conexão retorna 200 e não altera nada |
| Pix | (rodada 1) criar/validar cobrança | `PixCharge` R$ 350 `txid=E2EWA030769` |

## Bugs encontrados e corrigidos

Os três são a mesma classe: o formulário enviava `null` para colunas numéricas
`null: false` (o valor `''` era convertido para `null`).

### 1. Campanha de rastreamento — `spend`/`budget` nulos (422)
`POST /tracking/campaigns` com Orçamento/Gasto em branco enviava `spend: null`,
rejeitado por `validates :spend, numericality` (422 `Spend não é um número`).
**Correção:** helper `dashboard/helper/tracking/payload.js` (`buildCampaignPayload`)
normaliza branco para `0`; `TrackingCampaignsPage.vue` passou a usá-lo.

### 2. Link de rastreamento — `investment` nulo (422)
Mesmo padrão em `POST /tracking/links` (`investment: null` → `Investment não é um número`).
**Correção:** `buildLinkPayload` no mesmo helper; `TrackingLinksPage.vue` passou a usá-lo.
Specs cobrem os dois builders (`payload.spec.js`, 4 exemplos).

### 3. Modelo de proposta — `position` nulo (500 NotNullViolation)
`POST /proposals/templates` com Posição em branco enviava `position: null`; o modelo não
valida `position` e a coluna é `null: false`, resultando em
`ActiveRecord::NotNullViolation (PG::NotNullViolation)` (erro 500).
**Correção:** helper `dashboard/helper/proposals/templatePayload.js`
(`buildTemplatePayload`) normaliza branco para `0`; `ProposalTemplatesPage.vue` passou a usá-lo.
Spec `templatePayload.spec.js` (2 exemplos).

## Observações (sem ação de código)

- **Sincronizar com o Google Agenda:** `GoogleCalendar::EventSync#upsert` retorna cedo quando
  `syncable?` é falso (sem conexão configurada); o botão não dá feedback, mas é o comportamento
  documentado ("uma conexão quebrada nunca bloqueia o evento local"). Depende de credenciais
  Google (`GoogleCalendar::Configuration`), como o Instagram depende de app Meta + HTTPS público.
- **Financeiro/Agenda** já montavam o payload numérico com o padrão seguro
  (`valor === '' ? 0 : Number(...)`), então não apresentaram o bug.
- Demais builders numéricos (CRM `dealPayload.js`, Catálogo `productPayload.js`, Proposta/Pix
  com `toNumber(..., fallback)`) já usavam `?? 0` / fallback e não foram afetados.

## Rodada 3 — fluxos avançados

### Matriz executada

| Módulo | Fluxo testado | Resultado |
| --- | --- | --- |
| Catálogo | Aba **Composição** (BOM) do produto | Somente leitura — não há rota/controller de escrita para `catalog_product_components`; exibe "Este produto não possui componentes." |
| Catálogo | Editar produto — selects de **Categoria** e **Fornecedor** | Produto 2 → categoria `E2E Categoria` (2), fornecedor `Madeireira Central LTDA` (1); detalhe renderiza os nomes (os selects de relação persistem corretamente) |
| Propostas | Transições de status e **página pública** `/p/:token` | Proposta 3 `draft → sent → accepted`; badge da página pública reflete `Enviada`/`Aceita` |
| Propostas | Excluir item/documento | ok |
| Pix | **Detalhe** com QR Code + copia-e-cola, mudança de status, página pública `/pix/:token` | QR `data:image/png` gerado de `br_code`; `br_code` EMV válido (`000201...br.gov.bcb.pix`); status `pending → paid`; página pública mostra valor, `PAGO`, recebedor, chave e o código |
| Financeiro | Visão geral (totais por período) | Receitas R$ 4.732,00 (Pago 4.482 + Previsto 250); Saldo R$ 4.732,00; tabela com as transações |
| Catálogo | Excluir fornecedor | `CatalogSupplier` `E2E Fornecedor` (2) removido; restou `Madeireira Central LTDA` |
| Rastreamento | Visão geral (série diária) e **Jornadas de contato** | Journey de `Guilherme Torres` renderiza canal/origem/mídia/campanha, data do clique, 1ª mensagem e venda |

### 4. Página pública da proposta — status sem tradução

O badge imprimia o valor cru do enum (`sent`), enquanto o resto da página estava
em pt-BR.
**Correção:** `proposals.preview.status.{draft,sent,accepted,rejected,expired}` nos
locales `en` e `pt_BR` e uso de `t(...)` em
`enterprise/app/views/public/api/v1/proposal_previews/show.html.erb`.
Regressão em `spec/enterprise/controllers/public/api/v1/proposal_previews_controller_spec.rb`.

### 5. Jornadas de contato — erro 500 (`PG::GroupingError`)

`Tracking::Journeys#first_incoming_message_by_contact` agrupa `Message` por
conversa para achar a 1ª mensagem recebida. Como `Message` tem
`default_scope { order(created_at: :asc) }`, o `ORDER BY` entrava no
`SELECT MIN(created_at) ... GROUP BY conversation_id`, e o Postgres recusava:
`column "messages.created_at" must appear in the GROUP BY clause`. Resultado:
`GET /tracking/journeys` respondia **500** e a página ficava vazia sempre que
qualquer contato atribuído tinha uma conversa.
**Correção:** `.reorder(nil)` antes do agregado agrupado, em
`enterprise/app/services/tracking/journeys.rb`. Regressão em
`spec/enterprise/controllers/api/v1/accounts/tracking/journeys_controller_spec.rb`
(cria conversa + mensagem `incoming` e confere `first_message_at`); confirmado
que o spec falha sem o fix (500) e passa com ele.

> Observação: `Deal` e `TrackingTouchpoint` não têm `default_scope` de ordem, por
> isso os outros agregados agrupados (`group(:contact_id).minimum/sum`) não eram
> afetados.

### Atribuição manual (contexto)

A rota `POST /tracking/attribution` (`attribute_manually`) não tem UI no
dashboard (só existe o client `api/tracking/attribution.js`, sem consumidor).
Para validar a página de Jornadas ao vivo, o serviço real
(`Tracking::AttributionService#attribute_manually`) foi acionado via console
(mesmo código de produção) para o contato 88, e a linha apareceu na GUI.
