<img src="./.github/screenshots/header.png?v=0.7.3#gh-light-mode-only" width="100%" alt="EIXO"/>
<img src="./.github/screenshots/header-dark.png?v=0.7.3#gh-dark-mode-only" width="100%" alt="EIXO"/>

___

# EIXO

**Todas as conexões passam por aqui.**

O EIXO reúne **CRM, atendimento, automação e inteligência artificial** em um só lugar. Centralize as conversas dos seus clientes em uma única caixa de entrada — site, WhatsApp, e-mail, Instagram, Facebook, Telegram, SMS e outros canais —, organize o funil comercial e automatize o atendimento com IA.

<img src="./.github/screenshots/dashboard.png?v=0.7.3#gh-light-mode-only" width="100%" alt="Painel do EIXO"/>
<img src="./.github/screenshots/dashboard-dark.png?v=0.7.3#gh-dark-mode-only" width="100%" alt="Painel do EIXO"/>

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
- **Salesbot:** robô de vendas visual no CRM (no estilo do Kommo). Dispara quando
  chega uma conversa ou mensagem, ou quando a negociação é criada, muda de etapa,
  é ganha ou perdida; manda mensagens com botões, faz perguntas e guarda a
  resposta, decide o caminho (se/senão), espera, move a negociação e cria
  tarefas. Para sozinho quando um atendente assume a conversa.
- Central de ajuda (Help Center) integrada para artigos e perguntas frequentes.
- Integrações com Slack, Shopify, Linear e aplicativos internos.

### Limites conhecidos

Para não prometer o que o EIXO ainda não faz:

- **WhatsApp:** duas formas de conectar. A **Evolution API** (motor Baileys, não
  oficial) liga por QR Code. A **API oficial da Meta (Cloud API)**, com modelos de
  mensagem aprovados (HSM), vem do Chatwoot e está pronta para uso, mas **ainda
  não foi validada pelo EIXO com um número real** (passo a passo em
  [`docs/CONECTAR_WHATSAPP_OFICIAL.md`](./docs/CONECTAR_WHATSAPP_OFICIAL.md)).
  Chamadas de voz **não** são suportadas.
- **Pix:** a cobrança (copia-e-cola e QR Code) funciona sem banco integrado. A
  baixa automática recebe o webhook no **padrão da API Pix do Banco Central**
  (Efí, Inter, Sicoob e outros), casando pelo `txid`; ainda **não foi validada
  com um banco real** ([`docs/CONECTAR_PIX_BANCO.md`](./docs/CONECTAR_PIX_BANCO.md)).
  Sem banco, a confirmação pode ser marcada à mão.
- **Instagram e Facebook:** dependem de um app Meta aprovado e de uma URL HTTPS
  pública ([`docs/CONECTAR_META.md`](./docs/CONECTAR_META.md)).

## Sobre o projeto

O EIXO é um projeto em desenvolvimento ativo, criado e mantido por **Guilherme Torres**. Ele nasceu da vontade de reunir, em um só lugar, tudo o que uma equipe comercial e de atendimento precisa no dia a dia — sem depender de ferramentas desconectadas.

O projeto está em **melhoria contínua**: cada versão corrige problemas reais encontrados em uso e acrescenta melhorias pensadas para o dia a dia. As prioridades e o andamento ficam públicos no [roadmap do console de Super Administrador](./docs/super-admin-roadmap.md).

