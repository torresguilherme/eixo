# EIXO — rodada 14: WhatsApp "sem conteúdo", marca na barra lateral e login

Data: 2026-12-03 · Branch: `main` · Base: `3f4c38a19`
Testes na GUI em `http://localhost:3100` — conta 1 "Aurora Ambientes" (tema
escuro, `pt_BR`) e conta 736 "Instalacao Limpa EIXO" (instalação limpa).

Quatro frentes nesta rodada: (1) a mensagem de WhatsApp que chegava **sem
conteúdo** na conversa; (2) a auditoria da marca nova; (3) o ícone "só a igreja"
na barra lateral; (4) o reforço de identidade na tela de login.

---

## 1. WhatsApp: mensagem recebida "sem conteúdo"

### Sintoma

Na inbox de teste (180) a mensagem `source_id=5AFBB564BAF987BA44`
(conversa 77, mensagem 116) aparecia vazia na timeline — um PDF de fatura da
Claro, na verdade um **`templateMessage`** (mensagem de modelo de empresa).
O adapter Evolution só lia `conversation` e `extendedTextMessage.text`, então o
corpo do template caía em `content=""`.

### Correção

Arquivo `app/services/whatsapp/incoming_message_evolution_service.rb`:

- **Texto de mensagens não-plain** via `TEXT_SOURCES` (primeiro não-vazio vence):
  `conversation`, `extendedTextMessage.text`, `templateMessage.hydratedTemplate.hydratedContentText`,
  `buttonsMessage.contentText|headerText`, `interactiveMessage.body.text`,
  `listMessage.description|title`, `buttonsResponseMessage.selectedDisplayText`,
  `templateButtonReplyMessage.selectedDisplayText`, `listResponseMessage.title`.
- **Desembrulho de contêineres** via `CONTAINER_MESSAGE_KEYS`
  (`ephemeralMessage`, `viewOnceMessage`, `viewOnceMessageV2`,
  `viewOnceMessageV2Extension`, `documentWithCaptionMessage`): o payload real
  fica em `message`; sem desembrulhar, mídia de visualização única virava "texto"
  vazio. O desembrulho é recursivo.
- **`ptvMessage` → `video`** em `MEDIA_MESSAGE_KEYS`: nota de vídeo redonda do
  WhatsApp deixa de ser ignorada.

### Prova no payload real

O payload real da mensagem 116 foi lido do Postgres do Evolution
(`eixoot_modtest-evolution-postgres-1`, tabela `Message`, `key->>'id'`). É um
`templateMessage` com `hydratedTemplate.documentMessage` (o PDF da fatura, ainda
cifrado no CDN) e `hydratedTemplate.hydratedContentText` com o corpo. Passado
pelo adapter corrigido: antes `content=""`; agora `type=text` e
`text.body="*Olá, esse é o nosso canal oficial da Claro no Whatsapp!* ✅ ..."`.

### Mensagem já existente (reparo único)

Em toda a inbox 180 havia **5** mensagens recebidas com conteúdo em branco: 104,
105, 109 e 110 são **mídia com anexo** (normal); a **116** era a única realmente
vazia. O pipeline **não reprocessa** um `source_id` já visto
(`return if find_message_by_source_id`), então a correção vale para **mensagens
novas**; a 116 (o artefato que o usuário reportou) foi reparada em lugar com o
texto extraído do payload real do Evolution. Na GUI a conversa #19 (id interno
77) passou a exibir o corpo completo do template.

### Regressão

`spec/services/whatsapp/incoming_message_evolution_service_spec.rb` ganhou dois
exemplos: leitura de texto de `templateMessage` e desembrulho de
`viewOnceMessageV2` em anexo de imagem. O `after` limpa as chaves de dedup do
Redis (`MESSAGE_SOURCE_KEY::*`), que **não** são revertidas pelas fixtures
transacionais — sem isso o segundo run deduplica e falha. **5 exemplos, 0
falhas**, idempotente (re-executado na sequência).

---

## 2. Auditoria da marca nova

A logo nova **já está aplicada em todo lugar**. Mapa verificado:

| Superfície | Arquivo | Conteúdo |
| --- | --- | --- |
| Logo principal | `public/brand-assets/logo.svg` | `logo/eixo-logo-preto.svg` |
| Logo tema escuro | `public/brand-assets/logo_dark.svg` | `logo/eixo-logo-branco.svg` |
| Miniatura/símbolo | `public/brand-assets/logo_thumbnail.svg` | ícone igreja sobre `#172A3B` |
| Favicons/PNG | `favicon.ico`, `favicon-*`, `android-icon-*`, `apple-icon-*`, `ms-icon-*` | igreja EIXO |
| Manifesto | `public/manifest.json` | EIXO |
| Landing | `public/landing/assets/` | eixo-logo, eixo-logo-branco, eixo-simbolo |
| Super Admin | `logo` / `logo_dark` / `thumbnail` | EIXO |

Ajuste extra: `public/browserconfig.xml` — `TileColor` de `#ffffff` para
`#172A3B` (fundo do ícone da igreja, coerente com o tile do Windows).

---

## 3. Barra lateral: "só a igreja"

`app/javascript/dashboard/components-next/icon/Logo.vue` deixou de usar o
`logoThumbnail` (ícone sobre quadrado) e passa a renderizar **apenas o glifo da
igreja**, theme-aware, direto do `public/`:

- claro → `/brand-assets/logo_mark.svg` (traço preto);
- escuro → `/brand-assets/logo_mark_dark.svg` (traço branco).

`public/brand-assets/logo_mark.svg` e `logo_mark_dark.svg` são **cópias exatas**
de `logo/igreja/igreja-icone-preto.svg` e `logo/igreja/igreja-icone-branco.svg`
(SHA-1 conferido). O `Sidebar.vue` subiu o ícone de `size-4` para `size-5`.

Os caminhos são strings literais para o Vite não tentar resolvê-las como módulos
(o `alias` não cobre `/public/brand-assets/`).

**GUI:** barra lateral em tema escuro mostra o glifo branco limpo, sem o
quadrado de fundo. Console 0 erros.

---

## 4. Tela de login

`app/javascript/v3/views/login/Index.vue`:

- logo do painel esquerdo de `h-10` → `h-16 xl:h-20`;
- título da instalação de `text-4xl` → `text-5xl`;
- **marca d'água** da igreja (opacidade 5%) no canto inferior direito do painel;
- logo mobile de `h-8` → `h-12`.

**GUI:** painel esquerdo com logo maior e marca d'água visível; layout mobile
mantido. Console 0 erros.

---

## Validação desta rodada

- RSpec do adapter Evolution: **5 exemplos, 0 falhas**, idempotente.
- ESLint + Prettier limpos em `Logo.vue`, `Sidebar.vue` e `login/Index.vue`.
- GUI: login, barra lateral (tema escuro) e guia "Primeiros passos" sem erros no
  console; deep-link "Configurar" continua abrindo o formulário certo.
- Dados de teste preservados (inbox 179/180; conversa 116 segue visível, agora
  com conteúdo).
