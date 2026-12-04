# EIXO — rodada 22: console de Super Administrador em pt-BR + verificação dos recursos Premium

Data: 2026-12-04 · Branch: `main` · Base: `2c5ab0d113`
Stack de teste: `eixoot_modtest` em `http://localhost:3100`
Conta 1 "Aurora Ambientes" (`pt_BR`) · Instalação **Enterprise** (`enterprise?=true`,
`INSTALLATION_PRICING_PLAN=enterprise`, `DEPLOYMENT_ENV=self-hosted`)

Objetivo desta rodada: confirmar que (1) o console de Super Administrador abre e
opera **em português**, e (2) os **seis recursos Premium** anunciados em
**Configurações → Produto** funcionam de ponta a ponta numa instalação Enterprise.

---

## 1. Edição e liberação dos recursos

Ground truth coletado com `rails runner` no container:

| Item | Valor |
| --- | --- |
| `ChatwootApp.enterprise?` | `true` |
| `ChatwootHub.pricing_plan` | `enterprise` |
| `ChatwootHub.pricing_plan_quantity` | `100` |
| Recursos de conta habilitados (conta 1) | `saml`, `audit_logs`, `disable_branding`, `channel_voice` |
| `BRAND_NAME` / `LOGO` | `EIXO` / `/brand-assets/logo.svg` |

Os seis cartões do console (`app/helpers/super_admin/features.yml`) resolvem
`enabled = true` nesta instalação:

```
saml            enabled=true
custom_branding enabled=true
agent_capacity  enabled=true
audit_logs      enabled=true
disable_branding enabled=true
voice_calls     enabled=true
```

## 2. Verificação funcional dos recursos Premium

Os recursos foram exercitados pelos endpoints reais da conta 1, com o token de API
de `john@acme.inc` (conta 1) e o website token do inbox WebWidget Acme Support.

| # | Recurso | Prova | Resultado |
| --- | --- | --- | --- |
| 1 | **Registros de auditoria** (`audit_logs`) | `GET /api/v1/accounts/1/audit_logs` | **HTTP 200**, `total_entries=76`, entradas com `auditable_type`, `action`, `audited_changes` |
| 2 | **Capacidade do agente** (`agent_capacity`) | `POST` + `GET /api/v1/accounts/1/agent_capacity_policies` | **HTTP 200**; política `id=1 "Politica E2E"` criada e relida pelo `show` |
| 3 | **Remover marca** (`disable_branding`) | `POST /api/v1/widget/config` (website token) | **HTTP 200**, `"disable_branding": true` |
| 4 | **Marca personalizada** (`custom_branding`) | `global_config` em `POST /api/v1/widget/config` | `LOGO_THUMBNAIL=/brand-assets/logo_thumbnail.svg`, `BRAND_NAME=EIXO`, `WIDGET_BRAND_URL=https://github.com/torresguilherme/eixo`, `INSTALLATION_NAME=EIXO` |
| 5 | **Chamadas de voz** (`voice_calls`) | `GET /api/v1/accounts/1/calls` (rota Enterprise) | **HTTP 200**, `payload: []` (rota liberada por `channel_voice`) |
| 6 | **SAML SSO** (`saml`) | Formulário de configuração em **Configurações → Produto → SAML SSO** | Salvamento **HTTP 200** e aviso pós-redirect: *"Configurações de Login único (SAML SSO) atualizadas com sucesso."* |

Todas as seis telas/rotas responderam com sucesso; nenhuma dependeu de dado
externo indisponível. A criação de política de capacidade (item 2) gravou no banco
e a leitura posterior confirmou persistência.

### Evidências em imagem

- `round22-superadmin-settings.png` — **Configurações** em pt-BR com os seis cartões Premium (selo **EE**).
- `round22-superadmin-saml-config.png` — formulário de SAML SSO traduzido.
- `round22-superadmin-branding-config.png` — formulário de Marca personalizada traduzido.
- `round22-superadmin-account-premium.png` — conta Aurora Ambientes com Limites e recursos.
- `round22-superadmin-account-features.png` — aba **Funcionalidades** (Regular + Premium) em pt-BR.
- `round22-superadmin-account-edit.png` — edição de conta (Status/Idioma/Limites) em pt-BR.
- `round22-superadmin-accounts-ptbr.png` — lista de contas em pt-BR.
- `round22-superadmin-about.png` — página **Sobre** com o destaque a Guilherme Torres.
- `round21-superadmin-login.png` — tela de login do console.

