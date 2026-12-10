# EIXO — Auditoria de UI/UX (site) + comparativo com o Kommo

Data: 2026-12-09 · Autor: auditoria assistida (Playwright MCP + inspeção de código/BD)

> **Atualização (rodada 2, 2026-12-09):** além do P0 (§3), foi feita uma varredura
> de **todas as páginas** e corrigido um segundo grupo de bugs — **rotas de
> coleção ausentes** em Pix, Propostas e Financeiro (§3.1). Ver §8 (resultado da
> varredura) para o estado consolidado: **todas as páginas passam**, sem erros de
> console.

Ambiente auditado ao vivo:

- Stack de teste isolada **`eixoot_modtest`** em `http://localhost:3100`
  (Rails + Vite + Sidekiq + Postgres pgvector + Redis + Evolution API + MailHog).
- Checkout servido: `/root/build/eixoot-modules` (WSL Ubuntu), branch
  **`feat/consolidar-crm-pipeline`**, commit `22f2310f`.
- Conta **1 — "Aurora Ambientes"** (locale `pt_BR`), persona administradora.
- Todos os módulos EIXO habilitados na conta: `crm`, `crm_pipeline`, `catalog`,
  `tracking`, `proposals`, `pix`, `finance`, `calendar`, `consultations`.

> **Nota de ambiente:** o repositório de trabalho do usuário (este checkout, no
> Windows, commit `188a2afd6` em `main`) **contém** todas as rotas dos módulos.
> O que está **no ar** (branch de consolidação do CRM) **perdeu** essas rotas —
> ver §3. A auditoria de UI foi feita sobre a instância 3100; a leitura de
> backend considerou as duas árvores.

---

## 1. Sumário executivo

O **CRM** (foco do comparativo com o Kommo) está **maduro e funcional**: Visão
geral com KPIs, Funil Kanban, Negociações (tabela com filtros), Salesbot (com
editor visual) e Configurações do funil — todos renderizando 100% em pt-BR, com
**0 erros de console** e boa consistência de design system.

Os **módulos verticais EIXO** (Catálogo, Rastreamento, Propostas, Pix,
Financeiro, Agenda, Consultas) **renderizam as telas**, mas na branch em execução
suas **APIs retornam 404** — a consolidação do CRM removeu as rotas de backend
desses módulos. As telas abrem com estados vazios / valores zerados.

Frente ao Kommo: o EIXO é **competitivo em CRM vertical** (catálogo, propostas,
Pix, financeiro, agenda, consultas — que o Kommo não tem nativamente) e cobre o
núcleo do Salesbot conversacional, mas ainda tem lacunas de **profundidade
operacional** (webhook, rodízio, tarefas, validação, NPS) e de **ergonomia do
editor visual**.

**Achado nº 1 (bloqueante de release):** a branch `feat/consolidar-crm-pipeline`
**removeu as rotas** de `catalog`, `tracking`, `proposals`, `pix_charges`,
`consultations` e `finance` de `config/routes.rb` (commit `a524b33c`). Manifesta-se
como **404 em todas as APIs** desses módulos e telas vazias. `main` está íntegra.
→ **Corrigido** (commits `505926c6` + `427eec99`), ver §3 e §3.1.

**Achado nº 2:** além do bloco removido, faltavam **rotas de coleção** que os
controllers implementam mas nenhuma rota declarava (receiver/webhook do Pix,
export de Propostas e Financeiro) — 13 specs falhavam com 404. → **Corrigido**
(`427eec99`), ver §3.1.

**Rodada 2 — varredura completa:** todas as páginas do dashboard foram carregadas
ao vivo; **nenhuma** apresenta erro de console. Os dois itens antes marcados como
suspeita (etapa "Won" em inglês e possível mistura de moedas) foram **reavaliados
como não-bugs**: são resíduo de dados de teste, e o produto trata moeda
corretamente (§4.1, §4.2, §8).

---

## 2. Checklist de UI/UX por módulo (estado ao vivo)

Legenda: **✅ OK** · **⚠️ ressalva** · **❌ defeito/indisponível**

