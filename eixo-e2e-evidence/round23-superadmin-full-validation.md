# EIXO — rodada 23: validação completa do console de Super Administrador

Data: 2026-12-04 · Branch: `main`
Stack de teste: `eixoot_modtest` em `http://localhost:3100`
Conta 1 "Aurora Ambientes" (`pt_BR`) · Instalação **Enterprise** (`enterprise?=true`)

Objetivo desta rodada: (1) corrigir o rótulo **"Console do Super Administrador"** que
ultrapassava a largura da barra lateral, (2) exercitar **todas as telas do console** de
Super Administrador e (3) conferir **cada link da página `Sobre`**
(`/super_admin/about`) quanto a funcionamento e destino.

---

## 1. Correção visual — rótulo do console

O texto vinha de `super_admin.navigation.suffix` em `pt_BR.yml` e era renderizado em
`app/views/super_admin/application/_brand.html.erb`, dentro da barra lateral de
`208px` (`lg:w-52`). O conteúdo media **165px em um espaço de 131px**
(transbordo de **34px**), estourando a coluna da marca.

- Antes: `Console do Super Administrador` → `scrollWidth 165` / `clientWidth 131`.
- Depois: `Console do Super Admin` → `scrollWidth 127` / `clientWidth 127`,
  **transbordo 0**.

Além de encurtar o rótulo, o contêiner ganhou `truncate`, de modo que qualquer idioma
futuro com rótulo longo degrade com reticências em vez de vazar.

Evidências: `round23-brand-overflow-before.png`, `round23-brand-overflow-after.png`.

## 2. Cobertura de todas as telas

Varredura autenticada (mesma sessão do navegador) das **38 rotas** do console,
medindo status HTTP e presença de `translation missing`:

- **38/38 com HTTP 200** e **nenhum `translation missing`**.

Rotas cobertas: Painel, Sobre, Contas (lista/nova/detalhe/edição), Usuários
(lista/novo/detalhe/edição), Agentes de bot (lista/novo), Aplicativos de plataforma
(lista/novo), Tokens de acesso, Configurações da instalação (lista/nova), Ajustes,
Integridade da Instância, Diagnóstico do Usuário, Membro da conta (novo), Sidekiq e
**todas as 17 páginas de `app_config`** (Geral, SAML, Marca personalizada, Captain,
E-mail, SMTP, Messenger, Instagram, TikTok, Google, Microsoft, Stripe, Linear,
Notion, Slack, WhatsApp incorporado, Shopify).

## 3. Correções de tradução encontradas durante o teste

O teste expôs quatro vãos de i18n, todos corrigidos:

| # | Onde | Antes | Depois |
| --- | --- | --- | --- |
| 1 | Paginação (Kaminari) | `translation missing: pt_BR.views.pagination.next/last` | `Próxima ›` / `Última »` |
| 2 | Barra de comandos → Criar | `Criar account / user / agent bot / platform app` | `Criar conta / usuário / agente de bot / aplicativo de plataforma` |
| 3 | Erros de validação | `Name não pode ficar em branco`, `Email ...` | `Nome não pode ficar em branco`, `E-mail ...` |
| 4 | Títulos de detalhe | `InstallationConfig #257`, `AccessToken #948` | `Configuração #257`, `Token de acesso #948` |

Como:

- `views.pagination.*` adicionado a `pt_BR.yml` (o Kaminari só distribui `en`).
- `SuperAdmin::CommandBarHelper#create_commands` passou a usar
  `display_resource_name(resource, singular: true)` (nome do modelo localizado) em vez
  do recurso em inglês.
- `activerecord.attributes` dos modelos do console espelhado em
  `config/locales/administrate.pt_BR.yml`, que é a fonte de `errors.full_messages`.
- `display_resource` implementado nos dashboards que ainda usavam o padrão
  `ClassName #id` (`agent_bot`, `platform_app`, `access_token`, `installation_config`).

## 4. Links da página Sobre

Todos os links de conteúdo de `/super_admin/about` foram conferidos:

| Link | Destino | Situação |
| --- | --- | --- |
| Perfil no GitHub | `https://github.com/torresguilherme` | **200** (abre em nova aba) |
| Ver o roadmap no GitHub | `…/eixo/blob/main/docs/super-admin-roadmap.md` | **200** (roadmap publicado) |
| Revisar configurações | `/super_admin/settings` | **200** (Configurações) |
| Abrir o painel | `/` → `/app/accounts/1/dashboard` | **200** (Painel do Agente) |
| Desenvolvido por Guilherme Torres | `/super_admin/about` | **200** |

Também verificados: o logotipo/marca → `/super_admin`, a versão `v0.2.0` →
`…/eixo/releases/tag/v0.2.0` (**200**) e os links de navegação/rodapé.

> **Observação sobre o roadmap:** o destino do link é o arquivo
> `docs/super-admin-roadmap.md` deste repositório. Na primeira verificação ele
> respondia 404 por ainda não estar publicado; após o `push` para o `main`, o link
> responde **200** e está ativo na página **Sobre**.

## 5. Interações exercitadas

- **Barra de comandos**: abre, pesquisa (`Aurora` → conta #1 Aurora Ambientes) e
  mostra os atalhos de criação já em português.
- **Painel** (`/super_admin`): métricas e gráfico em pt-BR.
- **Conta — abas**: Visão geral, Usuários, Funcionalidades, Modelos do Captain e
  Manutenção, todas renderizando em português (Status = **Ativa**).
- **Usuário — "Acessar como"**: diálogo traduzido.
- **Validação de formulário**: criar conta/usuário sem preencher retorna
  `Nome não pode ficar em branco` / `E-mail não pode ficar em branco` (nenhum registro
  foi criado).
- **Diagnóstico do Usuário**: busca por `john@acme.inc` retorna o usuário e suas contas.
- **Integridade da Instância**: versões, Postgres/Redis e migrações em pt-BR.
- **Configurações da instalação**: lista paginada e páginas de detalhe/edição em pt-BR.

## 6. Validação automatizada (container `eixoot_modtest-rails-1`)

- **RuboCop** nos 5 arquivos Ruby alterados desta rodada: **0 ofensas**.
- **RSpec — suíte de Super Admin** (OSS + Enterprise + Super Admin Enterprise) com
  `DEFAULT_LOCALE=en`: **186 exemplos, 0 falhas, 10 pendentes**.

## 7. Pendências / lacunas de validação

- O link do roadmap foi publicado e responde **200**; a página **Sobre** aponta para
  ele corretamente.
- ~~O banco de teste não tem registros de **Agentes de bot** nem de **Aplicativos de
  plataforma**, então as telas de detalhe desses recursos não foram abertas com dados
  reais (a correção de título foi verificada por código e em configuração/token de
  acesso, que têm registro).~~ **Fechado na [rodada 25](round25-bot-app-detail.md)**:
  registros criados e telas de detalhe abertas com dados reais, em pt-BR, sem chaves
  de tradução ausentes.