## 3. Cobertura de tradução conferida na GUI

Navegação completa com `DEFAULT_LOCALE=pt_BR`, sem `translation missing` visível:

- **Login** do console e menu lateral (Painel/Gerenciar/Instância).
- **Painel** (estatísticas e gráfico de conversas).
- **Listas**: Contas, Usuários, Agentes de bot, Aplicativos de plataforma (cabeçalhos,
  filtros, estado vazio com concordância, paginação).
- **Conta**: hero, Visão geral, Usuários, **Funcionalidades** (51 regulares + 20 Premium,
  rótulos via `super_admin.features.items.*`), Modelos do Captain, Manutenção,
  Status/Idioma/Limites no formulário, tempo relativo ("Há X minutos").
- **Configurações**: Visão geral e todas as páginas de `app_config` (Geral, E-mail,
  SMTP, Messenger, Instagram, TikTok, Google, Microsoft, Stripe, Linear, Notion,
  Slack, WhatsApp incorporado, Shopify, SAML SSO, Marca personalizada, Captain),
  com opções **Sim/Não** e aviso de sucesso traduzidos.
- **Monitor**: Integridade da Instância (métricas e valores) e Diagnóstico do Usuário.
- **Sobre**: conteúdo próprio do EIXO, créditos e roadmap.

Além da interface, foi corrigido um vão de i18n descoberto nos testes:
`errors.installation_config.invalid_dpa_signing_url` (e `errors.account.support_email.invalid`)
não existiam em pt_BR e apareciam como *"Translation missing"*.

## 4. Diferenças/observações

- **Acentos/status**: as opções do campo **Status** da conta passaram a exibir
  **Ativa/Suspensa** (antes `Active/Suspended`); o token gravado continua `active`/`suspended`.
- **Idioma**: o seletor de **Idioma** agora mostra os nomes nativos
  (ex.: `Português Brasileiro (pt-BR)`) em vez de apenas o código.
- **Interface V4**: o recurso de conta antes rotulado `Chatwoot V4` aparece como
  **Interface V4**, mantendo a marca do produto.
- **platform_banners** continua indisponível (requer Chatwoot Cloud) — comportamento
  esperado de autoatendimento, não é defeito.

## 5. Validação automatizada (executada no container)

- **RuboCop** (`bundle exec rubocop`) nos arquivos Ruby alterados:
  **8 arquivos, 0 ofensas**.
- **RSpec — suíte de Super Admin** (OSS + Enterprise + Super Admin Enterprise),
  executada com `DEFAULT_LOCALE=en`:
  **186 exemplos, 0 falhas, 10 pendentes**.
  - Inclui o spec novo `abouts_controller_spec.rb` e o ajuste do
    `users_controller_spec.rb`, que ainda esperava o nome de marca antigo
    (`Chatwoot`) no diálogo de desbloqueio de e-mail; agora a asserção usa
    `GlobalConfig.get_value('BRAND_NAME')` e acompanha a marca da instalação.
- **RSpec — recorte focado, comparando idiomas** (6 specs: abouts, accounts,
  app_config, instance_statuses, settings, enterprise app_configs):
  - `DEFAULT_LOCALE=en` → **42 exemplos, 0 falhas** (sem regressão no caminho padrão).
  - `DEFAULT_LOCALE=pt_BR` → **42 exemplos, 15 falhas**, todas por *asserções em
    inglês* nos próprios specs (`'New account'`, `'Captain models'`, `'EIXO version'`,
    mensagens de flash), não por quebra de comportamento. A suíte do CI roda em `en`
    (`config/environments/test.rb` não foi alterado), então segue verde.
  - Nenhuma ocorrência de `translation missing` restou após completar
    `errors.installation_config.invalid_dpa_signing_url`.

> Não foi possível rodar RSpec/RuboCop no Windows (sem `rbenv`/Ruby no PATH); ambos
> foram executados dentro do container `eixoot_modtest-rails-1`.

## 6. Pendências

- Tornar as asserções dos specs sensíveis ao idioma (hoje em inglês) é opcional e não
  bloqueia: o CI usa `en`.
- Confirmação visual do cartão Premium abrindo cada recurso pelo navegador já coberta
  por SAML e Marca personalizada; os demais foram validados por API real.