| Módulo | Rota | Rende-riza | Idi-oma | Erros console | Observação |
|---|---|---|---|---|---|
| Conversas / Caixa de entrada | `/dashboard` | ✅ | pt-BR | 0 | Barra lateral, abas Minhas/Não atribuídas/Todos |
| CRM · Visão geral | `/crm/overview` | ✅ | pt-BR | 0 | KPIs + cards de valor + por etapa/responsável |
| CRM · Funil (Kanban) | `/crm/pipeline` | ✅ | pt-BR | 0 | Colunas por etapa, cards com valor/status/data |
| CRM · Negociações | `/crm/deals` | ✅ | pt-BR | 0 | Busca + filtros + tabela + ações |
| CRM · Salesbot | `/crm/automations` | ✅ | pt-BR | 0 | Estado vazio correto ("Nenhum fluxo ainda" + CTA) |
| CRM · Config. do funil | `/crm/settings` | ✅ | pt-BR | 0 | Seletor de **Nicho do CRM** + funis + etapas |
| Contatos | `/contacts` | ✅ | pt-BR | 0 | Lista + edição + excluir (com aviso) |
| Configurações | `/settings/general` | ✅ | pt-BR | 0 | — |
| Catálogo & Estoque | `/catalog/products` | ⚠️ | pt-BR | **404** | Tela OK; API `catalog/*` 404 (§3) |
| Rastreamento & Atribuição | `/tracking/overview` | ⚠️ | pt-BR | **404** | API `tracking/overview` 404 |
| Propostas & Documentos | `/proposals` | ⚠️ | pt-BR | **404** | API `proposals` 404 |
| Pix | `/pix/charges` | ⚠️ | pt-BR | **404** | APIs `pix_charges/*` 404 |
| Financeiro | `/finance/overview` | ⚠️ | pt-BR | **404** | APIs `finance/*` 404 |
| Agenda | `/calendar/events` | ⚠️ | pt-BR | **404** | API `calendar/events` 404 |
| Consultas | `/consultations` | ⚠️ | pt-BR | **404** | API `consultations` 404 |
| Super Admin | `/super_admin` | ✅ | pt-BR | 0 | Redireciona para login dedicado (esperado) |

Console: **14 erros HTTP 404**, todos nas APIs dos módulos verticais
(`catalog/suppliers`, `catalog/categories`, `catalog/products`,
`tracking/overview`, `proposals`, `pix_charges/charges`, `pix_charges/receiver`,
`finance/accounts`, `finance/transactions`, `finance/transactions/summary`,
`calendar/events`, `consultations`). Avisos não bloqueantes: deprecação
`onClose` (Vue), "Lit is in dev mode", WebSocket `/cable` em dev.

---

## 3. Achado nº 1 — rotas dos módulos removidas pela consolidação do CRM

**Evidência (git):** `git show a524b33c -- config/routes.rb` mostra a remoção dos
blocos:

```
- namespace :catalog do      (categories/suppliers/products/variants/stock_movements)
- namespace :tracking do     (links/campaigns/journeys/overview/attribution)
- namespace :proposals do    + resources :proposals
- resources :pix_charges
- resources :consultations
- namespace :finance
```

Comparação:

- `main` (commit `188a2afd6`, **este checkout**) → possui todas as rotas
  (linhas ~217–257 de `config/routes.rb`). **Íntegra.**
- `feat/consolidar-crm-pipeline` (commit `22f2310f`, **servido em 3100**) →
  `config/routes.rb` **não** contém nenhum dos namespaces acima.

**Impacto em produção:** as telas dos módulos existem (SPA), mas cada ação de
leitura/escrita bate em rota inexistente → **404**, dados vazios, KPIs zerados,
fluxos quebrados (criar produto, gerar Pix, lançar transação, listar propostas…).

**Causa raiz provável:** merge de união mal resolvido em `a524b33c` — o lado do
CRM foi escolhido para `config/routes.rb` e descartou os blocos EIXO-only, apesar
da mensagem do commit afirmar que os módulos foram "preservados".

**Correção aplicada (P0, 2026-12-09):** os blocos de rota foram **restaurados**
a partir de `main` no `config/routes.rb` da branch de CRM e um **spec de
regressão** foi adicionado — commit `505926c6`
(`fix(routes): restore EIXO module routes lost in CRM consolidation`).

- Restaurado além das APIs de conta: `namespace :evolution`, rotas públicas
  (`r/:slug`, `p/:token` + `/pdf`/`/accept`/`/reject`, `pix/:token`),
  webhooks (`webhooks/pix`, mantido o `webhooks/evolution` da branch),
  callback `google_calendar` e o redirect estático `/landing`.
- **Spec de regressão:** `spec/enterprise/routing/eixo_module_routes_spec.rb`
  (26 exemplos) — falha se qualquer rota de módulo EIXO desaparecer. Verificado
  que **falha** com as rotas antigas e **passa** com a correção.
