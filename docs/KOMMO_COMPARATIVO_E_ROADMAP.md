# EIXO × Kommo — Comparativo e Roadmap (Salesbot · CRM · Super Admin)

> Documento de diagnóstico e planejamento. Base: auditoria do ambiente-alvo
> (`/root/build/eixoot-modules`, porta 3100) e documentação oficial do Kommo
> (`support.kommo.com`, `developers.kommo.com`, dez/2026).
>
> Legenda de status: **✅ pronto** · **🟡 parcial** · **❌ ausente** · **⚠️ bug**

---

## 1. Sumário executivo

O EIXO já possui uma base sólida e **funcional** em três frentes — CRM (pipeline),
Salesbot (automação de fluxo) e Super Admin — todas herdadas/consolidadas sobre o
Chatwoot. Frente ao Kommo, que é o benchmark de mercado em "CRM conversacional +
Salesbot visual", o EIXO cobre hoje **~60% do fluxo essencial** do Salesbot e
**~70% das capacidades do CRM**, com lacunas concentradas em:

1. **Editor de automação visual** (grafo arrastável) — existe, mas com UX frágil.
2. **Biblioteca de passos/ações** — menor que a do Kommo (sem webhook, sem
   rodízio/round-robin, sem criação de tarefa, sem qualificação NPS).
3. **Super Admin** — funcional após correção, mas sem recursos de gestão
   (limites/quotas, impersonation, auditoria, saúde por conta) que o Kommo tem.

Dois bugs **bloqueantes** foram encontrados e corrigidos nesta rodada
(detalhe na §6), e o restante das lacunas está mapeado como roadmap priorizado (§7).

---

## 2. O que o Kommo faz (a régua)

### 2.1 Kommo Salesbot (editor visual + linguagem)

O Salesbot do Kommo é um construtor **no-code com "Visual Builder"** (nós e
conexões) sobre uma linguagem JSON estruturada (`question` / `answer` / `finish`),
com limite de 64 KB por bot e capacidade de editar o **código-fonte** do fluxo.

**Gatilhos (triggers):**
- Entrada em etapa do pipeline (funil digital) — *apply to leads already in stage*.
- Conversa nova recebida (handling de chats).
- Agendado (por horário).
- Baseado em comportamento (mensagem, status, campos do contato).

**Blocos / handlers:** `show`, `buttons`, `buttons_url`, `action`, `meta`,
`condition`, `validations`, `preset`, `goto`, `wait_answer`, `find`, `filter`,
`send_internal`, `stop`.

**Tipos de passo (visual):**
| Passo | O que faz |
|---|---|
| Enviar mensagem | Texto, botões, botões com link |
| Condição / filtro | Ramifica por campo, tag, origem, resposta |
| Validação | Regex, e-mail, telefone, intervalo numérico, simples |
| Espera / timer | Atraso por tempo |
| Ação | Ver §2.2 |
| Goto / wait_answer | Salto e espera de resposta |
| Buscar / filtrar | Localiza contato duplicado, item de catálogo |
| Concluir / parar | Encerra o fluxo |

**Placeholders ricos:** `{{contact.name}}`, `{{lead.id}}`, `{{lead.price}}`,
`{{origin}}`, `{{message_text.phone}}`, `{{message_text.email}}`,
`{{regexp./.../}}`, `{{lead.cf.N}}`, `{{rand}}`, `{{current_date}}`, etc.

**Tratamento de erro (error handler):** caminho alternativo quando a mensagem
não é entregue (ex.: cliente bloqueou o bot).

**Helpdesk/NPS:** passo de avaliação de conversa (`{{cf.talk.nps}}`).

### 2.2 Ações de registro que o Salesbot dispara
`unsorted` (aceitar/recusar lead), `change_status` (mover etapa), `set_tag` /
`unset_tag`, `set_custom_fields` (campos lead/contato), `subscribe`/`unsubscribe`
(chat), `add_lead_contact` (cria lead+contato ligados), `set_budget` (valor da
venda, com cálculo), `add_linked_company`, `add_note`, `link` (liga a catálogo),
`change_responsible_user` (responsável), `link_to_unsorted`.

### 2.3 Extensibilidade
- **Salesbot SDK / widgets** — estende handlers com integração própria
  (`widget_request` → webhook para URL externa e resposta de volta).
