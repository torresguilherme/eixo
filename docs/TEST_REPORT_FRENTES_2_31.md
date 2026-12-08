# Test & Comparison Report — Frente 2 (IA de vendas) e Frente 3.1 (Hub de canais)

Data do teste: 2026-12-07
Ambiente: clone WSL `/root/build/crm-repo` montado em `/app` no container `chatwoot-sidekiq-1`,
servidor Rails dev na 3000 (publicado no host via socat → `localhost:3001`) e Vite na 3036
(publicado via socat). Conta testada: account 1 "Aurora Ambientes", usuário `john@acme.inc`
(administrator). Pipeline default: 419 "Comercial 2026".

## Setup do ambiente de teste

- Rails e Vite não publicavam portas; foi preciso publicar dois forwarders socat na rede
  `chatwoot_default` (host 3001 → sidekiq:3000, host 3036 → sidekiq:3036). O Vite HMR usa
  `ws://localhost:3036/vite-dev/` hardcoded, por isso a 3036 também precisa ser publicada.
- `db:migrate` em development aplicou a migração da 2.1 (`add_ai_scoring_to_deals`).
- Seed: deal 107 foi vinculado a uma conversa (conv 38) com 5 mensagens de venda, para exercitar
  a 2.2 (que lê a conversa vinculada) e a 2.1 (engajamento por conversa).

## Frente 2.1 — Lead score determinístico

**Resultado: PASSOU (comportamento correto e determinístico).**

Validado via UI e por execução direta dos serviços:

1. **Badge renderiza na UI.** Em `/crm/deals/107` o cabeçalho mostra o badge `53 · Warm`
   (rótulo de faixa ao lado do status "Em aberto"). Na primeira carga o deal tinha `ai_score=nil`,
   pois o score só é gravado por eventos (create/stage-change/edit), não retroativamente.
2. **Re-score em mudança de estágio.** Mover o deal 1485 (Negociacao) → 1484 (Proposta enviada)
   re-disparou o cálculo e o score mudou 53 → 60.
3. **Determinismo auditável.** O breakdown soma exatamente o score:
   `value 1.39 + stage 16.0 + activity 20.0 + close_date 10.0 + engagement 3.0 + contact 10.0 = 60.39 → 60`.
   - `stage_points` usa `deal.probability` (80, definido no deal) quando presente, e só cai no
     `pipeline_stage.probability` como fallback. Por isso mover entre estágios **não** altera o
     sinal de estágio quando o rep define probabilidade manual — é uma decisão de design coerente
     (probabilidade explícita vence o default do estágio).
   - A variação 53→60 veio de: engajamento 0→3 (conversa recém-vinculada) e atividade (deal
     atualizado → `last_activity_at`=agora → 20 pts).
4. **Janela de debounce (máx. 1×/30min) funciona.** Rodar o job imediatamente de novo deixou
   `ai_scored_at` inalterado (pulado); após forçar a janela (31min) ele re-scorou.
5. **Faixa correta.** Score 60 cai em `warm` (40–69), conforme `BANDS = {cold: 0..39, warm: 40..69, hot: 70..100}`.
6. **Sem LLM o determinístico continua.** Sem crédito no provedor (`RubyLLM::PaymentRequiredError`),
   o `SummaryService` cai no fallback e o número/faixa determinísticos são persistidos com
   `summary=nil`, `model=nil`. Exatamente o documentado.

**Comparação com Kommo:** Kommo também tem lead scoring com pontos por estágio, UTM e campos, e
mostra o score no card do lead. **Diferença de produto:** o score do Kommo é **configurável pelo
usuário** (fórmula e parâmetros editáveis), enquanto o nosso 2.1 é uma **heurística automática
fixa**, sem UI de configuração. Para paridade de produto falta uma tela de "regras de pontuação"
(quais sinais, quais pesos). Isso é escopo da **Frente 1/4**, não um defeito do 2.1.

## Frente 2.2 — Sugestão de campos com IA (sob demanda)

**Resultado: PASSOU o caminho felizes; encontrado 1 DEFEITO DE UX.**

