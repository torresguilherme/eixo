# Rodada 25 — Fechamento da lacuna de validação (Agentes de bot / Aplicativos de plataforma)

**Ambiente:** `eixoot_modtest-rails-1` (`RAILS_ENV=development`, `DEFAULT_LOCALE=pt_BR`) ·
conta 1 "Aurora Ambientes" · instalação **Enterprise**.

Além da lacuna das telas de detalhe, esta rodada fechou a pendência de
documentação de design (rodada 9): `PRODUCT.md` e `DESIGN.md` na raiz.

## 0. Documentação de produto e design

- **`PRODUCT.md`** — registro de produto (usuários, propósito, posicionamento,
  contexto, capacidades/limitações, compromissos de marca, evidências e
  princípios), com os fatos confirmados com o autor.
- **`DESIGN.md`** — sistema visual atual (`theme/colors.js` + `_next-colors.scss`)
  documentado: paleta, tipografia Inter, layout, elevação, formas e componentes.
- Ambos são reconhecidos pelo `impeccable context`. A skill
  (`.opencode/skills/impeccable/`) já é versionada no repositório.

O único item em aberto da [rodada 23](round23-superadmin-full-validation.md) §7 era o banco de
teste não ter registros de **Agentes de bot** nem de **Aplicativos de plataforma**, de modo que as
telas de detalhe nunca tinham sido abertas com dados reais. Esta rodada cria um registro de cada e
abre as telas pelo console.

## 1. Dados de apoio

Criados no banco de desenvolvimento:

| Recurso | Registro |
| --- | --- |
| `AgentBot` | `#1` "Bot de atendimento EIXO" (conta `#1`, `outgoing_url` de exemplo) |
| `PlatformApp` | `#1` "App de plataforma EIXO" |

## 2. Telas de detalhe

| Tela | URL | Título renderizado | Colunas (pt-BR) | Chaves faltando |
| --- | --- | --- | --- | --- |
| Agente de bot | `/super_admin/agent_bots/1` | `Visualizar Agente de bot #1 - EIXO` | ID, Avatar, Conta, Nome, Descrição, URL de saída, Token de acesso | **0** |
| Aplicativo de plataforma | `/super_admin/platform_apps/1` | `Visualizar Aplicativo de plataforma #1 - EIXO` | ID, Nome, Criado em, Atualizado em, Token de acesso | **0** |

Ambas as telas usam `activerecord.pt_BR.yml` (`agent_bot`/`platform_app`) e
`administrate.pt_BR.yml` (rótulos de atributos). O rótulo singular e o título da página
(`Editar`/`Visualizar` + nome do recurso) são gerados pelo Administrate a partir dessas
traduções.

## 3. Evidência

- `round25-botapp-agent-bot.png` — detalhe do Agente de bot `#1`.
- `round25-botapp-platform-app.png` — detalhe do Aplicativo de plataforma `#1`.

## Situação

Lacuna da rodada 23 §7 **fechada**: as telas de detalhe dos dois recursos foram abertas com
dados reais e renderizam integralmente em pt-BR, sem chaves de tradução ausentes.
