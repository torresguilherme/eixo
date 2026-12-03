# EIXO — rodada 12: roadmap de instalação guiado ("Primeiros passos")

Data: 2026-12-03 · Branch: `main` · Commit: `fe438c557`

Guia de configuração que acompanha o administrador desde a criação da conta até
configurar todos os recursos do negócio, com etapas puláveis. Testes na GUI em
`http://localhost:3100`, conta "Aurora Ambientes" (conta 1, locale `pt_BR`),
tema escuro, sessão `qa@acme.inc`.

---

## O que foi entregue

### Página do guia (revisável)

- Nova rota no shell do app: `accounts/:accountId/getting-started`
  (`name: setup_guide_index`, administrador). Fica **fora** do onboarding, então
  pode ser reaberta a qualquer momento e não bloqueia a navegação.
- Componente `routes/dashboard/gettingStarted/Index.vue`, com 3 seções
  ("Seu espaço de trabalho", "Atendimento no dia a dia", "Para o seu negócio") e
  12 etapas, cada uma apontando para uma tela já existente do dashboard:
  perfil da conta, canais, equipe, equipes, respostas prontas, etiquetas,
  automações, central de ajuda, CRM, catálogo, financeiro e agenda.
- Barra de progresso ("N de 12 etapas concluídas"), botão "Verificar de novo"
  (relê os detectores) e "Ir para o painel".
- Cada etapa tem "Configurar/Abrir", "Concluir" e "Pular/Retomar" (conforme o
  estado). Recursos sem detector podem ser marcados como concluídos ou pulados
  manualmente.

### Detecção automática (best-effort)

`useSetupGuideProgress.js` marca como concluídas as etapas que já existem,
lendo stores que o dashboard já carrega:

| Etapa | Fonte |
| --- | --- |
| Perfil da empresa | `account.custom_attributes.website` |
| Canais de atendimento | `inboxes/getInboxes` |
| Equipe de atendimento | `agents/getAgents` (mais de um agente) |
| Equipes | `teams/getTeams` |
| Etiquetas | `labels/getLabels` |
| Central de ajuda | `portals/count` |

CRM, catálogo, financeiro, agenda, automações e respostas prontas ficam com
marcação manual (esses módulos não registram store no core).

### Persistência

- `PATCH /api/v1/accounts/:id/onboarding/setup_guide` com
  `{ step_id, status }` (`status` ∈ `configured` | `skipped` | `pending`),
  restrito a administrador.
- O progresso é gravado em
  `account.custom_attributes.setup_guide = { configured: [], skipped: [] }` e
  devolvido no payload da conta (`setup_guide`), sem tocar no `onboarding_step`.
- `step_id` é validado por formato (`[a-z0-9_]+`); `status` fora da lista ou id
  inválido retorna `422` sem alterar nada.

### Handoff do onboarding (self-hosted)

Em instalações self-hosted, ao concluir "Detalhes da conta" a conta **não**
entra mais no passo de inbox da nuvem: o onboarding é finalizado e o cliente
leva o administrador direto para `/getting-started`. Na nuvem o comportamento
permanece o de antes (`inbox_setup`).

### Acesso e i18n

- Item "Primeiros passos" no menu do perfil (`SidebarProfileMenu.vue`), visível
  só para administrador, apontando para a página do guia.
- Textos em `i18n/locale/{en,pt_BR}/setupGuide.json` e
  `SIDEBAR_ITEMS.SETUP_GUIDE` em `settings.json`. Nada de string fixa em inglês
  na interface em pt-BR.

---

## Verificação E2E na GUI (Playwright MCP)

1. **Página revisável** — `/app/accounts/1/getting-started` abre no shell do app
   com a barra lateral, título "Primeiros passos" e "4 de 12 etapas
   concluídas". Console **0 erros**.
2. **Detecção automática** — "Canais de atendimento", "Equipe de atendimento" e
   "Etiquetas" aparecem como **Detectado** e só oferecem "Abrir"; "Perfil da
   empresa", "Equipes", "CRM" etc. aparecem **pendentes** com
   "Configurar/Concluir/Pular".
3. **Pular/Retomar** — "Pular" em "Equipes" dispara
   `PATCH .../onboarding/setup_guide` → **200**; o selo muda para **Pulado**, o
   botão vira "Retomar" e o progresso **não** conta a etapa.
4. **Concluir** — "Concluir" no CRM dispara o PATCH → **200**; selo
   **Concluído**, botão "Abrir" e o progresso passa de "3" para
   "4 de 12".