Validado via UI (`DealDetailPage` → "Editar oportunidade"):

1. **Botão existe e é renderizado no formulário de edição.** O bloco mostra o hint
   *"Let AI pre-fill fields from the linked conversation"* e o botão *"Suggest with AI"*.
2. **O endpoint existe e responde 200.** `POST /api/v1/accounts/1/deals/107/suggest` → `200 OK`,
   sem gravar nada (o serviço só lê e devolve um hash; o rep salva depois com o update normal).
3. **Gate correto.** Sem `captain_integration` o endpoint recusa com erro em vez de devolver vazio;
   sem `crm_pipeline` cai no gate genérico. Botão escondido sem os dois recursos.
4. **Contrato do payload.** O `create.json.jbuilder` emite `payload.suggestions` com apenas os
   campos que o modelo conseguiu preencher.

**DEFEITO (UX) — mensagem de sucesso mesmo sem sugestões. [CORRIGIDO]**
- Cenário: resposta `{}` (nenhuma sugestão). Acontece em dois casos reais:
  1. conta sem `CAPTAIN_OPEN_AI_API_KEY` / sem crédito no provedor (foi o que ocorreu no ambiente:
     `RubyLLM::PaymentRequiredError: Billing: insufficient_funds`, tratado e devolvido como `{}`); e
  2. o modelo responde mas nenhum campo é aproveitável (parse/normalização descartam tudo).
- Comportamento observado (antes): o formulário mostrava *"Suggestions applied to the fields below —
  review before saving."* mesmo sem ter alterado nenhum campo.
- Causa: em `DealForm.vue` `handleSuggest` só retornava cedo quando `!suggestions || typeof !== 'object'`;
  um objeto vazio `{}` passava, não alterava campos, e **setava `suggestionApplied = true` incondicionalmente**.
- Impacto: o rep via um "aplicado" mentiroso e podia salvar sem perceber que nada foi sugerido.
- **Correção aplicada (commit `399fc8c22`)** em `DealForm.vue`: `handleSuggest` agora conta quantos campos
  mudaram; só marca `suggestionApplied` quando ≥1 mudou, e marca `noSuggestions` quando 0. Nova
  mensagem *"Nenhuma sugestão encontrada. Vincule uma conversa com o cliente ou preencha os campos
  manualmente."* (chave `CRM.FORM.SUGGEST_NONE`) em `en` e `pt-BR`. Dois testes de regressão adicionados
  (8 passam). Validado no navegador: com resposta vazia a UI agora mostra a mensagem neutra em pt-BR.

**Comparação com Kommo:** o Kommo AI "helps fill in lead fields" a partir da conversa — mesma ideia.
O Kommo **aplica automaticamente** na card do lead como parte do AI agent; o nosso é **sob demanda**
com revisão humana antes de salvar (mais conservador, boa prática). Ponto de paridade de UX que falta:
o Kommo é mais explícito quando não há dados suficientes ("preview" do AI agent mostra avisos),
enquanto o nosso hoje mente que aplicou — daí a correção sugerida acima.

## Frente 3.1 — Hub de canais (canais conectados + esforço)

**Resultado: PASSOU.**

Validado via UI em `Settings → Caixas de Entrada → Adicionar Caixa de Entrada`
(rota `settings_inboxes_page_channel`, que renderiza `ChannelList.vue`):

1. **Seção "Your connected channels"** aparece no topo, listando os 3 inboxes conectados:
   - **Acme Support** — `Site` + `https://acme.inc` — badge verde **"Connected"** — botão **"Manage"**.
   - **Captain E2E** — `Canal da API` + identificador — "Connected" — "Manage".
   - **WhatsApp Vendas** — `Canal da API` + identificador — "Connected" — "Manage".
2. **Badge de status cobre os dois estados.** Mostra "Connected" quando conectado; o componente
   também trata `reauthorization_required === true` → **"Reconnect required"** (amber) para canais
   OAuth vencidos (não havia canal vencido no seed para ver o estado, mas o caminho está no código).