- **View Source** — editar o JSON bruto quando o visual não basta.

---

## 3. Comparativo — Salesbot

| Recurso (Kommo) | EIXO hoje | Status |
|---|---|---|
| Editor visual com nós/conexões | `FlowCanvas.vue` (Lista/Grafo) | 🟡 |
| Enviar mensagem (texto) | `buildMessageStep` | ✅ |
| Botões / botões com link | Apenas resposta por pergunta (ask) | 🟡 |
| Pergunta + espera resposta | `buildAskStep` | ✅ |
| Condição/ramificação | `buildIfStep` (condições de deal + 2 ramos) | 🟡 |
| Validação (regex/e-mail/telefone) | ❌ | ❌ |
| Espera/timer | `buildWaitStep` | ✅ |
| Ação sobre o deal | `buildActionStep` (ações de deal) | ✅ |
| Mover etapa do pipeline | via ação de deal | ✅ |
| Aplicar/remover tag | via ação | ✅ |
| Definir campos personalizados | via ação | ✅ |
| Atribuir responsável | via ação | ✅ |
| Criar tarefa/nota | ❌ | ❌ |
| Webhook / chamada externa | ❌ | ❌ |
| Rodízio (round-robin) de atendentes | ❌ | ❌ |
| Aguardar resposta → ramificar por valor | `ask` + `if` (parcial) | 🟡 |
| Goto / laço | `buildGotoStep` | ✅ |
| Encerrar fluxo | `buildEndStep` | ✅ |
| Placeholders dinâmicos ricos | Limitado | 🟡 |
| Tratamento de erro de entrega | ❌ | ❌ |
| NPS / avaliação | ❌ | ❌ |
| Gatilho por etapa do pipeline | `trigger` (6 eventos) | ✅ |
| Gatilho por horário de ativação | Horário de ativação | ✅ |
| Gatilho por comportamento (status/campo) | Parcial | 🟡 |
| Canais por inbox | Seletor de canais | ✅ |
| Editar código-fonte (JSON) | ❌ | ❌ |
| SDK / widget próprio | ❌ | ❌ |
| Importar/exportar fluxo | ❌ | ❌ |
| Templates prontos | ❌ | ❌ |
| **UX do editor (nós/arestas/tamanho)** | `FlowCanvas` 520px fixo; setas desconexas | ⚠️ |
| **Criar passo de ação sem erro** | Corrigido nesta rodada | ✅ |

**Leitura:** o EIXO tem o *núcleo conversacional* do Salesbot (mensagem, pergunta,
espera, condição, ação de deal, goto, fim, gatilhos por etapa/horário/canal).
As lacunas são de **profundidade operacional** (webhook, rodízio, tarefa,
validação, NPS, erro) e de **ergonomia do editor visual**.

---

## 4. Comparativo — CRM

| Recurso (Kommo) | EIXO hoje | Status |
|---|---|---|
| Pipelines múltiplos + etapas | Pipeline CRM | ✅ |
| Visão Kanban arrastável | Pipeline Kanban | ✅ |
| Contatos / Empresas | Contatos, Empresas | ✅ |
| Negócios (deals) com valor | Deals com valor | ✅ |
| Campos personalizados (deal/contato/empresa) | Custom attributes | ✅ |
| Tags | Tags | ✅ |
| Tarefas ligadas ao deal | ❌ (nota/atividade?) | 🟡 |
| Notas/atividades | Notas | ✅ |
| Responsável + troca de responsável | ✅ | ✅ |
| Histórico/atividade | Conversation history | ✅ |
| Catálogo de produtos | `catalog` (módulo EIXO) | ✅ |
| Propostas / orçamentos | `proposals` (módulo EIXO) | ✅ |
| Vendas/financeiro | `finance` (módulo EIXO) | ✅ |
| Ligar lead↔contato↔empresa | ✅ | ✅ |
| Busca/duplicados | Parcial | 🟡 |
| Automação por etapa (regras) | Salesbot (trigger) | 🟡 |
| Relatórios / dashboards de funil | ❌ (básico) | 🟡 |
| Metas e previsão de vendas | ❌ | ❌ |
| Round-robin / distribuição de leads | ❌ | ❌ |
| Multi-moeda | ❌ | ❌ |
| Webforms / captura | Conversacional (inbox) | 🟡 |
| Permissões por pipeline | ❌ | ❌ |