5. **Persistência** — recarregando a página, CRM continua "Concluído" e Equipes
   "Pulado"; o backend devolve
   `setup_guide: { configured: ["crm"], skipped: ["teams"] }`.
6. **Navegação** — "Configurar" em "Respostas prontas" leva a
   `/app/accounts/1/settings/canned-response/list`. As 12 rotas-alvo existem no
   router (verificado em runtime; nenhuma ausente).
7. **Menu do perfil** — o item "Primeiros passos" aparece no menu e navega para
   `/app/accounts/1/getting-started`.
8. **Handoff do onboarding** — com `onboarding_step = account_details` forçado
   na conta 1, ao abrir qualquer página do app o guard redireciona para
   `/app/accounts/1/onboarding`; ao concluir o formulário (self-hosted), o app
   finaliza o onboarding e cai em `/app/accounts/1/getting-started`. O
   `website`/`onboarding_step` temporários usados no teste foram **removidos**
   em seguida (conta 1 restaurada; nome/locale intactos).

Limpeza: ao final, `setup_guide = { configured: ["crm"], skipped: ["teams"] }`
foi mantido como estado de demonstração. Nenhum dado de teste apagado
(inboxes 179/180 preservados).

### Instalação limpa (conta nova)

Teste de primeira instalação, sem forçar estado. Como o auto-cadastro está
desabilitado (`ENABLE_ACCOUNT_SIGNUP=false`), a conta foi criada pelo mesmo
`AccountBuilder` do fluxo de cadastro (admin confirmado, locale `pt_BR`):

- Conta **736** "Instalacao Limpa EIXO", admin `instalacao.eixo@gmail.com`.
- Primeiro login cai no onboarding (`account_details`); ao concluir os
  detalhes da conta, o app **finaliza o onboarding e abre direto
  `/app/accounts/736/getting-started`** — sem nenhum redirecionamento manual.
- Progresso inicial coerente: **"1 de 12"** (só "Perfil da empresa" detectado,
  porque o site foi informado); canais, equipe e etiquetas pendentes.
- "Pular" em "Canais de atendimento" dispara
  `PATCH /api/v1/accounts/736/onboarding/setup_guide` → **200**; após recarregar,
  a etapa continua **Pulado** (botão "Retomar") e o progresso segue "1 de 12".
  Backend: `setup_guide = { skipped: ["inbox"], configured: [] }`,
  `onboarding_step` nulo.
- Menu do perfil mostra **"Primeiros passos"** e navega para
  `/app/accounts/736/getting-started`.
- Console **0 erros** durante todo o fluxo; interface 100% em pt-BR.

A conta 736 foi mantida no ambiente de teste (dados de teste não são apagados).
Nenhuma imagem Docker foi reconstruída — apenas restart dos containers.

---

## Validação automatizada

- `spec/controllers/api/v1/accounts/onboardings_controller_spec.rb` —
  **21 exemplos, 0 falhas**. Cobre o novo endpoint: não autenticado, agente
  (não-admin), grava `configured`, move entre `configured`/`skipped` sem
  duplicar, limpa com `pending`, rejeita `status` desconhecido e `step_id`
  inválido.
- `gettingStarted/specs/useSetupGuideProgress.spec.js` — 8 exemplos: status por
  detecção/configured/skipped, contagem de progresso, marcar/pular/retomar,
  refresh dos detectores e alerta de erro.
- `store/modules/specs/account/actions.spec.js` — `#updateSetupGuide` faz o
  PATCH e atualiza a conta.
- `i18n/specs/index.spec.js` — 2 exemplos: as novas chaves carregam sem
  colisão em `en`/`pt_BR`.
- `npx eslint` nos arquivos alterados — **0 erros** (apenas warnings de chave
  i18n dinâmica, esperados para uma lista dirigida por dados).

---

## Observações

- Instagram segue adiado (exige app Meta + túnel HTTPS público).
- Erros transitórios de WebSocket `/cable` aparecem durante o restart dos
  containers de teste; reconectam sozinhos e não estão ligados a esta mudança.
- Infra da stack de teste: a cópia de execução (WSL `root/build/eixoot-modules`)
  foi sincronizada e os bits de execução reaplicados, incluindo
  `docker/entrypoints/helpers/pg_database_url.rb` (necessário para o entrypoint
  detectar a porta do Postgres). Nenhum identificador externo mudou
  (`eixoot/evolution-api`, stack `eixoot_modtest`).
