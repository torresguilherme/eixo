<img src="./.github/screenshots/header.png#gh-light-mode-only" width="100%" alt="EIXO"/>
<img src="./.github/screenshots/header-dark.png#gh-dark-mode-only" width="100%" alt="EIXO"/>

___

# EIXO

**Do primeiro contato ao pagamento, sem perder o fio da venda.**

<!-- selos:inicio (gerado por script/publico/sincronizar.mjs) -->
[![beta atual: 0.8.0-beta.21](https://img.shields.io/badge/beta%20atual-0.8.0--beta.21-B4691F)](https://github.com/torresguilherme/eixo/releases/tag/v0.8.0-beta.21)
[![estável: 0.7.3](https://img.shields.io/badge/est%C3%A1vel-0.7.3-172A3B)](https://github.com/torresguilherme/eixo/releases/tag/v0.7.3)
[![licença: MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-172A3B)](./LICENSE)
[![site: eixocrm.cv](https://img.shields.io/badge/site-eixocrm.cv-172A3B)](https://eixocrm.cv)
<!-- selos:fim -->

O EIXO é um CRM gratuito e de código aberto que reúne **atendimento, vendas, propostas, Pix e financeiro** em um só lugar. A edição Community pode ser instalada no seu servidor sem assinatura, cobrança por usuário ou prazo de validade.

A instalação própria da edição Community segue os termos da [licença MIT](./LICENSE) e pode ser operada de forma independente. Hospedagem, infraestrutura, manutenção e suporte são serviços opcionais que podem ser contratados à parte.

[Site](https://eixocrm.cv) · [Novidades](https://eixocrm.cv/novidades/) · [Instalar em uma VPS](./docs/DEPLOY_VPS.md) · [Versões](https://github.com/torresguilherme/eixo/releases)

<img src="./.github/screenshots/dashboard.png#gh-light-mode-only" width="100%" alt="Painel do EIXO com dados fictícios"/>
<img src="./.github/screenshots/dashboard-dark.png#gh-dark-mode-only" width="100%" alt="Painel do EIXO com dados fictícios"/>

---

## Como usar

| Opção | Disponibilidade | Responsabilidade |
|---|---|---|
| **Instalação própria** | Disponível. R$ 0 de licença. | Sua equipe configura a VPS, as atualizações e os backups. |
| **Demonstração hospedada** | Em preparação. O cadastro público está fechado. | A experiência prevista começa após a confirmação do e-mail e dura 10 dias, sem cartão ou cobrança automática. |
| **Hospedagem e manutenção** | Oferta em preparação. | A proposta vai descrever infraestrutura, operação, backups e suporte. |

VPS, domínio, armazenamento, e-mail, WhatsApp oficial e provedores de IA podem ter custos próprios. A gratuidade cobre o software da edição Community.

A exportação de contatos está disponível. O pacote de migração individual da demonstração e o centro de exportações estão em homologação. O administrador de uma instalação própria pode seguir o procedimento de backup e restauração da instalação. [Guia Docker Compose](./docs/DEPLOY_VPS.md) · [Privacidade](https://eixocrm.cv/privacidade/) · [Segurança](./SECURITY.md).

### O que já está disponível

#### Atendimento
- Uma caixa de entrada para WhatsApp, Instagram, Facebook, Telegram, TikTok, LINE, SMS, e-mail, chat do site e canais próprios pela API.
- Notas internas com @menção, respostas prontas, distribuição automática e horário de atendimento.
- Central de ajuda com artigos públicos.

#### CRM e vendas
- Contatos e empresas com conversas, negociações, propostas e pagamentos na mesma ficha.
- Funil por etapas, tarefas com prazo, metas e relatórios de conversão.
- **Salesbot:** robô de vendas visual, em página própria. Pergunta com botões, guarda a resposta, decide o caminho, espera e move a negociação. Para quando uma pessoa assume.
- Catálogo de produtos e serviços, com variações e estoque.

#### Da proposta ao dinheiro
- Propostas com aceite por link, envio por e-mail e PDF.
- Cobrança por Pix, com copia-e-cola e QR Code, a partir da proposta ou da conversa.
- Financeiro com contas, categorias, histórico de alterações e permissões por pessoa.

#### Produtividade
- Busca global com Ctrl+K.
- Campos personalizados, visões salvas e compartilhadas, edição em massa.
- Agenda com Google Agenda, consultas por profissional e importação de planilhas.
- Integrações com Slack, Shopify e Linear, API e webhooks.

#### Central do Agente de IA
- Comportamento, conhecimento, laboratório de testes e histórico em um só lugar, com o provedor de IA que você escolher.
- Indicada hoje para **sugerir respostas que a equipe revisa e envia**. O modo que responde sozinho **ainda não foi aprovado** nas nossas avaliações com modelo real ([relatório](./docs/AVALIACAO_REAL_IA_BETA_21.md)).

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

<!-- versao:inicio (gerado por script/publico/sincronizar.mjs) -->
| | Versão | Imagem Docker |
|---|---|---|
| **Beta atual**, no ar desde 23/12/2026 | [0.8.0-beta.21](https://github.com/torresguilherme/eixo/releases/tag/v0.8.0-beta.21) | `ghcr.io/torresguilherme/eixo:0.8.0-beta.21` |
| **Última estável** | [0.7.3](https://github.com/torresguilherme/eixo/releases/tag/v0.7.3) | `ghcr.io/torresguilherme/eixo:0.7.3` |
<!-- versao:fim -->

As versões beta são para pilotos e pedem backups recentes. O GitHub destaca a última versão estável e exibe as betas publicadas como pré-releases. As candidatas de laboratório entram na lista pública depois da publicação. Os detalhes de cada versão estão em [Novidades](https://eixocrm.cv/novidades/) e no [CHANGELOG](./CHANGELOG.md).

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

Para colocar no ar em uma VPS com Docker Compose, siga o guia [Deploy do EIXO em uma VPS](./docs/DEPLOY_VPS.md).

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