- **Autor:** Guilherme Torres
- **GitHub:** [@torresguilherme](https://github.com/torresguilherme)
- **Repositório:** [torresguilherme/eixo](https://github.com/torresguilherme/eixo)

## Versões

A versão estável publicada é a **0.7.3**. A **0.8.0-beta.21** é destinada a pilotos com dados de teste. O histórico completo de melhorias está no
[CHANGELOG](./CHANGELOG.md) e nas
[Releases](https://github.com/torresguilherme/eixo/releases).

- **0.8.0-beta.21** — segurança financeira: permissões e histórico no Financeiro, valores consistentes, Salesbot em página própria e avaliação do agente de IA com modelo real.
- **0.8.0-beta.20** — maturidade do produto: primeiro acesso guiado até o primeiro Pix, permissões revistas, acessibilidade e português do Brasil.
- **0.8.0-beta.19** — produtividade comercial: busca global, visões salvas e compartilhadas, campos personalizados, colunas, edição em massa e atalhos.
- **0.8.0-beta.18** — unificação visual: componentes, cores e estados padronizados em todas as telas.
- **0.8.0-beta.17** — continuidade comercial: da conversa à proposta, ao Pix e ao financeiro, com histórico no contato.
- **0.8.0-beta.16** — central do agente de IA e revisão das sugestões pela equipe, para piloto controlado.
- **0.8.0-beta.15** — agente de IA confiável: memória, conferência das respostas e testes com o modelo real.
- **0.8.0-beta.14** — correção emergencial: o agente de IA não perde mais o fio da conversa.
- **0.8.0-beta.13** — conversa legível a 1024 px e no celular; endereços inválidos sem tela em branco.
- **0.8.0-beta.12** — botão principal visível no login, no cadastro e na recuperação de senha.
- **0.8.0-beta.11** — painel abre quase duas vezes mais rápido (idiomas sob demanda, compressão Brotli); correções no recebível previsto e na exclusão de negociação.
- **0.8.0-beta.10** — negociação com ações no topo, funil sem rolagem lateral, sugestões de próximo passo e menu em seções.
- **0.8.0-beta.9** — formulários mais calmos, financeiro mais rápido, Início sem repetição e contraste no tema escuro.
- **0.8.0-beta.8** — Início com o trabalho do dia primeiro, funil mais denso, carregamento com esqueleto.
- **0.8.0-beta.7** — fase 1 do acabamento visual: cabeçalho único, estados vazios diretos, cantos e filtros padronizados.
- **0.8.0-beta.6** — Agente de IA respondendo no WhatsApp, modelos prontos
  por ramo, perguntas frequentes, jeito de falar e regras prontas; ícones mais
  concretos.
- **0.8.0-beta.5** — IA de qualquer provedor (OpenRouter, Claude, Gemini…)
  com modelo por autocompletar, sugestões nos campos de configuração e visual
  mais moderno.
- **0.8.0-beta.4** — funil que segue o dinheiro (proposta aceita / Pix pago),
  Pix com um clique na conversa, linha do tempo única com resumo por IA,
  visões salvas, busca Ctrl+K de negociações e permissão por agente.
- **0.8.0-beta.3** — funil no estilo Kommo: negociação dentro da conversa,
  adição rápida, fechar arrastando, conversa nova vira negociação e telas
  vazias que explicam cada módulo.
- **0.8.0-beta.2** — conexão de páginas do Facebook em apps Meta novos
  (Login do Facebook para Empresas).
- **0.8.0-beta.1** — **Salesbot** no CRM (robô de vendas visual no estilo do
  Kommo), pacote por segmento no cadastro, baixa do Pix pelo padrão do Banco
  Central, guia do WhatsApp oficial e dependências sem vulnerabilidades conhecidas.
- **0.7.4-beta.1** — backup do banco usado pelo Rails, restauração verificada,
  instalação sem WhatsApp por padrão e links de instalação corrigidos.
- **0.7.3** — preparação para a divulgação pública: o repositório passa a ser o
  **Community Edition** (MIT) e as vulnerabilidades de dependências de produção
  são zeradas. Detalhes abaixo e em [`docs/OPENSOURCE.md`](./docs/OPENSOURCE.md).
- **0.7.2** — fechamento de resíduos da marca original em links visíveis ao
  usuário e licença explicada, em linguagem direta, para quem usa em produção ou
  distribui.
- **0.7.1** — correções de vitrine e cobertura de testes: os arquivos voltados
  ao público (segurança, código de conduta, modelos de issue) passam à marca
  EIXO, e README e landing deixam explícito o que o produto faz e não faz.
- **0.7.0** — CRM mais visual e útil no dia a dia: modelos prontos de funil,
  cartões de negociação com o próximo passo, visão geral com período e negociações
  que precisam de atenção, e caixas de entrada que explicam o que falta para cada
  canal funcionar.
- **0.6.0** — Página Inicial com o resumo do dia, guia de configuração passo a
  passo e o **Agente de IA** que responde os clientes no WhatsApp com os dados da
  empresa.
- **0.5.0** — instalação na VPS com scripts próprios (`deploy/app`), backup diário,
  testes ponta a ponta do fluxo da secretária no CI e o painel 100% em português.
- **0.4.0** — os módulos do EIXO passam a fazer parte do núcleo (disponíveis em
  qualquer instalação self-hosted) e a primeira imagem pronta no GHCR, para
  instalar em uma VPS de 2 GB sem compilar.
- **0.3.0** — o runtime passa do Rails 8.0.5.2 para o **Rails 8.1.4.1** (série com
  suporte de segurança até outubro de 2027).
- **0.2.2** — telemetria e consulta de versão ao hub do Chatwoot passam a ser
  **opt-in** (`ENABLE_CHATWOOT_TELEMETRY`).
- **0.2.1** — acabamento: console de Super Administrador 100% em português, com
  página "Sobre", guia de **Primeiros passos** e verificação do estado dos recursos.
- **0.2.0** — primeiro grande salto de produto: o EIXO passa a reunir **CRM,
  atendimento, automação e IA**, com Catálogo, Rastreamento, Propostas, Pix,
  Financeiro, Agenda e Consultas, a integração com a **Evolution API** para
  WhatsApp e o produto 100% em português (pt-BR).
- **0.1.0** — versão inicial do fork sobre o Chatwoot: atendimento omnichannel com
  caixa de entrada unificada, relatórios e Help Center, além da primeira
  configuração de marca e idioma.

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

## Divulgar e usar comercialmente

O EIXO pode ser usado, modificado, distribuído e **vendido** livremente: o que se
distribui publicamente é o **EIXO Community Edition**, sob a licença MIT. O passo
a passo para publicar o repositório e oferecer o EIXO comercialmente está em
[`docs/DIVULGACAO.md`](./docs/DIVULGACAO.md).

## Comunidade e contribuição

Dúvidas, ideias e relatos de uso são bem-vindos nas
[Discussions](https://github.com/torresguilherme/eixo/discussions).

- **Bug ou pedido de recurso:** abra uma [issue](https://github.com/torresguilherme/eixo/issues).
- **Vulnerabilidade de segurança:** siga o [SECURITY.md](./SECURITY.md) (não use issue pública).
- **Contribuir com código:** veja [`docs/DESENVOLVIMENTO.md`](./docs/DESENVOLVIMENTO.md) e o [código de conduta](./CODE_OF_CONDUCT.md).

## Baseado no Chatwoot

O EIXO é construído sobre o [Chatwoot](https://github.com/chatwoot/chatwoot), uma plataforma de atendimento ao cliente de código aberto, e distribui o trabalho original sob a licença MIT. Obrigado à equipe e à comunidade do Chatwoot.

## Licença

Este projeto é distribuído sob a licença **MIT (Expat)**. Você pode usar,
modificar, distribuir e **vender**, mantendo o aviso de copyright. Componentes de
terceiros mantêm suas licenças originais. Consulte o arquivo [LICENSE](./LICENSE)
para os termos completos.

### Community Edition e a pasta `enterprise/`

O checkout atual e a imagem da **EIXO Community Edition** excluem a pasta
`enterprise/` do Chatwoot, cuja licença comercial ("Chatwoot Enterprise License")
proíbe publicar, distribuir ou vender sem assinatura válida. Ela fica apenas no
ambiente local de desenvolvimento e **não é versionada** (está no `.gitignore`).

- A Community Edition inclui o EIXO e o núcleo MIT do Chatwoot. Para a
  distribuição de versões anteriores, veja o [checklist](./docs/DIVULGACAO.md#antes-de-divulgar-checklist).
- Quem quiser os recursos Premium herdados (SAML, marca personalizada, auditoria,
  capacidade de agente, chamadas de voz) precisaria adicionar a pasta
  `enterprise/` por conta própria — e, para usá-la em **produção**, precisa de
  uma assinatura válida com a Chatwoot.
- O registro técnico de que nenhum arquivo do `enterprise/` do Chatwoot foi
  copiado para o núcleo está em [`docs/LICENCA.md`](./docs/LICENCA.md).

O EIXO é um projeto independente e **não é afiliado, patrocinado ou endossado pela Chatwoot Inc.**

*Chatwoot* &copy; 2017-2026, Chatwoot Inc. *EIXO* &copy; 2026.
