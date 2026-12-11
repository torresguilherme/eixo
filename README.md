<img src="./.github/screenshots/header.png?v=0.3.0b#gh-light-mode-only" width="100%" alt="EIXO"/>
<img src="./.github/screenshots/header-dark.png?v=0.3.0b#gh-dark-mode-only" width="100%" alt="EIXO"/>

___

# EIXO

**Todas as conexões passam por aqui.**

O EIXO reúne **CRM, atendimento, automação e inteligência artificial** em um só lugar. Centralize as conversas dos seus clientes em uma única caixa de entrada — site, WhatsApp, e-mail, Instagram, Facebook, Telegram, SMS e outros canais —, organize o funil comercial e automatize o atendimento com IA.

<img src="./.github/screenshots/dashboard.png?v=0.3.0c#gh-light-mode-only" width="100%" alt="Painel do EIXO"/>
<img src="./.github/screenshots/dashboard-dark.png?v=0.3.0c#gh-dark-mode-only" width="100%" alt="Painel do EIXO"/>

---

### ✨ Principais recursos

#### Atendimento omnichannel
- Uma única caixa de entrada para todos os canais: live chat no site, e-mail, WhatsApp, Instagram, Facebook, Telegram, SMS, Line e mais.
- Notas privadas e @menções para conversas internas da equipe.
- Respostas prontas (canned responses) para responder mais rápido.
- Distribuição automática de conversas conforme a disponibilidade dos agentes.
- Horário de atendimento e respostas automáticas.
- Suporte multilíngue.

#### CRM e vendas
- Pipeline comercial (kanban) com etapas de negociação.
- Cadastro de contatos e empresas com histórico de interação.
- Segmentos, etiquetas e atributos personalizados.
- Campanhas para se antecipar ao contato do cliente.

#### Produtividade e relatórios
- Painel em tempo real das conversas em andamento.
- Relatórios de conversas, agentes, caixas de entrada, etiquetas e equipes.
- Relatórios de CSAT para medir a satisfação do cliente.
- Relatórios exportáveis para análise externa.

#### Automação, IA e integrações
- Agente de IA para automatizar respostas e reduzir o trabalho repetitivo.
- Automações e fluxos para padronizar o atendimento.
- Central de ajuda (Help Center) integrada para artigos e perguntas frequentes.
- Integrações com Slack, Shopify, Linear e aplicativos internos.

## Sobre o projeto

O EIXO é um projeto em desenvolvimento ativo, criado e mantido por **Guilherme Torres**. Ele nasceu da vontade de reunir, em um só lugar, tudo o que uma equipe comercial e de atendimento precisa no dia a dia — sem depender de ferramentas desconectadas.

O projeto está em **melhoria contínua**: cada versão corrige problemas reais encontrados em uso e acrescenta melhorias pensadas para o dia a dia. As prioridades e o andamento ficam públicos no [roadmap do console de Super Administrador](./docs/super-admin-roadmap.md).

- **Autor:** Guilherme Torres
- **GitHub:** [@torresguilherme](https://github.com/torresguilherme)
- **Repositório:** [torresguilherme/eixo](https://github.com/torresguilherme/eixo)

## Versões

A versão atual é a **0.3.0**. O histórico completo de melhorias está no
[CHANGELOG](./CHANGELOG.md) e nas
[Releases](https://github.com/torresguilherme/eixo/releases).

- **0.1.0** — versão inicial do fork sobre o Chatwoot: atendimento omnichannel com
  caixa de entrada unificada, relatórios e Help Center, além da primeira
  configuração de marca e idioma.
- **0.2.0** — primeiro grande salto de produto: o EIXO deixa de ser só uma
  plataforma de atendimento e passa a reunir **CRM, atendimento, automação e IA**.
  Acrescenta os módulos de negócio próprios (Catálogo e estoque, Rastreamento,
  Propostas com aprovação pública e PDF, Pix com QR Code, webhook e expiração,
  Financeiro, Agenda com Google Calendar e Consultas), a integração com a
  **Evolution API** para WhatsApp (QR Code, mídia, status e exclusão de mensagem),
  o produto **100% em português (pt-BR)** e a **nova identidade EIXO** (logotipo,
  landing e tela de login).
- **0.2.1** — rodada de acabamento: console de Super Administrador 100% em
  português, com página "Sobre", guia de **Primeiros passos** e verificação dos
  recursos Premium; configuração de remetente por conta e SMTP global; agenda e
  propostas por e-mail; e o WhatsApp (Evolution) passando a preencher o **nome
  salvo e a foto** do contato.
- **0.2.2** — fechamento das pendências do 0.2.1: telemetria e consulta de versão
  ao hub do Chatwoot passam a ser **opt-in** (`ENABLE_CHATWOOT_TELEMETRY`), e o SDK
  do widget é reconstruído no ambiente de desenvolvimento.
- **0.3.0** — o runtime passa do Rails 8.0.5.2 para o **Rails 8.1.4.1** (série com
  suporte de segurança até outubro de 2027), com as dependências acompanhando o
  framework e a reconfirmação de e-mail corrigida. Os formatos persistidos, as
  integrações e os defaults de framework (seguem em 7.0) não mudam.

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

## Configuração

As variáveis de ambiente e as configurações de instalação estão documentadas em [`.env.example`](./.env.example). As configurações de marca (`INSTALLATION_NAME`, `LOGO`, `BRAND_NAME` etc.) ficam em [`config/installation_config.yml`](./config/installation_config.yml) e podem ser ajustadas no painel de Super Admin.

### Docker

Para desenvolvimento e produção com Docker, utilize os arquivos `docker-compose.yaml`, `docker-compose.production.yaml` e os manifestos em [`docker/`](./docker).

Para colocar no ar em uma VPS (a partir de 2 GB de RAM, x86 ou ARM), siga o guia [Deploy do EIXO em uma VPS](./docs/DEPLOY_VPS.md).

## Segurança

Encontrou uma vulnerabilidade? Consulte o arquivo [SECURITY.md](./SECURITY.md).

## Baseado no Chatwoot

O EIXO é construído sobre o [Chatwoot](https://github.com/chatwoot/chatwoot), uma plataforma de atendimento ao cliente de código aberto, e distribui o trabalho original sob a licença MIT. Obrigado à equipe e à comunidade do Chatwoot.

## Licença

Este projeto é distribuído sob a licença **MIT (Expat)**, com uma exceção herdada do Chatwoot: todo o conteúdo do diretório [`enterprise/`](./enterprise) é regido pela **Chatwoot Enterprise License**, descrita em [`enterprise/LICENSE`](./enterprise/LICENSE), e não pela MIT. Componentes de terceiros mantêm suas licenças originais. Consulte o arquivo [LICENSE](./LICENSE) para os termos completos.

*Chatwoot* &copy; 2017-2026, Chatwoot Inc. *EIXO* &copy; 2026.