- **Verificação ao vivo (instância :3100):** APIs agora respondem `401` sem
  sessão (antes `404`); `/landing` → `200`; e cada tela de módulo
  (Catálogo, Rastreamento, Propostas, Pix, Financeiro, Agenda, Consultas)
  carrega com **0 erros de console** (antes, 12+ `404` de API por navegação).
- Lint: `bundle exec rubocop spec/.../eixo_module_routes_spec.rb` → **0
  offenses**; `ruby -c config/routes.rb` → **Syntax OK**.

---

## 3.1 Achado nº 2 — rotas de coleção ausentes (Pix, Propostas, Financeiro)

Além do bloco removido em `a524b33c`, a varredura encontrou um segundo grupo de
rotas que **nunca** existiram em nenhuma branch: os controllers expõem **ações de
coleção** que o bloco `resources` não declara, então o frontend e os specs
recebiam `404`.

| Controller | Ação implementada | Rota faltante |
|---|---|---|
| `api/v1/accounts/pix_charges` | `receiver` | `GET /pix_charges/receiver` |
| `api/v1/accounts/pix_charges` | `update_receiver` | `PATCH /pix_charges/receiver` |
| `api/v1/accounts/pix_charges` | `webhook` | `GET /pix_charges/webhook` |
| `api/v1/accounts/pix_charges` | `rotate_webhook` | `POST /pix_charges/webhook/rotate` |
| `api/v1/accounts/proposals` | `export` | `GET /proposals/export` |
| `api/v1/accounts/finance/transactions` | `export` | `GET /finance/transactions/export` |

**Evidência:** a suíte enterprise desses controllers falhava **13 vezes, todas
com 404** (`spec/enterprise/controllers/api/v1/accounts/pix_charges_controller_spec.rb`,
`.../proposals_controller_spec.rb`, `.../finance/transactions_controller_spec.rb`).
No ar, a tela de Pix dispara `GET /pix_charges/receiver` → `404` (2 erros de
console por visita).

**Correção (commit `427eec99`):** adicionadas as ações de coleção acima. Após a
correção: **201 exemplos, 0 falhas**; guarda de rotas ampliada para **33
exemplos**; ao vivo, `receiver`/`webhook`/`export` respondem `200` e a tela de
Pix passa a **0 erros de console**.

---

## 4. Achados de UI/UX (defeitos reais × nits)

### 4.1 "Won" em inglês na coluna Etapa — **dado de teste, não defeito**
A linha "Acme Renewal 2026" exibia Etapa = "Won" (inglês). Investigação na
**rodada 2** (inspeção do BD + do serializer): a tabela renderiza
`deal.pipelineStage?.name` — ou seja, "Won" é o **nome literal da etapa** de um
funil de teste (`Pipeline-Test-6541`, cujas etapas são `Qualified`/`Negotiation`/
`Won`), criado por execuções E2E anteriores. O produto está correto (mostra o
nome da etapa do funil); o texto em inglês vem do **dado semeado por teste**.
**Não é bug de i18n.** Ação: limpar/apagar os funis de teste (`Pipeline-Test-6541`,
`E2E Stage`) do semeador de demonstração.

### 4.2 Multi-moeda nos agregados — **produto correto (corrige a rodada 1)**
A rodada 1 suspeitou que a Visão geral somava USD num total BRL. A verificação da
rodada 2 **desmente**: o endpoint de métricas **separa por moeda** e a tela renderiza
um bloco por moeda, nunca somando. Evidência ao vivo:

- Funil "Comercial 2026" (só BRL) → cabeçalho de bloco **`BRL`**, valores em `R$`.
- Funil "Pipeline-Test-6541" (o deal USD) → cabeçalho **`USD`**, valores em `US$`
  (`Valor ganho US$ 7.500,00`), sem mistura.

O backend reforça isso: `CrmPipeline::Deals::MetricsService` agrupa por moeda
("values are never summed across currencies") e o `show.json.jbuilder` expõe
`currency_breakdown` + `mixed_currency`. **O único motivo de o deal USD aparecer
foi o funil de teste** — não há mistura de moedas no produto. Não é bug.

### 4.3 Overlay de desenvolvimento (nit de ambiente)
Um HUD de performance (`NNNNN ms ×NN`, canto inferior/superior) cobre a barra de
título/alternador de conta. É artefato de dev (mini-profiler/rack-mini-profiler),
**não** vai a produção — mas polui a avaliação visual das capturas.

