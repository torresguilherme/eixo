# EIXO — rodada 13: "Configurar" direto no formulário + instalação com acesso total

Data: 2026-12-03 · Branch: `main` · Base: `93afb69cf`
Testes na GUI em `http://localhost:3100`, conta 1 "Aurora Ambientes" (locale
`pt_BR`), sessão `qa@acme.inc`.

Dois ajustes no caminho de quem **acabou de instalar** o EIXO na VPS:

1. O botão "Configurar" das etapas pendentes do guia ("Primeiros passos") agora
   **abre o formulário de criação** do recurso, em vez de só levar à listagem
   vazia (um clique a menos por etapa).
2. Toda conta nova nasce com os **8 módulos da fork habilitados** — o admin
   criado na instalação já tem acesso total ao app e só precisa cadastrar a
   equipe.

---

## 1. "Configurar" abre o fluxo de criação

### Deep-link por etapa

`setupGuideSteps.js` ganhou dois campos opcionais, usados só quando a etapa ainda
**não** está concluída:

- `openRouteName`: rota de criação dedicada (ex.: `settings_inbox_new`,
  `settings_teams_new`, `portals_new`, `crm_settings_index`).
- `openQuery`: `?new=1` para telas que criam por **modal** sobre a listagem.

`gettingStarted/Index.vue#openStep` decide o destino:

```js
const isDone = statusFor(step.id) === 'done';
const shouldCreate = !isDone && (step.openRouteName || step.openQuery);

router.push({
  name: shouldCreate && step.openRouteName ? step.openRouteName : step.routeName,
  params: { accountId: accountId.value },
  query: shouldCreate && step.openQuery ? step.openQuery : {},
});
```

Etapa **pendente** → vai para o fluxo de criação. Etapa **concluída** ("Abrir") →
segue para a tela de trabalho (`routeName`), como antes.

| Etapa | Pendente abre | Concluída abre |
| --- | --- | --- |
| Perfil da empresa | `settings/general` | idem |
| Canais de atendimento | `settings/inboxes/new` | `settings/inbox_list` |
| Equipe de atendimento | `?new=1` → "Adicionar agente" | idem |
| Equipes | `settings/teams/new` | `settings/teams` |
| Respostas prontas | `?new=1` → "Adicionar resposta pronta" | idem |
| Etiquetas | `?new=1` → "Adicionar etiqueta" | idem |
| Automações | `?new=1` → "Adicionar regra de automação" | idem |
| Central de ajuda | `portals/new` | `portals` |
| CRM | `crm/settings?new=1` → "Novo funil" | `crm/pipeline` |
| Catálogo & estoque | `?new=1` → "Novo produto" | idem |
| Financeiro | `?new=1` → "Nova conta" | idem |
| Agenda | `?new=1` → "Novo evento" | idem |

### Composable `useOpenNewFromQuery`

Novo `dashboard/composables/useOpenNewFromQuery.js`: lê `?new=1` **no mount**,
abre o diálogo e remove o parâmetro com `router.replace`, para que recarregar ou
compartilhar a URL não reabra o formulário. Ligado em 8 telas:

`settings/{agents,automation,canned,labels}/Index.vue`,
`catalog/pages/ProductsPage.vue`, `finance/pages/FinanceAccountsPage.vue`,
`calendar/pages/CalendarEventsPage.vue`, `crm/pages/SettingsPage.vue`.

### Bug encontrado na GUI: remount por causa do query

Nas telas de **Configurações**, o `SettingsWrapper.vue` troca a `:key` do
`<router-view>` de `route.path` para `route.fullPath` a menos que a rota declare
`meta.reuseOnQueryChange`. Como o composable fazia `router.replace` para limpar
`?new=1`, a `fullPath` mudava e a página **remontava**, descartando o modal recém
aberto. Correção: `reuseOnQueryChange: true` nas rotas
`canned_list`, `labels_list` e `agent_list` (automação já tinha). As telas dos
módulos da fork não usam esse wrapper, por isso já funcionavam.

---

## 2. Conta nova já nasce com acesso total

`config/features.yml`: os 8 módulos da fork passaram de `enabled: false` para
`enabled: true`:

