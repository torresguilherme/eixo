# Changelog

Todas as mudanças relevantes do **EIXO** são registradas aqui.
O projeto mantém o formato [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/)
e o versionamento semântico.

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

[0.2.0]: https://github.com/torresguilherme/eixoot/releases/tag/v0.2.0
[0.1.0]: https://github.com/torresguilherme/eixoot/releases/tag/v0.1.0