**Leitura:** em CRM puro o EIXO é competitivo e até **superior** em alguns
módulos verticais (catálogo, propostas, financeiro, PIX, agenda, consultas).
As lacunas são **operação de vendas** (tarefas, relatórios, metas, rodízio,
multi-moeda, permissões por pipeline).

---

## 5. Comparativo — Super Admin

| Recurso (Kommo/plataforma) | EIXO hoje | Status |
|---|---|---|
| Listar contas | `/accounts` | ✅ |
| Listar usuários | `/users` | ✅ |
| Sobre / Getting Started | Corrigido nesta rodada | ✅ |
| Status da instância | `/instance_status` | ✅ |
| Configurações | `/settings` | ✅ |
| Criar/editar conta | ✅ | ✅ |
| Login + MFA | Funciona (senha + `mfa_code`) | ✅ |
| **Impersonation (assumir conta)** | ❌ | ❌ |
| **Planos/limites/quotas por conta** | ❌ | ❌ |
| **Auditoria de ações do admin** | ❌ | 🟡 |
| **Saúde por conta (uso, erros, filas)** | ❌ | ❌ |
| **Feature flags por conta** | Flags por conta (parcial) | 🟡 |
| **Gestão de agentes/atribuição global** | ❌ | ❌ |
| **Billing / cobrança** | ❌ | ❌ |
| **Bloqueio/suspensão de conta** | ❌ | ❌ |

**Leitura:** o Super Admin saiu de **100% quebrado** (rotas ausentes + 500 de
i18n — ver §6) para **100% navegável em pt-BR**. Ainda é um painel de
*administração básica*; falta o que torna o painel *operacional* (impersonation,
quotas, saúde, billing, auditoria).

---

## 6. Bugs encontrados e corrigidos nesta rodada

### 6.1 Super Admin 100% quebrado (consolidação)
- `super_admin_getting_started_path` e `super_admin_about_path` → **NameError**
  (rotas não migradas). **Correção:** adicionar `resource :getting_started` e
  `resource :about, controller: 'abouts'` em `config/routes.rb`.
- Página **About** → **HTTP 500** (`undefined method 'each' for SafeBuffer`)
  porque as chaves `super_admin.about.*` existiam só em `en.yml` e o locale ativo
  é **pt**. **Correção:** bloco `about` completo em `pt_BR.yml` + paridade `en.yml`.
- **Getting Started** quebrado por chaves dropadas de `pt_BR.yml`.
  **Correção:** restauradas em `pt_BR.yml` e `en.yml` + labels de navegação.
- **Verificação:** `/super_admin`, `/getting_started`, `/about`, `/accounts`,
  `/users`, `/settings`, `/instance_status` → **todos HTTP 200** em português.
- **Lição de locale:** como `default_locale = pt_BR`, toda chave nova precisa
  existir em `pt_BR.yml` (não só `en.yml`).

### 6.2 Salesbot — criar passo de ação quebrava o editor (bloqueante)
- Sintoma: em "Novo fluxo", adicionar um passo de **Ação** quebrava a renderização
  (`Cannot read properties of undefined (reading 'inputType')`) e o fluxo
  **não podia ser construído**.
- Causa: `showActionInput(actionTypes, action_name)` fazia
  `automationActionTypes.find(i => i.key === action).inputType` **sem guarda**;
  um passo de ação recém-criado tem `action_name = ''` → `undefined.inputType`.
- Impacto: atingia **lista e grafo** (ambos renderizam o mesmo input).
- **Correção:** `return !!actionType?.inputType;` em
  `app/javascript/dashboard/helper/automationHelper.js`.
- **Regressão:** 2 specs novos (`action desconhecida` e `action vazia` → `false`).
  `automationHelper.spec.js`: **40/40 verdes**; ESLint limpo.

### 6.3 Salesbot — UX do editor visual (não-bloqueante, em aberto)
- Canvas com **altura fixa 520px** dentro do modal (`width="2xl"`), setas com
  `NODE_HEIGHT=160` nominal → retângulos/arestas parecem **desconectados**.
- Editor abre dentro de **modal estreito**; em telas menores o grafo fica apertado.
- Botões de passo truncados ("Adicl…", "Adic…", "+ A…").
- → tratado como item de UX no roadmap (§7, P1).

