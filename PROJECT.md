# EIXOOT — Atendimento e CRM omnichannel

> **Todas as conexões passam por aqui.**

O EIXOOT é uma plataforma de **atendimento ao cliente e CRM** que reúne, em um só lugar, todas as conversas dos seus clientes e todo o funil comercial da empresa. Ele é um software **open source**, **auto-hospedado** (você controla seus dados) e construído sobre o [Chatwoot](https://github.com/chatwoot/chatwoot), com um conjunto de recursos próprios de CRM e integrações adicionado pela equipe EIXOOT.

---

## 1. Que problema o EIXOOT resolve

Empresas costumam falar com o cliente por vários canais ao mesmo tempo — site, WhatsApp, Instagram, Facebook, Telegram, e-mail, SMS — e perdem histórico, contexto e tempo alternando entre ferramentas. Além disso, atendimento e vendas vivem em sistemas separados, então o time comercial não enxerga o que o time de suporte já conversou com aquele contato.

O EIXOOT resolve isso colocando **todos os canais em uma única caixa de entrada compartilhada** e ligando essa conversa ao **CRM**: o mesmo contato que abre um chamado no suporte tem sua empresa, histórico e negociação visíveis no pipeline de vendas.

---

## 2. Principais recursos

### Atendimento omnichannel
- **Uma caixa de entrada para todos os canais**: live chat no site (widget), WhatsApp, e-mail, Instagram, Facebook, Telegram, SMS, Line e outros.
- **Notas privadas** e **@menções** para conversas internas da equipe.
- **Respostas prontas** (canned responses) e **macros** para padronizar e acelerar respostas.
- **Distribuição automática** de conversas conforme a disponibilidade e a capacidade dos agentes.
- **Horário de atendimento**, respostas automáticas e mensagens fora do expediente.
- **Satisfação do cliente (CSAT)** e pesquisas de atendimento.
- **Suporte multilíngue** (interface traduzível).

### CRM e vendas
- **Pipeline comercial (kanban)** com etapas de negociação e regras de transição.
- **Cadastro de contatos e empresas**, com histórico completo de interação.
- **Segmentos, etiquetas e atributos personalizados** para organizar a base.
- **Campanhas** para se antecipar ao contato do cliente.
- **Métricas e relatórios de CRM** (enterprise) sobre o funil e o desempenho.

### Produtividade e relatórios
- **Painel em tempo real** das conversas em andamento.
- **Relatórios** de conversas, agentes, caixas de entrada, etiquetas, equipes, SLA e CSAT.
- **Relatórios exportáveis** para análise externa.

### Automação, IA e integrações
- **Agente de IA** para automatizar respostas e reduzir trabalho repetitivo.
- **Automações e fluxos** para padronizar o atendimento.
- **Central de ajuda (Help Center)** integrada para artigos e perguntas frequentes.
- **Integrações** com Slack, Shopify, Linear e aplicações internas via webhooks/API.

---

## 3. Recursos próprios do EIXOOT (além do Chatwoot)

- **CRM com pipeline de vendas (Enterprise)**: pipelines e etapas por conta, oportunidades (*deals*) ligadas a contato, empresa e conversas, kanban com arrastar-e-soltar, tabela, página de detalhe, histórico append-only, motivos de perda e **métricas** (conversão, oportunidade média, valores por etapa/responsável). Ativado pela feature flag `crm_pipeline` e isolado em `enterprise/` via extension points.
- **Catálogo de nichos** (`config/niches.yml`): 12 segmentos que aplicam automaticamente funil, etapas, campos, etiquetas e features recomendadas (`Crm::NicheSetupService`).
- **Integração com a Evolution API** para WhatsApp (além da API oficial da Meta): provider que reusa o pipeline de WhatsApp existente, com caixa de entrada e controller de instâncias próprios.
- **Canais Meta** (WhatsApp/Instagram/Facebook) com guias de configuração próprios.
- **Localização**: datas e calendários em pt-BR e teste de paridade de i18n (`spec/config/locale_parity_spec.rb`).
- **Identidade visual e de produto EIXOOT** (ícones, logotipo e tema com cor de marca dirigida por variável) e atribuição "Baseado no Chatwoot" na barra lateral.

---

## 4. Arquitetura e tecnologia

| Camada | Tecnologia |
| --- | --- |
| Backend | Ruby on Rails 8, Sidekiq (jobs em segundo plano) |
| Banco de dados | PostgreSQL (com extensão **pgvector** para IA/busca vetorial) |
| Cache / filas | Redis |
| Frontend | Vue 3 + Vite, Tailwind CSS |
| Tempo real | ActionCable (WebSockets) |
| Canais | WhatsApp (Cloud API e Evolution API), Instagram, Facebook, Telegram, SMS, e-mail, widget de chat |
| IA | Agente Captain (RAG sobre a base de conhecimento) |
| Empacotamento | Docker / Docker Compose e Helm |

É um sistema **multi-tenant**: uma instalação atende várias contas/empresas, cada uma com seus agentes, caixas de entrada, contatos e times.

---

## 5. Como rodar (desenvolvimento)

**Pré-requisitos:** Ruby (veja `.ruby-version`), PostgreSQL, Redis, Node.js 24.x e pnpm 10.x.

```bash
bundle install
pnpm install

bundle exec rails db:create db:migrate
bundle exec rails db:seed

pnpm dev            # sobe backend (Rails), worker (Sidekiq) e Vite
```

Acesse `http://localhost:3000`. Alternativamente, use `docker compose up` (arquivos `docker-compose.yaml` e `docker-compose.production.yaml`).

A configuração fica em `.env` (veja `.env.example`) e nas **configurações de instalação** em `config/installation_config.yml` (nome da instalação, logotipo, marca etc.), ajustáveis no painel de **Super Admin**.

---

## 6. Status e versão

- Versão atual: **0.1.0** (`config/app.yml` / `package.json`).
- Base: Chatwoot 4.20.2, com trabalho próprio de CRM, integração Evolution e marca EIXOOT.

---

## 7. Licença e atribuição

Distribuído sob a licença **MIT**. O EIXOOT é construído sobre o **Chatwoot** e mantém o trabalho original sob a mesma licença; todo o crédito à equipe e à comunidade do Chatwoot.

- *Chatwoot* © 2017–2026, Chatwoot Inc.
- *EIXOOT* © 2026.
