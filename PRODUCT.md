# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

**Primário:** pequenas empresas e secretarias no Brasil que atendem clientes
por WhatsApp e precisam conduzir da conversa até o recebimento sem trocar de
ferramenta. É comum a operação ser conduzida por uma única pessoa
("secretaria") que alterna entre atender, orçar e cobrar.

**Secundários:** equipes de vendas e atendimento que trabalham funil,
propostas e cobrança; e administradores de instalações self-hosted que operam
a própria infraestrutura e priorizam controle dos dados e localização.

## Product Purpose

O EIXO reúne **atendimento, CRM, financeiro e Pix** em um só lugar. Ele existe
para eliminar o retrabalho de levar o contato até a cobrança: a conversa, o
negócio, a proposta, o Pix e o lançamento financeiro vivem no mesmo sistema.
O sucesso é uma operação em que a pessoa atende, orça, cobra e dá baixa sem
copiar e colar, sem digitar de novo e sem erro humano.

## Positioning

O EIXO é a única das alternativas próximas que cobre o **fluxo completo da
conversa ao recebimento em português**: inbox omnichannel + CRM + proposta com
PDF e aceite público + Pix com QR Code e webhook de confirmação + financeiro,
com WhatsApp via Evolution API, self-hosted e localizado por padrão. O
diferencial não é um canal isolado, é a **integração entre os módulos** — a
proposta aceita gera o Pix pré-preenchido e o Pix pago lança a receita.

## Operating Context

- Canais: live chat no site, WhatsApp (Evolution API / Baileys), e-mail e
  outros canais herdados.
- Documentos e materiais de trabalho: propostas (PDF server-side via Prawn),
  catálogo/estoque, lançamentos financeiros, agenda (Google Calendar) e
  consultas.
- Pagamento: Pix (BR Code / copia-e-cola e QR renderizado no cliente).
- Comunicação transacional: SMTP configurável no Super Admin (banco > env),
  e-mails de proposta, transcrição e lembretes.
- Avaliação da instalação: console de Super Admin (`/super_admin`) em pt-BR,
  com página **Sobre** e o guia **Primeiros passos**.

## Capabilities and Constraints

- Fork do **Chatwoot** sob licença MIT (a atribuição de licença é preservada;
  a marca original é removida da interface).
- Instalação **self-hosted** (Docker Compose ou processo local); pt-BR é o
  idioma padrão, ajustável por `DEFAULT_LOCALE` e `?locale=`.
- Recursos **Premium (Enterprise)** disponíveis conforme edição/plano (SAML,
  marca personalizada, capacidade de agente, auditoria, remover marca, chamadas
  de voz).
- WhatsApp integra somente o motor **Baileys** (API não oficial); a API oficial
  da Meta (Cloud API) e recursos Meta-only **não** são suportados.
- Pix funciona **sem PSP** hoje: a confirmação vem de marcação manual ou do
  webhook por cobrança; conciliação real exige credenciais de provedor.
- Fora de escopo declarado: Instagram, chamadas de voz via Meta.

## Brand Commitments

- Nome: **EIXO**. Tagline: **"Todas as conexões passam por aqui."**
- Autor e mantenedor: **Guilherme Torres** — destacado na página Sobre do
  console, no rodapé e no README.
- Símbolo: um **feixe de linhas curvas que converge para um eixo central**,
  representando conexões que chegam de todos os lados e se encontram em um só
  lugar. Ativos em `public/brand-assets/`, `public/landing/assets/` e `brand/`;
  a descrição canônica está em `brand/README.md`.
- Paleta de marca: Navy `#172A3B`, Aço `#4C7FB0` (modo escuro), Laranja
  `#F2A65A`, Areia `#E9E5DC`, Tinta `#0A121B`, Vermelho `#E5484D`.
- Voz: português do Brasil, direta e acolhedora, sem referências à marca
  original.

## Evidence on Hand

- `README.md` e `CHANGELOG.md` — recursos, versões e autoria.
- `docs/super-admin-roadmap.md` — fases, entregas e pendências do console.
- `eixo-e2e-evidence/` — rodadas de validação em GUI (i18n, marca, fluxo de
  secretaria, carga/corrida, SMTP, Super Admin, animático).
- `brand/` — filme, storyboard, hero e telas de produto; `logo/`.
- `docs/WHATSAPP_EVOLUTION_INTEGRATION.md`, `docs/CRM_PIPELINE_VALIDATION.md`,
  `docs/rails_upgrade_assessment.md`, `docs/captain_v1_sunset.md`.

Ausências que o trabalho futuro **não deve fabricar**: depoimentos de clientes,
benchmarks de desempenho, preços e promessas de suporte oficial.

## Product Principles

1. **Um fluxo, não ilhas.** Toda melhoria deve encurtar o caminho entre
   conversa, negócio, cobrança e recebimento.
2. **Português primeiro.** Textos, formatos e fluxos nascem em pt-BR; outros
   idiomas são adaptação.
3. **Pronunciar o que é real.** Se depende de terceiros (PSP, Meta) ou é
   aproximado (Baileys), a interface diz isso em vez de prometer o que não faz.
4. **Pronto para uma pessoa só.** A operação padrão precisa funcionar para uma
   secretaria, com valores e caminhos sugeridos em vez de campos em branco.
5. **Não perder o que funcionou.** O que veio do upstream é reusado; o que é da
   EIXO se sustenta por si.