`crm_pipeline`, `catalog`, `tracking`, `proposals`, `pix`, `finance`,
`calendar`, `consultations`.

Mecanismo (confirmado): o `ConfigLoader` grava o `features.yml` em
`InstallationConfig['ACCOUNT_LEVEL_FEATURE_DEFAULTS']`; `Featurable`
(`before_create :enable_default_features`) liga na criação da conta todas as
features com `enabled: true`. Numa instância *custom branded* (a EIXO), a
exibição do menu/resource depende só da feature flag (`usePolicy` →
`isACustomBrandedInstance`), então a conta nova enxerga todos os módulos.

Para o ambiente de teste refletir uma instalação limpa, o
`ACCOUNT_LEVEL_FEATURE_DEFAULTS` do banco de teste foi atualizado a partir do
`features.yml` novo (39 features habilitadas, incluindo os 8 módulos). Nenhum
rebuild de imagem — apenas atualização de configuração/restart.

---

## Verificação E2E na GUI (Playwright MCP)

1. **Guia** — `/app/accounts/1/getting-started` abre com "Primeiros passos". As
   etapas pendentes mostram "Configurar / Concluir / Pular"; as detectadas só
   "Abrir". Console **0 erros** (3 warnings pré-existentes).
2. **Modal `?new=1`** — navegando direto para a listagem com `?new=1`, o diálogo
   abre e a URL perde o parâmetro:
   - `settings/canned-response/list` → "Adicionar resposta pronta";
   - `settings/labels/list` → "Adicionar etiqueta";
   - `settings/agents/list` → "Adicionar agente a seu time";
   - `settings/automation/list` → formulário "Adicionar regra de automação".
3. **Deep-link de criação** — rotas dedicadas abrem o formulário:
   `settings/inboxes/new`, `settings/teams/new`, `portals/new`.
4. **Módulos da fork** — `?new=1` abre o formulário e limpa o parâmetro:
   - `crm/settings` → "Novo funil";
   - `catalog/products` → "Novo produto";
   - `finance/accounts` → "Nova conta";
   - `calendar/events` → "Novo evento".
5. **Fluxo real (clique no guia)** — clicar "Configurar" em "Respostas prontas",
   "Agenda" e "Catálogo & estoque" leva à tela certa **com o formulário já
   aberto**.
6. **Instalação (admin + acesso total)** — simulando o caminho do
   `Installation::OnboardingController` (`AccountBuilder` com `super_admin: true`,
   `confirmed: true`) dentro de uma transação **revertida** (nenhum dado
   persistido):
   - `user_type = SuperAdmin`, administrador da conta;
   - **8/8** módulos da fork habilitados na conta nova.

Nenhuma imagem Docker foi reconstruída. Dados de teste preservados (inbox 179/180).

---

## Validação automatizada

- `spec/models/account_spec.rb`
  - novo bloco **"EIXO module defaults for new accounts"**: conta nova nasce com
    os 8 flags habilitados (1 exemplo);
  - corrigida a expectativa desatualizada de `flag_mapping['feature_flags_ext_1']`
    (faltavam os bits de `crm_pipeline`…`consultations`); o teste já falhava no
    `HEAD` e agora reflete o mapeamento real derivado do `features.yml`.
  - Rodado no container: os dois exemplos focados **0 falhas**; RuboCop **0
    ofensas**.
- Frontend: `useOpenNewFromQuery.spec.js` (2), `setupGuideSteps.spec.js` (4),
  `useSetupGuideProgress.spec.js` (8) → **14 exemplos, 0 falhas**.
- `npx eslint` nos 16 arquivos alterados → **0 erros** (13 warnings de i18n
  dinâmico já existentes).

---

## Observações

- Instagram segue adiado (exige app Meta + túnel HTTPS público).
- A geração do admin na VPS já era o comportamento existente do Chatwoot
  (`db/seeds.rb` arma `CHATWOOT_INSTALLATION_ONBOARDING` em produção →
  `/installation/onboarding` → `AccountBuilder`); esta rodada garante que a
  **conta criada já vem com os módulos da fork ligados**.
- Identificadores externos inalterados: imagem `eixoot/evolution-api`, stack
  `eixoot_modtest`.
