# EIXO — rodada 24: primeiros passos (instalação assistida)

Data: 2026-12-04 · Stack `eixoot_modtest` em `http://localhost:3100`
Conta 1 "Aurora Ambientes" · Instalação **Enterprise** (`enterprise?=true`)

Objetivo: entregar a fase **"Próximo"** do roadmap — um fluxo de primeiros
passos que ajuda a deixar uma instalação nova pronta para uso, com atalhos
diretos para as telas de configuração.

## 1. Nova página `/super_admin/getting_started`

Página **Primeiros passos** no console de Super Administrador:

- **Checklist verificado contra o estado real da instalação** (não é uma lista
  estática): conta, marca/idioma, e-mail de saída (SMTP), canal conectado e
  equipe. Cada item mostra **Concluído / Pendente**.
- **Barra de progresso** no cabeçalho: `X de Y concluídos`.
- **Resumo** de contagem: contas, usuários, caixas de entrada e agentes.
- **Atalhos** por item: Gerenciar contas, Revisar marca, Configurar SMTP, Abrir
  painel do agente, Gerenciar usuários.
- **Recursos premium**: cartão que leva a Configurações, onde os recursos
  Enterprise aparecem quando a edição os habilita.
- Item de navegação **Primeiros passos** logo abaixo do Painel (também
  disponível na barra de comandos). O cartão *Instalação e primeiros passos* na
  página **Sobre** passou a apontar para esta página.

## 2. Como os estados são calculados

| Item | Concluído quando | Atalho |
| --- | --- | --- |
| Conta | `Account.exists?` | `/super_admin/accounts` |
| Marca e idioma | `BRAND_NAME` presente | `app_config?config=custom_branding`¹ |
| E-mail de saída | `SMTP_ADDRESS` presente | `app_config?config=smtp`¹ |
| Canal conectado | `Inbox.exists?` | `/` (painel do agente) |
| Equipe | existe `AccountUser` com papel `agent` | `/super_admin/users` |

¹ Quando a instalação não expõe a tela da configuração, o atalho cai na visão
geral de **Configurações**.

## 3. i18n

Chaves novas em `en` e `pt_BR` sob `super_admin.getting_started.*` e
`super_admin.navigation.getting_started`. A página abre sem
`translation missing` nos dois idiomas.

## 4. Validação

- **Render (pt-BR)**: `/super_admin/getting_started` → **200**, sem
  `translation missing`; progresso "5 de 5 concluídos"; navegação com o item
  ativo.
- **Render (en, `?locale=en`)**: `Getting started` / "5 of 5 done", sem
  `translation missing`.
- **Links**: todos apontam para as telas corretas; a página **Sobre** aponta
  para `/super_admin/getting_started`.
- **RuboCop** nos arquivos Ruby alterados: **0 ofensas**.
- **RSpec** (`DEFAULT_LOCALE=en`): `getting_started_controller_spec` +
  `abouts_controller_spec` → **4 exemplos, 0 falhas**.

Evidência visual: `round24-getting-started.png`.

## 5. Pendências seguintes

- Verificação automática dos recursos Premium (hoje o cartão apenas leva a
  Configurações).
- Cobrir o restante da fase **"Depois"** (alertas de status, multi-conta,
  auditoria).
