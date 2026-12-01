<img src="./.github/screenshots/header.png#gh-light-mode-only" width="100%" alt="EIXOOT"/>
<img src="./.github/screenshots/header-dark.png#gh-dark-mode-only" width="100%" alt="EIXOOT"/>

___

# EIXOOT

**Todas as conexões passam por aqui.**

O EIXOOT reúne **CRM, atendimento, automação e inteligência artificial** em um só lugar. Centralize as conversas dos seus clientes em uma única caixa de entrada — site, WhatsApp, e-mail, Instagram, Facebook, Telegram, SMS e outros canais —, organize o funil comercial e automatize o atendimento com IA.

O EIXOOT é um fork do [Chatwoot](https://github.com/chatwoot/chatwoot) com **recursos próprios de CRM, integrações de WhatsApp e localização** adicionados pela equipe EIXOOT. Open source e auto-hospedado: **você controla seus dados**.

---

## 📸 Por dentro do EIXOOT

> Todas as imagens abaixo são capturas reais do sistema em uso.

### Painel de conversas em tempo real

<img src="./.github/screenshots/dashboard.png" width="100%" alt="Painel do EIXOOT"/>

### Caixa de entrada omnichannel

<table>
  <tr>
    <td width="50%"><img src="./.github/screenshots/conversation.png" alt="Conversa no WhatsApp"/></td>
    <td width="50%"><img src="./.github/screenshots/contacts.png" alt="Contatos"/></td>
  </tr>
  <tr>
    <td align="center"><sub>Conversa de WhatsApp, com histórico completo</sub></td>
    <td align="center"><sub>Base de contatos com atributos e etiquetas</sub></td>
  </tr>
</table>

### CRM: pipeline de vendas (kanban)

<img src="./.github/screenshots/crm-pipeline.png" width="100%" alt="Pipeline de vendas"/>

<table>
  <tr>
    <td width="50%"><img src="./.github/screenshots/crm-overview.png" alt="Visão geral do CRM"/></td>
    <td width="50%"><img src="./.github/screenshots/crm-settings.png" alt="Configurações do CRM e nichos"/></td>
  </tr>
  <tr>
    <td align="center"><sub>Métricas: conversão, valores e oportunidades por etapa</sub></td>
    <td align="center"><sub>Funil, etapas e o catálogo de nichos</sub></td>
  </tr>
</table>

### Tabela de oportunidades

<img src="./.github/screenshots/crm-deals.png" width="100%" alt="Lista de oportunidades"/>

---

## 🚀 O que o EIXOOT adiciona ao Chatwoot

O EIXOOT parte do Chatwoot 4.20.2 e acrescenta as funcionalidades abaixo. Tudo é feito por **extension points oficiais** (módulos Enterprise, feature flags e i18n), sem quebrar o núcleo nem duplicar contatos, empresas ou conversas.

| Área | O que o EIXOOT adiciona |
| --- | --- |
| 🧭 **CRM** | Pipeline de vendas, oportunidades, etapas, histórico, motivos de perda e métricas |
| 🏷️ **Nichos** | Catálogo de 12 nichos que configura o CRM automaticamente |
| 💬 **WhatsApp** | Novo provider **Evolution API**, além do WhatsApp Cloud API oficial |
| 📱 **Canais Meta** | Configuração assistida de Facebook Messenger e Instagram |
| 🌎 **Localização** | Datas e calendários em **pt-BR** e paridade de traduções |
| 🎨 **Marca** | Identidade visual EIXOOT (ícones, logotipo, tema) |

### 🧭 CRM com pipeline de vendas (Enterprise)

Gestão comercial completa, reaproveitando os modelos nativos de contato, empresa, conversa e usuário:

- **Pipelines e etapas** por conta, com tipo (`aberta`/`ganha`/`perdida`), probabilidade e cor.
- **Oportunidades (deals)** ligadas a contato, empresa, responsável e a **conversas** (relação N:N) — o mesmo negócio aparece no funil e no atendimento.
- **Kanban** com arrastar-e-soltar, **tabela** de oportunidades e **página de detalhe** (detalhes, ações, conversas vinculadas e histórico).
- **Histórico append-only** de cada mudança de etapa e **motivos de perda** reutilizáveis (obrigatórios ao marcar como perdido).
- **Métricas**: taxa de conversão, oportunidade média, valor em aberto/ganho/perdido, pipeline ponderado e quebras por etapa e por responsável.
- **API REST + políticas de acesso (Pundit)** e cobertura ampla de testes (RSpec/Vitest).

> Ativado pela feature flag `crm_pipeline` e implementado em `enterprise/`, sem tocar no comportamento do núcleo Community.

### 🏷️ Catálogo de nichos

Um preset de CRM por segmento, aplicado com um clique no onboarding ou nas configurações do CRM (`Crm::NicheSetupService`):

- **12 nichos**: imobiliária, saúde, educação, agências, e-commerce, automotivo, fitness, tecnologia, viagens, jurídico, seguros e outros.
- Cada nicho cria o **funil, as etapas** (com probabilidade e cor), **campos personalizados, etiquetas** e sugere as **features** mais usadas pelo segmento.
- Textos localizados em **en** e **pt-BR**.

### 💬 WhatsApp via Evolution API

Um provider alternativo ao WhatsApp oficial da Meta, para conectar números por QR code:

- A **Evolution API** cuida da sessão (instância, pareamento, estado); o EIXOOT continua dono de contas, contatos, conversas, mensagens e permissões.
- Adapter fino que **reusa o pipeline de WhatsApp existente**: envio, recebimento, mídia (base64) e webhooks.
- **Caixa de entrada** e **controller de instâncias** dedicados na interface, com a Evolution já incluída no `docker-compose`.
- Documentação em [`docs/WHATSAPP_EVOLUTION_INTEGRATION.md`](./docs/WHATSAPP_EVOLUTION_INTEGRATION.md).

### 📱 Canais Meta (Facebook e Instagram)

Guia e apoio de configuração para habilitar Facebook Messenger e Instagram a partir de um app Meta, com as credenciais pelo Super Admin — sem alterar código. Veja [`docs/meta_channels_setup.md`](./docs/meta_channels_setup.md).

### 🌎 Localização (pt-BR)

- **Datas e meses** formatados pela locale da aplicação (`date-fns`) e **calendário do snooze** localizado, em vez do padrão do navegador.
- **Paridade de i18n** verificada por teste (`spec/config/locale_parity_spec.rb`), garantindo que as chaves `en` e `pt-BR` andem juntas.

### 🎨 Marca e experiência

- **Identidade EIXOOT**: conjunto completo de ícones, logotipo/wordmark e tema — inclusive o azul da marca agora é **dirigido por variável de tema** (widget, portal e survey preservam o fallback).
- Atribuição **“Baseado no Chatwoot”** na barra lateral, mantendo o crédito ao projeto original.

---

## Início rápido (desenvolvimento)

**Pré-requisitos:** Ruby (veja `.ruby-version`), PostgreSQL, Redis, Node.js 24.x e pnpm 10.x.

```bash
# 1. Dependências
bundle install
pnpm install

# 2. Banco de dados
bundle exec rails db:create db:migrate
bundle exec rails db:seed

# 3. Servidor de desenvolvimento
pnpm dev
```

Acesse `http://localhost:3000` e faça login com o usuário administrador criado pelo seed.

### Docker

Para desenvolvimento local com Docker, `docker compose up` sobe a aplicação **e a Evolution API**.

Fora do Docker, o `docker-compose.production.yaml`. Para publicar o EIXOOT em uma VPS (imagem própria + HTTPS), use o **[`docker-compose.eixoot.yaml`](./docker-compose.eixoot.yaml)** e siga o **[`DEPLOY.md`](./DEPLOY.md)**.

---

## Documentação

- [`PROJECT.md`](./PROJECT.md) — visão geral, recursos e arquitetura.
- [`DEPLOY.md`](./DEPLOY.md) — deploy em VPS com Docker + HTTPS.
- [`docs/CRM_PIPELINE_ARCHITECTURE.md`](./docs/CRM_PIPELINE_ARCHITECTURE.md) — arquitetura do CRM.
- [`docs/WHATSAPP_EVOLUTION_INTEGRATION.md`](./docs/WHATSAPP_EVOLUTION_INTEGRATION.md) — integração Evolution API.

## Segurança

Encontrou uma vulnerabilidade? Consulte o arquivo [SECURITY.md](./SECURITY.md).

## Baseado no Chatwoot

O EIXOOT é construído sobre o [Chatwoot](https://github.com/chatwoot/chatwoot), uma plataforma de atendimento ao cliente de código aberto, e distribui o trabalho original sob a licença MIT. Obrigado à equipe e à comunidade do Chatwoot.

## Licença

Este projeto é distribuído sob a licença **MIT**. Consulte o arquivo [LICENSE](./LICENSE) para os termos completos.

*Chatwoot* &copy; 2017-2026, Chatwoot Inc. *EIXOOT* &copy; 2026.