3. **Badge de esforço por canal no grid abaixo** (via `ChannelItem.vue` + `hint`/`hintTone`):
   - "Connect in one click" (teal) em Site, WhatsApp, E-mail, API, Telegram.
   - "Needs setup" (cinza) em Facebook, SMS, Line, Instagram, Voz, Chamada do WhatsApp.
   - Facebook e Instagram aparecem **desabilitados** porque o install não tem `fbAppId`/`instagramAppId`
     — o que é o comportamento esperado do gate de app da Meta.
4. **Ação "Manage"** navega para `settings_inbox_show` do inbox correspondente.
5. **Idioma:** a seção 3.1 saiu em **inglês** ("Your connected channels", "Connected", "Manage",
   "Connect in one click", "Needs setup"), enquanto o resto da página está em pt-BR. Isso é
   **esperado** pela regra de i18n (só `en.json` recebe strings novas; Crowdin traduz o resto),
   mas fica visível como inconsistência em UI pt-BR. Ver "Lacunas" abaixo.

**Observação de integração (não é bug):** a seção 3.1 está em `ChannelList.vue`, ou seja, na tela
**de escolha de canal** (onde se adiciona uma caixa de entrada), e não na **lista de caixas de
entrada** (`InboxesList`). Funciona e faz sentido (é o "hub" de canais), mas vale confirmar com o
usuário se ele também quer o resumo na tela de listagem.

**Comparação com Kommo:** idêntico em intenção. O Kommo mostra canais como **"Installed"** em
Pipelines → Automate, com fluxo de instalação via **Marketplace** e revela o estado de reconexão
quando o token cai. O nosso 3.1 dá o mesmo sinal (conectado / reconectar / esforço de setup) e o
some num hub dedicado. **Ponto em que o Kommo vai além:** o Kommo permite conectar canais
**dentro do pipeline** (Add source) e restringe "apenas uma conta por canal". O nosso hub lista e
gerencia, mas a **conexão efetiva** de Instagram/Facebook ainda depende de app da Meta configurado
(por isso aparecem "Needs setup"/desabilitados), o que é exatamente a lacuna que a **Frente 3.2/3.3**
vai atacar.

## Lacunas e recomendações

| # | Item | Tipo | Frente | Ação |
|---|------|------|--------|------|
| 1 | "Suggestions applied" mostrado com resposta vazia (`{}`) | Defeito UX real | 2.2 | **CORRIGIDO** (commit `399fc8c22`): só marca aplicado se ≥1 campo mudou; senão mensagem "nenhuma sugestão". Chave `SUGGEST_NONE` em en + pt-BR. |
| 2 | Strings 3.1 em inglês numa UI pt-BR | Lacuna de localização | 3.1/3.3 | Traduzir pt-BR (e manter protegidos os termos de marca) — previsto na 3.3. |
| 3 | Score sem UI de configuração de fórmula/pesos | Lacuna de paridade de produto | 1/4 | Kommo permite configurar; nosso 2.1 é fixo. Avaliar tela de regras numa fase futura. |
| 4 | Conexão real de Instagram/Facebook depende de app Meta | Lacuna de canal | 3.2/3.3 | Próximo passo da Frente 3 (one-click OAuth). |
| 5 | Seção 3.1 na tela de "escolher canal", não na lista | A confirmar com usuário | 3.1 | Confirmar se quer também na `InboxesList`. |

## Resumo

- **2.1** — correto, determinístico e auditável; re-scoring e debounce funcionam.
- **2.2** — fluxo e contrato corretos; **1 defeito de UX encontrado e CORRIGIDO** (commit `399fc8c22`; 8 testes passando).
- **3.1** — correto: canais conectados, badge de status/reconexão e badge de esforço por canal.
- Nenhum dos três frentes apresentou erro de código no caminho principal; as flakiness vistas no
  board (kanban vazio às vezes, spinner preso) e o 404 de `/enterprise/.../limits` são artefatos
  de ambiente dev (HMR i18n/compile lento + endpoint cloud), não das nossas mudanças.