### 4.4 Transiente de carregamento (nit)
Nas primeiras navegações após reiniciar o Vite, as rotas do SPA mostram um spinner
por alguns segundos antes de renderizar (ex.: `/crm/pipeline` abriu em branco na
1ª visita e renderizou na seguinte). É latência do dev server, não bug — coerente
com o que a rodada anterior já havia registrado.

### 4.5 Qualidade de dados de demonstração (não é bug — mas convém limpar)
Há funis/etapas **de teste** no seletor: `Pipeline-Test-6541` (com o deal
"Acme Renewal 2026", moeda USD, etapas `Qualified`/`Negotiation`/`Won`) e a etapa
`E2E Stage` (0 deals) no funil "Comercial 2026". Verificado no BD: **não** vêm de
nenhum seeder — são **resíduo de execuções E2E** na base de desenvolvimento.
Além disso há etapas sem acento ("Qualificacao", "Negociacao"). Nada disso é
defeito de produto, mas polui demonstrações. **Ação recomendada:** apagar os
funis/etapas de teste da base de demonstração (limpeza de dados, não de código).

### 4.6 Visão geral — densidade (nit estético)
O card "Taxa de conversão" quebra para uma 2ª linha deixando vão; o painel
"Negociações por responsável" fica muito vazio com um único responsável. Ajustes
de grid melhorariam a leitura — puramente cosmético.