> Observação importante de ambiente: o "Novo fluxo não abre" que apareceu em
> testes iniciais era, em grande parte, **o Vite dev server muito lento**
> (60–86s por load) — não um bug. Em sessão limpa, o dialog abre corretamente.

---

## 7. Roadmap priorizado

### P0 — Bloqueantes de consolidação (esta entrega)
- [x] Corrigir rotas + i18n do Super Admin (About / Getting Started).
- [x] Corrigir `showActionInput` (criar passo de ação).
- [x] Regressões JS verdes + ESLint limpo.
- [ ] Commitar correções (§6) no branch `feat/consolidar-crm-pipeline`.
- [ ] Push em `torresguilherme/eixo` + PR → `main` (com ticket Linear).

### P1 — Ergonomia do Salesbot (próxima sub-fase)
- [ ] **Redesenhar o editor visual**: canvas em tela cheia (ou drawer), altura
      responsiva, arestas alinhadas ao centro real do nó, zoom/pan.
- [ ] Nós com **âncoras de conexão visíveis** e preview da aresta ao arrastar.
- [ ] Corrigir truncamento dos botões de passo.
- [ ] Estados vazios e de carregamento claros (spinner honesto, sem "flash").
- [ ] Testes de interação do canvas (vitest + Playwright).

### P2 — Profundidade do Salesbot (paridade Kommo)
- [ ] Passo **Webhook / chamada externa** (`widget_request` equivalente).
- [ ] Passo **Rodízio (round-robin)** de atendentes.
- [ ] Passo **Criar tarefa / nota** ligada ao deal.
- [ ] **Validação** de resposta (regex, e-mail, telefone, intervalo).
- [ ] **Tratamento de erro de entrega** (caminho alternativo).
- [ ] **NPS / avaliação de conversa**.
- [ ] **Placeholders dinâmicos ricos** (`{{lead.cf.N}}`, `{{message_text.phone}}`…).
- [ ] Botões interativos (`buttons` / `buttons_url`) como passo de 1ª classe.
- [ ] **Templates de fluxo** + importar/exportar (JSON).
- [ ] Gatilho por **comportamento** (mudança de status/campo) pleno.

### P3 — CRM operacional
- [ ] Relatórios/dashboards de funil (conversão por etapa, tempo em etapa).
- [ ] **Metas e previsão de vendas**.
- [ ] **Tarefas** ligadas ao deal (checklists, prazos, lembretes).
- [ ] **Round-robin / distribuição automática** de leads.
- [ ] **Multi-moeda**.
- [ ] **Permissões por pipeline**.
- [ ] Busca e detecção de **duplicados**.

### P4 — Super Admin operacional
- [ ] **Impersonation** (assumir conta para suporte).
- [ ] **Planos / limites / quotas** por conta.
- [ ] **Saúde por conta** (uso, erros, filas, jobs).
- [ ] **Auditoria** de ações do admin.
- [ ] **Bloqueio/suspensão** de conta.
- [ ] **Feature flags por conta** (UI).
- [ ] (Opcional) **Billing** / integração de cobrança.

### P5 — Extensibilidade e ecossistema
- [ ] **SDK/plugins** para passos customizados (equivalente Salesbot SDK).
- [ ] Editar **código-fonte do fluxo** (JSON avançado).
- [ ] Marketplace/templates da comunidade.

---

## 8. Recomendação de sequência

1. **Fechar P0** (commit + PR + ticket) — destrava a consolidação.
2. **P1** — o editor visual é o que o usuário mais sente; alto impacto, baixo risco.
3. **P2** — paridade funcional com o Kommo no Salesbot (webhook, rodízio, tarefa,
   validação) é o maior diferencial competitivo.
4. **P3/P4** — operação de vendas e painel administrativo conforme demanda.
5. **P5** — ecossistema, quando houver base de usuários.

---

## 9. Evidências da validação

- **Super Admin (HTTP):** 7 rotas → `200`, conteúdo em pt-BR.
- **Salesbot:** dialog "Novo fluxo" abre; passo de ação renderiza após o fix.
- **JS:** `automationHelper.spec.js` **40/40** verdes; ESLint sem erros.
- **Rails (prévio):** 1574 examples, 0 failures (4 pending MFA).
- **Ambiente:** porta 3100 = `eixoot_modtest-rails-1` (= alvo autoritativo).
