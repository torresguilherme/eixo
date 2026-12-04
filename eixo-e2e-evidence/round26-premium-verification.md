# Rodada 26 — Verificação automática dos recursos Premium

**Ambiente:** `eixoot_modtest-rails-1` (`RAILS_ENV=development`, `DEFAULT_LOCALE=pt_BR`) ·
instalação **Enterprise**.

Fecha a pendência da fase "Próximo" do roadmap: a página de **Primeiros passos**
(`/super_admin/getting_started`) passa a conferir, sozinha, quais recursos
Enterprise estão ativos — sem o operador abrir cada tela.

## O que a página mostra

O card **Recursos premium** renderiza:

- a **edição** detectada pela instalação (`ChatwootApp.enterprise?`), como
  `Edição Enterprise` ou `Edição Community`;
- um **resumo** `X de N disponíveis`;
- a lista dos recursos marcados com `enterprise: true` em
  `app/helpers/super_admin/features.yml`, cada um com nome/descrição
  localizados e um selo **Disponível**/**Indisponível**;
- um atalho **Configurar** para a tela de configuração quando o recurso está
  habilitado (cai em **Configurações** quando não há tela própria).

A disponibilidade por recurso vem do próprio `enabled` do `features.yml`
(avaliado a partir de `ChatwootApp.enterprise?` / `ChatwootHub.pricing_plan`),
então o indicador reflete a edição real, não uma lista estática.

## Evidência

- Instalação Enterprise em execução: **Edição Enterprise · 6 de 6 disponíveis**,
  todos os seis recursos (SAML, marca personalizada, capacidade do agente,
  registros de auditoria, remover marca, chamadas de voz) com selo **Disponível**.
- `round26-premium-verification.png` — card renderizado na página.

## Validação automatizada

- **RuboCop**: 2 arquivos inspecionados, **0 ofensas**.
- **RSpec** (`DEFAULT_LOCALE=en`): `getting_started_controller_spec` +
  `settings_controller_spec` — **7 exemplos, 0 falhas**. O exemplo novo confere o
  título, um nome de recurso (`SAML SSO`) e o resumo calculado a partir da
  própria lista de recursos, então não fixa uma edição específica.
- YAMLs de `en`/`pt_BR` carregam e todas as chaves novas resolvem.