**O que está bom (destaques):** estados vazios corretos (ex.: Salesbot com título
+ subtítulo + CTA; Catálogo com "Nenhum produto encontrado / Ajuste os filtros ou
crie um novo produto"); filtros ricos no CRM; Kanban legível com valor por etapa;
Configurações com o **Nicho do CRM** adaptando o produto ao vertical; tudo em
pt-BR; 0 erros de console nas telas do CRM.

---

## 5. Comparativo com o Kommo

> **Versão completa e atualizada do comparativo + roadmap:**
> [`docs/KOMMO_COMPARATIVO_E_ROADMAP.md`](../docs/KOMMO_COMPARATIVO_E_ROADMAP.md)
> (v2, após as rodadas 2–3). Esta seção é um resumo.

Régua: **Kommo** (CRM conversacional + Salesbot visual). Status: **✅ pronto ·
🟡 parcial · ❌ ausente · ⚠️ bug/regressão**.


### 5.1 CRM

| Recurso (Kommo) | EIXO hoje | Status |
|---|---|---|
| Pipelines múltiplos + etapas | Funil de vendas + Config. do funil | ✅ |
| Kanban arrastável | `/crm/pipeline` | ✅ |
| Negócios com valor | Deals com valor | ✅ |
| Contatos / Empresas | Contatos, Empresas | ✅ |
| Campos personalizados (deal/contato/empresa) | Custom attributes | ✅ |
| Etiquetas | Etiquetas | ✅ |
| Responsável + transferência | ✅ | ✅ |
| Histórico (inclui mudança de etapa) | Aba "Histórico" do deal (reconectada) | ✅ |
| Visão geral com KPIs | `/crm/overview` (conversão, valores, por etapa/responsável) | ✅ |
| Nicho/vertical adaptável | **Seletor "Nicho do CRM"** (Imobiliária, Clínica, …) | ✅ *(diferencial EIXO)* |
| Tarefas ligadas ao deal | `crm_pipeline/tasks` | ✅ |
| Relatórios de funil (conversão/tempo por etapa) | 🟡 (só o resumo) | 🟡 |
| Metas e previsão de vendas | ❌ (há "previsão ponderada") | 🟡 |
| Round-robin / distribuição de leads | `assignment_policy` | ✅ |
| Multi-moeda | ✅ (agrega por moeda; §4.2) | ✅ |
| Permissões por pipeline | ❌ | ❌ |
| Busca/duplicados de contato | 🟡 | 🟡 |
| **Módulos verticais** (Catálogo, Propostas, Pix, Financeiro, Agenda, Consultas) | Módulos EIXO (rotas restauradas) | ✅ *(ausente no Kommo)* |

### 5.2 Salesbot (automação)

| Recurso (Kommo) | EIXO hoje | Status |
|---|---|---|
| Editor visual (nós/conexões) | `FlowCanvas` (Lista/Grafo) | 🟡 |
| Enviar mensagem (texto) | ✅ | ✅ |
| Pergunta + espera resposta | ✅ | ✅ |
| Condição/ramificação | ✅ (2 ramos) | 🟡 |
| Espera/timer | ✅ | ✅ |
| Ação sobre o deal (mover etapa, tag, campos, responsável) | ✅ | ✅ |
| Goto / fim | ✅ | ✅ |
| Gatilhos (etapa/horário/canal) | ✅ | ✅ |
| Webhook / chamada externa | ❌ | ❌ |
| Rodízio (round-robin) | opção na ação de atribuição | ✅ |
| Criar tarefa / fechar negociação | ações do passo de ação | ✅ |
| Validação (regex/intervalo) | `normalizeValidation` | ✅ |
| Tratamento de erro de entrega | ❌ | ❌ |
| NPS/CSAT | `buildSurveyStep` (CSAT da inbox) | ✅ |
| Botões interativos / botões com link | mensagem `interactive` | ✅ |
| Templates + importar/exportar | ❌ | ❌ |
| Editar código-fonte (JSON) | ❌ | ❌ |
| SDK/plugins | ❌ | ❌ |
| Ergonomia do editor (canvas/arestas) | 🟡 (canvas fixed, setas) | 🟡 |

### 5.3 Super Admin

| Recurso | EIXO hoje | Status |
|---|---|---|
| Listar contas / usuários | ✅ | ✅ |
| Sobre / Getting Started / Config / Status | ✅ (pt-BR) | ✅ |
| Criar/editar conta, login + MFA | ✅ | ✅ |
| Impersonation | ❌ | ❌ |
| Planos/limites/quotas | ❌ | ❌ |
| Auditoria de admin | 🟡 | 🟡 |
| Saúde por conta | ❌ | ❌ |
| Feature flags por conta (UI) | 🟡 | 🟡 |
| Billing/cobrança, bloqueio de conta | ❌ | ❌ |

### 5.4 Leitura do comparativo

- **Onde o EIXO ganha:** é um CRM conversacional nativo com módulos verticais que
  o Kommo não traz (Catálogo/Estoque, Propostas, **Pix**, Financeiro, Agenda,
  Consultas) e um diferencial de produto — o **Nicho do CRM** — que adapta o funil
  ao vertical do cliente. O Kanban e a Visão geral são competitivos.
- **Onde o Kommo ganha:** profundidade operacional do Salesbot (webhook, rodízio,
  tarefa, validação, NPS, erro), operação de vendas (tarefas, relatórios, metas,
  permissões por pipeline, multi-moeda) e painel administrativo operacional
  (impersonation, quotas, saúde, billing).
- **Nota sobre a base:** este comparativo confirma e **atualiza** o documento
  interno `docs/KOMMO_COMPARATIVO_E_ROADMAP.md` (commit `4be9401f`), incorporando
  a verificação ao vivo. Ele **acrescenta** o achado §3 (regressão de rotas) que
  não constava lá.

---

## 6. Recomendações (priorizadas)

**P0 — destravar** ✅ *feito nos commits `505926c6` e `427eec99`*
1. ~~Restaurar as rotas dos módulos (`catalog/tracking/proposals/pix_charges/
   consultations/finance`) na branch de consolidação, a partir de `main`, e
   validar cada endpoint (401 sem sessão / 200 com sessão).~~ Restaurado
   (incluindo `evolution`, rotas públicas, webhooks, `google_calendar` e
   `/landing`).
2. ~~Adicionar teste de rotas que falhe se namespaces EIXO desaparecerem.~~
   `spec/enterprise/routing/eixo_module_routes_spec.rb` (33 exemplos, passa;
   falha com as rotas antigas).
3. ~~Restaurar as rotas de **coleção** que os controllers expõem mas nenhuma
   rota declarava (§3.1): `pix_charges#receiver`/`#webhook`/`#rotate_webhook`,
   `proposals#export`, `finance/transactions#export`.~~ Feito (`427eec99`);
   13 specs que falhavam com 404 agora passam.

**P1 — coerência de dados/idioma** *(reavaliado na rodada 2 — virou limpeza de dados)*
4. ~~Corrigir o rótulo de etapa não localizado em deals legados (§4.1).~~
   **Não é bug** — vem de um funil de teste. Apagar os funis de teste do semeador.
5. ~~Separar agregados por moeda no CRM (§4.2).~~ **Já correto** — a Visão geral
   já separa por moeda (§4.2). Nada a fazer.

**P1 — coerência de features (rodada 3)** ✅ *feito*
4b. ~~Aba "Histórico" da negociação desconectada do endpoint de mudança de etapa~~
    (`48a63125`).
4c. ~~Ação `inboxes/createEvolutionChannel` apagada na consolidação, quebrando a
    criação de canal Evolution/WhatsApp~~ (`c7848f99`).
4d. ~~Seletor de empresa/contato do CRM disparando 422 com `q` vazio~~ (`6e1fa657`).
4e. ~~Spec `useAutomation` desalinhado com a feature `round_robin`; 20 chaves
    `AUTOMATION.*` de negociação ausentes em pt_BR; órfã `HISTORY.LIMITATION`~~
    (`c7848f99`).

**P2 — ergonomia do Salesbot (paridade Kommo)**
6. Canvas em tela cheia, arestas alinhadas, zoom/pan, âncoras visíveis.
7. Passos: webhook, rodízio, tarefa/nota, validação, NPS, erro de entrega.
8. Templates de fluxo + importar/exportar.

**P3 — operação de vendas / admin**
9. Tarefas no deal, relatórios de funil, metas, permissões por pipeline.
10. Super Admin: impersonation, quotas, saúde por conta, auditoria, billing.

**Pendências conhecidas (fora do escopo dos módulos EIXO)**
11. 20 falhas de backend **pré-existentes** (§9.4): config de LLM (`llm.yml`
    resolve DeepSeek, spec espera gpt-5.2) e enterprise billing/SAML/Super Admin.
    Recomenda-se tratá-las em tarefa separada.
12. Limpeza de dados de demonstração (§4.5): funis/etapas de teste
    (`Pipeline-Test-6541`, `E2E Stage`).

---

## 7. Evidências

- Capturas e snapshots: `eixo-e2e-evidence/round33-audit-artifacts/`
  (`audit-crm-01-overview.png`, `audit-crm-02-pipeline.png`,
  `audit-crm-03-deals.png` + `.md`, `audit-crm-04-salesbot.png` + `.md`,
  `audit-crm-05-settings.png` + `.md`, `audit-mod-*.png`/`.md`,
  `audit-core-*.png`/`.md`, `audit-superadmin*.png`/`.md`).
- Console: 14× HTTP 404 (APIs dos módulos) + avisos de dev.
- Git: `git show a524b33c -- config/routes.rb` (remoção das rotas);
  `main:config/routes.rb` (rotas presentes) × `HEAD:config/routes.rb` (ausentes).
- HTTP direto: `catalog/products`→404, `finance/accounts`→404, `proposals`→404,
  `calendar/events`→404, `consultations`→404, `tracking/overview`→404;
  `pipelines`→401, `deals`→401 (rotas existem, exigem sessão).
- Ruby: `ChatwootApp.enterprise? == true` e **nenhuma** rota com `catalog` no
  route table em execução.

---

## 8. Varredura completa de páginas (rodada 2)

Depois das correções, **cada página do dashboard foi carregada ao vivo** na
instância `:3100` e monitorada por erros de console/rede. Resultado: **nenhuma
página com erro**.

| Grupo de páginas | Rotas testadas | Console | Observação |
|---|---|---|---|
| CRM | overview, pipeline, deals, deals/:id, automations, settings | 0 | dados e estados corretos |
| Catálogo | products, products/:id, categories, suppliers | 0 | create de produto OK (§8.1) |
| Rastreamento | overview, links, campaigns, journeys | 0 | — |
| Propostas | list, new, templates, documents | 0 | export CSV OK (§8.1) |
| Pix | list, receiver (`/pix/receiver`) | 0 | receiver + webhook OK (§8.1) |
| Financeiro | overview, accounts, categories | 0 | export CSV OK (§8.1) |
| Agenda | events, connections | 0 | — |
| Consultas | list | 0 | — |
| Contatos / Empresas | contacts, companies | 0 | — |
| Campanhas / Chamadas | campaigns, calls | 0 | — |
| Captain | assistants | 0 | — |
| Relatórios | summary, conversation, agent, label, inbox, team, bot | 0 | — |
| Monitores | reports/monitors | 1× 403 | **esperado** — ver §8.2 |
| Configurações | profile, agents, inboxes, teams, labels, canned-response, attributes, integrations, automation, macros, custom-roles, sla, captain, conversation-workflow, agent-bots, audit-logs, billing, security | 0 | 18 telas |
| Inbox/Conversas | dashboard (Caixa de entrada) | 0 | — |
| Portais / Help Center / Getting Started | portals, help-center, getting-started | 0 | — |

### 8.1 Fluxos de escrita exercitados (não só leitura)

Para garantir que a correção de rotas destravou **ações**, não só telas:

- **Catálogo — criar produto:** formulário completo em pt-BR → `POST
  /catalog/products → 200`, lista atualiza, 0 erros.
- **Pix — Configurar recebedor:** diálogo abre → `GET /pix_charges/receiver →
  200` e `GET /pix_charges/webhook → 200` (rotas recém-corrigidas), 0 erros.
- **Financeiro — Exportar CSV:** `GET /finance/transactions/export → 200`, 0 erros.
- **Propostas — Exportar CSV:** `GET /proposals/export → 200`, 0 erros.

### 8.2 i18n / idioma

Varredura automatizada de strings em inglês (Save/Cancel/Loading/No data/…)
nas principais telas: **zero ocorrências** fora de pt-BR. A única string
repetida é "Status", um estrangeirismo já consagrado no pt-BR — não é defeito.

### 8.3 O 403 em Monitores não é bug

`GET /monitors` responde **403** porque `ConversationMonitors::Configuration`
exige a feature flag `conversation_monitors`, que **não** está ligada na conta 1
(`reports: true`, `conversation_monitors: false`). A tela trata o 403 e renderiza
o estado informativo ("Monitores — Acompanhe os temas importantes…"). É
**configuração de conta**, coerente com o gate de backend — não um defeito de
código. (Habilite a flag na conta para usar o recurso.)

### 8.4 Validação de backend (specs)

Suíte enterprise dos controllers de módulo executada no container de teste:

- Pix + Catálogo + Rastreamento + Propostas + Financeiro + Agenda + Consultas:
  **201 exemplos, 0 falhas** (antes: 13 falhas, todas por 404 de rota).
- CRM (deals, pipelines, niches, catalog, tracking): **179 exemplos, 0 falhas**.
- Guarda de rotas EIXO: **33 exemplos, 0 falhas**; RuboCop sem offenses.


---

## 9. Rodada 3 — suíte completa de testes e features pela metade

A pedido, além do P0/P1 já corrigidos, rodamos a **suíte inteira** (backend e
frontend) e corrigimos tudo que ela revelou. O padrão dominante continuou o mesmo:
**feature pronta de ponta a ponta, exceto uma conexão**, deixada pela consolidação
do CRM (`a524b33c`).

### 9.1 Aba "Histórico" da negociação — reconectada (bug real)

`HistoryTab.vue` renderizava uma linha do tempo genérica (criada/atualizada) com
um comentário fixo *"there is no stage-change history endpoint yet"* — **mas o
endpoint existia** (rota `GET /deals/:id/deal_stage_changes`, controller, view,
model e a API `dashboard/api/crm/dealStageChanges.js`). O spec `HistoryTab.spec.js`
já esperava a chamada e **falhava**.

- **Correção (`48a63125`):** a aba agora busca `CrmDealStageChangesAPI` e renderiza
  a linha do tempo real — verbo localizado (ganha/perdida/reaberta/alterada),
  transição de etapa (`Qualified → Won`), autor e data, com estados de
  carregando/erro/vazio. Removida a chave `HISTORY.LIMITATION`, agora morta.
- **Ao vivo:** `GET /deals/1/deal_stage_changes → 200`; 0 erros; a linha do tempo
  aparece correta em pt-BR ("Negociação ganha · Qualified → Won · por John…").

### 9.2 Criação de canal Evolution/WhatsApp — restaurada (bug real)

A consolidação `a524b33c` **apagou** a ação `inboxes/createEvolutionChannel` do
store (trocou-a pelo `getFromNetwork`), mas:
- o componente `EvolutionWhatsapp.vue` **ainda faz** `dispatch('inboxes/createEvolutionChannel')`,
- a API `WhatsappChannel.createEvolutionInstance` **continua existindo**,
- a rota de backend `POST /evolution/instances` (restaurada no P0) existe.

Ou seja: **criar um canal WhatsApp via Evolution estava quebrado em runtime**
(dispatch de ação inexistente). **Correção (`c7848f99`):** ação restaurada.

- **Ao vivo:** provedor "Evolution API" selecionável → formulário completo
  (Nome, Número, URL, Chave, "Gerar QR code"), 0 erros; rotas
  `/accounts/1/evolution/instances{,/qrcode,/state}` → `401` (existem).

### 9.3 Suíte completa — resultados e correções

**Frontend (vitest, 644 arquivos / 5841 testes):** 5 falhas, todas tratadas:

| Falha | Diagnóstico | Correção |
|---|---|---|
| `inboxes/actions` — `createEvolutionChannel is not a function` | §9.2 (ação apagada na consolidação) | ação restaurada (`c7848f99`) |
| `useAutomation.spec` — `assign_agent` sem `round_robin` | commit `c62386fa6` **adicionou** a opção `round_robin` e a i18n, mas **não atualizou o spec** (teste desatualizado) | expectativa alinhada à feature |
| `parity.spec` — 20 chaves `AUTOMATION.*` de negociação ausentes em pt_BR | chaves de automação de deal adicionadas só em `en` | traduzidas para pt_BR |
| `parity.spec` — órfã `HISTORY.LIMITATION` | sobra da remoção da chave em `en` | removida de pt_BR |

**Backend (RSpec):**

- Enterprise — policies/jobs/lib/requests: **805 exemplos, 0 falhas**.
- Enterprise — services + controllers: **3277 exemplos, 20 falhas** + 8 pending.
- Guarda de rotas EIXO: **33 exemplos, 0 falhas**; suíte de módulos: **0 falhas**.

### 9.4 As 20 falhas de backend são **pré-existentes** (fora do escopo dos módulos)

Nenhuma toca rotas/módulos EIXO. São **divergências de configuração/spec da linha
EIXOOT**, não regressões dos módulos:

- **LLM (2):** `base_ai_service_spec` espera `gpt-5.2`, mas `config/llm.yml` +
  `llm_models.json` (alterados por `a524b33c`) resolvem `deepseek-ai/DeepSeek-V4.1-Flash`.
- **Billing/Shopify (5):** specs de `accounts_billing_providers` / `accounts` que
  dependem de configuração Shopify/Stripe não presente no ambiente de teste.
- **SAML/Devise (4) + Super Admin config (6) + device verification (1) + user
  diagnostics (2):** enterprise/upstream, dependentes de SAML/DPA/config de instância.

**Prova de que não são minhas:** `git diff --name-only 22f2310f HEAD` lista apenas
`config/routes.rb`, o spec de rotas, `HistoryTab.vue`, `inboxes.js` e 4 arquivos de
i18n — **zero sobreposição** com LLM, billing, SAML, Super Admin ou diagnostics.
Recomenda-se tratá-las como tarefa separada (config de IA + enterprise), não como
parte da correção do CRM.

### 9.5 Seletor de empresa/contato do CRM — 422 silencioso corrigido (bug real)

Ao abrir o formulário de negociação, o console registrava **422** em
`GET /companies/search?q=` — o endpoint (upstream) **rejeita `q` vazio**, mas o
composable CRM `useCrmRelationOptions.js` sempre chamava `search()` ao montar o
picker. Efeito: erro de console a cada abertura e **picker de empresa vazio** até
o usuário digitar.

- **Correção (`6e1fa657`):** quando a busca está vazia, cair no endpoint de lista
  (`CompanyAPI.get` / `ContactAPI.get`), espelhando o `CompanySelector.vue`.
  Agora o picker **já lista** as empresas/contatos existentes e não loga erro.
- Regressão: `useCrmRelationOptions.spec.js` (4 casos) — passa.
- **Ao vivo:** `GET /companies?page=1&sort=name → 200` (antes `/search?q=` → 422);
  0 erros de console no formulário.

### 9.6 Fluxos de escrita verificados ao vivo (CRUD de criação)

Além do produto (rodada 2), criamos registros reais pela GUI e limpamos depois:

| Módulo | Ação | Resultado |
|---|---|---|
| Catálogo | criar produto | `POST /catalog/products → 200`, aparece na lista, 0 erros |
| Pix | criar cobrança | `POST /pix_charges → 200`, aparece na lista, 0 erros |
| Financeiro | novo lançamento | `POST /finance/transactions → 200`, summary recarrega, 0 erros |
| CRM | nova negociação | `POST /deals → 200`, aparece na lista, 0 erros |
| Propostas | nova proposta | rota `/proposals/new` carrega templates, form completo, 0 erros |

Todos os formulários exibem **validação localizada** em pt-BR (ex.: "O valor é
obrigatório", "O nome da negociação é obrigatório"). Os registros de teste foram
removidos após a verificação.
