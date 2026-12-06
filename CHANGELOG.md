# Changelog

Todas as mudanças relevantes do **EIXO** são registradas aqui.
O projeto mantém o formato [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/)
e o versionamento semântico.

## [0.3.0] — 2026-12-04

O runtime do EIXO passa do Rails 8.0.5.2 para o **Rails 8.1.4.1**, uma série com
suporte de segurança até outubro de 2027. As dependências acompanham o novo
framework, a reconfirmação de e-mail volta a funcionar e nada dos formatos
persistidos, das integrações ou dos defaults de framework (seguem em 7.0) muda.

### Alterado

- **Rails:** `rails` e os gems do framework passam para **8.1.4.1**. As
  dependências acompanham: `acts-as-taggable-on` 13, `bullet` 8.3.1 (dev),
  `devise-two-factor` 6.4.1, `devise_token_auth` 1.3.0, `rails-i18n` 8.1.2,
  `responders` 3.2.1 e `action_text-trix` 2.1.19. O `sidekiq` permanece em 7.3.10
  (`~> 7.3.10`) com `connection_pool` 2.5.5 (`< 3`), e o `administrate` continua
  em 1.0.0.
- **Schema:** o dump passa a se declarar `ActiveRecord::Schema[8.1]`; nenhuma
  tabela, coluna, índice ou dado é alterado.

### Corrigido

- **Reconfirmação de e-mail:** o `devise_token_auth` 1.3.0 renomeou o gancho que
  força a checagem de mudança de e-mail para `devise_will_save_change_to_email?`.
  Sem tratá-lo, a troca de e-mail passava a ser gravada na hora, sem preencher
  `unconfirmed_email` nem enviar o link de confirmação. O modelo `User` volta a
  reportar a mudança real nos dois nomes.
- **Pix:** uma cobrança cancelada ou expirada não pode mais ser confirmada por um
  webhook atrasado ou reenviado (evita receita fantasma); o webhook de confirmação
  passa a ter limite de tentativas por IP e o token por cobrança deixa de ser
  exposto na listagem.
- **Propostas:** um link público já vencido encerra a proposta como expirada e não
  aceita mais uma decisão fora do prazo de validade.
- **Consultas:** o contato precisa pertencer à mesma conta da consulta.
- **Financeiro:** contas sem moeda definida são tratadas como BRL ao escolher a
  conta de destino do Pix e a moeda dominante do resumo.
- **Agenda:** o lembrete é marcado como enviado de forma atômica, evitando e-mails
  duplicados em execuções concorrentes.
- **Catálogo:** estoque e estoque mínimo não aceitam valores negativos, e os
  valores de moeda e data seguem o idioma do usuário.

### Notas

- Os defaults de framework continuam em `config.load_defaults 7.0`; a ativação
  acumulada dos defaults 7.1, 7.2, 8.0 e 8.1 permanece um trabalho separado.
- Rollback é apenas de código para a versão anterior (Rails 8.0.5.2); os formatos
  persistidos são compatíveis.
- Guia de migração: `docs/rails_upgrades/8_1.md`.

## [0.2.2] — 2026-12-04

Fechamento das pendências abertas no 0.2.1: a instância deixa de enviar telemetria
e consultas de versão ao hub do Chatwoot por padrão, e o SDK do widget passa a ser
gerado também no ambiente de desenvolvimento.

### Alterado

- **Telemetria:** o envio de métricas, registro e eventos ao hub do Chatwoot passa
  a ser **opt-in** (`ENABLE_CHATWOOT_TELEMETRY`); `DISABLE_TELEMETRY` continua
  forçando o desligamento. Sem telemetria, a checagem diária de versão, o registro
  da instância e os eventos de instância não são enviados; uma atualização de
  cobrança explícita no Super Administrador segue disponível, sem as métricas.
- **Desenvolvimento:** o `Procfile.dev` passou a reconstruir o SDK do widget
  (`/packs/js/sdk.js`) em modo watch, evitando o 404 do snippet de instalação em
  desenvolvimento.

### Notas

- Com a telemetria desligada, o plano e o status de assinatura deixam de ser
  sincronizados automaticamente pelo hub. Em instalações self-hosted o plano é
  definido localmente (`INSTALLATION_PRICING_PLAN`), e o botão de atualização do
  Super Administrador segue disponível para sincronizar sob demanda.

## [0.2.1] — 2026-12-04

Rodada de acabamento e confiabilidade do console e dos módulos: o console de
Super Administrador fica **integralmente em português**, ganha a página
**Primeiros passos** (com verificação automática dos recursos Premium) e afina a
configuração da instalação; o WhatsApp (Evolution) passa a preencher o **nome
salvo e a foto** do contato; e entram envio por e-mail de propostas e lembretes
de agenda, além de uma rodada de correções de marca e idioma.

### Adicionado — Super Administrador

- Console de Super Administrador (e tela de login) **integralmente em pt-BR**,
  com página **Sobre** e destaque ao autor Guilherme Torres.
- Página **Primeiros passos** (`/super_admin/getting_started`) com checklist
  conferido contra o estado real da instalação e atalhos de configuração.
- **Verificação automática dos recursos Premium** (Enterprise) na página de
  primeiros passos, com resumo e atalho de configuração.
- Campo **`support_email` editável por conta** no formulário do Super Admin,
  lendo o valor **armazenado** da conta.
- Tela global de **SMTP** no Super Admin.
- Guia de configuração dos módulos do EIXO para instalações novas, com os passos
  pendentes levando direto ao fluxo de criação.

### Adicionado — negócio e atendimento

- **Envio de proposta por e-mail** com PDF anexo.
- **Lembretes de eventos da agenda** por e-mail para os contatos.
- **Pix da proposta** e lançamento automático do recebimento quando o Pix é pago.
- Módulos do EIXO **habilitados por padrão** para contas novas.

### Corrigido

- **WhatsApp (Evolution):** o adapter passou a consultar
  `POST /chat/fetchProfile/{instance}` e a preencher o **nome salvo** (apenas
  enquanto ainda for o telefone) e a **foto** do contato via
  `Avatar::AvatarFromUrlJob`, com limite de uma consulta por contato a cada
  10 minutos.
- **Idioma:** `DEFAULT_LOCALE` passa a definir o `I18n.default_locale` de fato;
  e-mails e jobs em segundo plano seguem o idioma da instalação.
- **WhatsApp:** leitura do texto de mensagens de template e de container do
  Evolution.
- **Agenda:** sincronização de eventos serializada, evitando cópias duplicadas no
  Google Calendar.
- **Dashboard:** cache, datas, limites e textos de demonstração revisados.
- **Inbox:** aba de configuração do **Evolution WhatsApp** exposta.
- **Permissões:** ações de estado vazio restritas a administradores em CRM e
  Catálogo.
- **Marca:** remoção dos resíduos do nome Chatwoot na interface, mailers e avisos
  de integração; favicons e ícones de app regerados com cache atualizado.
- **Rastreamento:** páginas de erro do redirecionamento público localizadas.

## [0.2.0] — 2026-12-03

Segunda versão do fork e o primeiro grande salto de produto: o EIXO deixa de ser
apenas uma plataforma de atendimento e passa a reunir **CRM, atendimento,
automação e IA** com os módulos de negócio próprios, tudo em português.

### Adicionado — módulos de negócio

- **Catálogo e estoque** — cadastro de produtos, categorias, variações e
  controle de estoque com componentes.
- **Rastreamento e atribuição** — jornadas do visitante até a venda, com
  relatórios de origem.
- **Propostas e documentos** — proposta comercial com itens, desconto, validade
  e link público; o cliente **aprova ou recusa** direto na página e há **PDF**
  para download.
- **Pix** — cobranças com **BR Code**, **QR Code** na página pública,
  **confirmação automática por webhook** e **expiração** de cobranças vencidas.
- **Financeiro** — contas, categorias e lançamentos, com totais consistentes por
  moeda.
- **Agenda** — compromissos com **sincronização bidirecional com o Google
  Calendar**.
- **Consultas** — agendamento de consultas por profissional.
- **Envio pela conversa** — proposta e cobrança Pix podem ser enviadas direto do
  compositor de mensagens, com link público gerado na hora.

### Adicionado — WhatsApp (Evolution API)

- Provedor **Evolution API** integrado como inbox oficial, com pareamento por
  nome da inbox e QR Code.
- Envio e recebimento de **mídia (base64)**, eventos de **exclusão de mensagem**
  e **status de entrega**, e página de configuração de WhatsApp adaptada.
- **Evolution API embutida** nos composes Docker de desenvolvimento, teste e
  produção.

### Adicionado — plataforma, marca e idioma

- **100% em português (pt-BR)**, que passa a ser o idioma padrão da instalação.
- **Nova identidade EIXO** — paleta própria, tela de login redesenhada, páginas
  públicas com marca e **nova logo** (o feixe que converge para um eixo), com
  favicons e ícones de app regerados.
- **Landing page** oficial versionada no repositório.
- **Gating do menu lateral** por feature flag, alinhado às rotas dos módulos.
- **Copilot** com suporte a modelos self-hosted.

### Corrigido (destaques)

- **Pix**: validação do formulário, marcador de uso único, formatação do valor em
  pt-BR e colisão de `txid` em branco.
- **Catálogo**: escrita de estoque serializada e tolerância a componentes órfãos.
- **Financeiro**: categorias, moeda e `paid_at` consistentes; moedas separadas
  nos totais.
- **CRM**: reordenação de negócios e métricas do funil; totais por moeda.
- **Agenda**: callback OAuth para o dashboard e mover/remover o evento do Google.
- **Propostas**: rejeição de produtos de outra conta, pré-visualização de
  desconto limitada, badge de status localizado e posição em branco tratada.
- **WhatsApp/Evolution**: pareamento (patch baileys), URL do webhook separada da
  URL pública, mídia em base64, leitura de eventos de exclusão e status.
- **Segurança e políticas**: exclusão de registros de negócio exige
  administrador.
- **API**: filtros com valores inválidos passam a responder **422**.
- **Rastreamento**: página de jornadas não quebra mais com mensagens agrupadas.

### Notas

- Baseado no **Chatwoot 4.20.2**, sob a licença MIT.

## [0.1.0] — 2026-12-01

- Versão inicial do fork do EIXO sobre o Chatwoot: atendimento omnichannel,
  caixa de entrada unificada, relatórios e Help Center, com a primeira
  configuração de marca e idioma.

[0.3.0]: https://github.com/torresguilherme/eixo/releases/tag/v0.3.0
[0.2.2]: https://github.com/torresguilherme/eixo/releases/tag/v0.2.2
[0.2.1]: https://github.com/torresguilherme/eixo/releases/tag/v0.2.1
[0.2.0]: https://github.com/torresguilherme/eixo/releases/tag/v0.2.0
[0.1.0]: https://github.com/torresguilherme/eixo/releases/tag/v0.1.0
