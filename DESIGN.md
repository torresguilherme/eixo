---
name: EIXO
description: Atendimento, CRM, financeiro e Pix num só lugar, em português.
colors:
  brand-navy: "#172A3B"
  brand-steel: "#4C7FB0"
  brand-orange: "#F2A65A"
  brand-sand: "#E9E5DC"
  brand-ink: "#0A121B"
  brand-red: "#E5484D"
  canvas: "#F7F7F7"
  surface: "#FFFFFF"
  slate-12: "#1C2024"
  slate-11: "#60646C"
  slate-9: "#8B8D98"
  slate-7: "#CDCED6"
  slate-3: "#F0F0F3"
typography:
  display:
    fontFamily: InterDisplay, Inter, system-ui, sans-serif
    fontWeight: "620"
  headline:
    fontFamily: InterDisplay, Inter, system-ui, sans-serif
    fontWeight: "520"
  title:
    fontFamily: Inter, system-ui, sans-serif
    fontWeight: "460"
  body:
    fontFamily: Inter, system-ui, sans-serif
    fontSize: "0.875rem"
    fontWeight: "420"
    lineHeight: "1.6"
  label:
    fontFamily: Inter, system-ui, sans-serif
    fontSize: "0.75rem"
    fontWeight: "520"
rounded:
  sm: "4px"
  md: "6px"
  lg: "8px"
  xl: "12px"
  2xl: "16px"
  full: "9999px"
spacing:
  1: "4px"
  2: "8px"
  3: "12px"
  4: "16px"
  5: "20px"
  6: "24px"
components:
  button-primary:
    backgroundColor: "{colors.brand-navy}"
    textColor: "#FFFFFF"
    rounded: "{rounded.lg}"
    height: "40px"
    padding: "0 16px"
  button-primary-faded:
    backgroundColor: "rgba(23, 42, 59, 0.1)"
    textColor: "{colors.brand-navy}"
    rounded: "{rounded.lg}"
    height: "40px"
    padding: "0 16px"
  button-danger:
    backgroundColor: "#E5484D"
    textColor: "#FFFFFF"
    rounded: "{rounded.lg}"
    height: "40px"
    padding: "0 16px"
  card:
    backgroundColor: "{colors.surface}"
    rounded: "{rounded.lg}"
  page-header:
    height: "56px"
    padding: "0 24px"
  dialog:
    rounded: "{rounded.xl}"
  badge:
    rounded: "{rounded.md}"
    height: "20px"
    padding: "0 8px"
---

# Design System: EIXO

## Overview

**Creative North Star: "O Feixe que Encontra o Eixo"**

Convenções gráficas que dispersam (bolhas de conversa, cartões, planilhas,
tarefas) são puxadas por linhas laranja até um eixo central: é literalmente o
símbolo da marca e a metáfora do produto — integrar o que estava espalhado em
um só lugar. O sistema visual é o espaço onde esse feixe encontra seu eixo:
superfícies claras e calmas, um só acento quente e nada de ruído.

A interface é uma ferramenta de trabalho, não um folheto. O ritmo é denso e
funcional, com hierarquia clara e pouca decoração: o conteúdo (conversas,
cartões, valores) é o protagonista. A marca aparece em três lugares e só neles
— navy como cor primária, laranja como destaque e o símbolo no feixe de
conexões. A cor de marca é aplicada por um token único (`--brand`), então todo
o produto (dashboard, portal, widget, Super Admin, e-mails) muda junto.

**Key Characteristics:**
- Base neutra clara (Radix slate) com um único acento de marca quente.
- Navy `#172A3B` em modo claro; Aço `#4C7FB0` em modo escuro para contraste.
- Laranja `#F2A65A` reservado para destaque e foco; nunca como cor de fundo de
  grandes áreas.
- Cantos contidos (6–8px em controles e cartões, 12px só em diálogos) e bordas
  de 1px no lugar de sombras.
- Tipografia Inter/InterDisplay, com pesos finos (420–620) para leitura densa.

## Colors

A paleta combina uma base neutra fria (Radix slate) com a identidade quente do
EIXO: navy, aço, laranja e areia.

### Primary
- **Navy (`#172A3B`)**: cor de marca em modo claro. Botão primário "solid",
  ícones de destaque, links e foco. Definido em `--brand`.
- **Aço (`#4C7FB0`)**: `--brand` em modo escuro, para manter contraste de
  botões primários sobre fundo escuro.

### Secondary
- **Laranja (`#F2A65A`)**: acento da marca. Linhas de conexão, realces e
  elementos de destaque; usado com parcimônia.

### Neutral
- **Areia (`#E9E5DC`)**: traço claro e texto sobre navy.
- **Tinta (`#0A121B`)**: fundo escuro mais profundo.
- **Vermelho (`#E5484D`)**: erro, perigo e exclusão.
- **Canvas (`#F7F7F7`)** `--background-color`: fundo do app em modo claro.
- **Superfície (`#FFFFFF`)** `--surface-1/2`: cartões, painéis e listas.
- **Slate (Radix 1–12)**: texto e bordas. Texto principal `slate-12`
  (`#1C2024`), secundário `slate-11` (`#60646C`), bordas `slate-3/7`.

### Named Rules
**A Regra do Acento Único.** O laranja e a marca ocupam menos de 10% de
qualquer tela. A raridade é o ponto: se tudo é destaque, nada é.

**A Regra do Token de Marca.** Cor de marca nunca é escrita direto num
componente; usa-se `bg-n-brand` / `text-n-brand` (token `--brand`), que resolve
para navy no claro e aço no escuro.

## Typography

**Display Font:** InterDisplay (fallback Inter, system-ui, sans-serif)
**Body Font:** Inter (fallback system-ui, sans-serif)

**Character:** Neutra e funcional. Os pesos não convencionais (420, 440, 460,
520, 620) dão à leitura densa um meio-tom entre regular e semibold, o que
mantém a interface sóbria sem parecer sem vida.

### Hierarchy
- **Display** (620, tamanhos grandes/clamp): títulos de marca na landing e no
  login ("Entrar no EIXO").
- **Headline** (520): títulos de página e seções.
- **Title** (460): títulos de cartão e cabeçalhos de painel.
- **Body** (420, `0.875rem`, `1.6`): texto padrão do app; largura de leitura
  confortável em painéis e mensagens.
- **Label** (520, `0.75rem`, frequentemente maiúsculo com `letter-spacing`):
  metadados, cabeçalhos de tabela e badges.

## Layout

Aplicação web em três colunas: barra lateral de navegação, lista e painel de
conteúdo — densidade alta, pensada para desktop, com colapso para uma coluna no
mobile (a barra vira gaveta e o painel ocupa a tela). O espaçamento segue a
escala de 4px do Tailwind (`p-4` = 16px, `gap-2` = 8px). Breakpoints:
`sm 640`, `md 768`, `lg 1024`, `xl 1280`, `2xl 1536`. Tabelas largas rolam
dentro do próprio contêiner, nunca estourando o documento.

## Elevation & Depth

Sistema híbrido: a profundidade vem principalmente de **camadas tonais** —
superfícies `--surface-1/2` sobre o canvas `--background-color`, separadas por
bordas de 1px (`--border-weak`/`--border-container`). Sombras são discretas e
funcionais, não decorativas: popovers, menus e diálogos ganham sombra para se
destacar da página, enquanto cartões e listas ficam apoiados na borda. O
`modal-backdrop` (`rgba(0,0,0,0.4)` no claro, `0.6` no escuro) afasta o
conteúdo de fundo quando um diálogo abre.

### Named Rules
**A Regra do Plano por Padrão.** Cartões e listas são planos em repouso. A
sombra aparece só como resposta a estado (elevação, hover, foco).

## Shapes

Cantos contidos e previsíveis: badges em `rounded-md` (6px); controles
(botões, inputs) e cartões em `rounded-lg` (8px); diálogos e o painel de
conteúdo em `rounded-xl` (12px); `rounded-full` só em avatares, pontos de status
e interruptores. `rounded-2xl` não é usado no app: é raio de marketing. As bordas são sempre de 1px, na cor de borda do
tema, nunca preta pura. Nada de recortes diagonais ou cantos retos duros — a
geometria é a do feixe que se resolve numa linha central: calma e contínua.

## Components

**Botões.** `Button.vue` (`components-next/button`) é a base: `inline-flex`,
`rounded-lg`, `outline-1`, transição de 100ms e leve `scale` no clique. Cinco
variantes — `solid` (padrão), `faded`, `outline`, `ghost`, `link` — combinadas
com as cores `blue` (= marca), `ruby` (perigo), `amber`, `slate` e `teal`.
Tamanhos `xs` (24px), `sm` (32px), `md` (40px, padrão), `lg` (48px). A cor
`blue` resolve o token `--brand`, então o primário é navy no claro e aço no
escuro.

**Cartões e painéis.** Superfície branca (`--surface-2`) sobre o canvas, borda
de 1px e raio `xl`/`2xl`. Título com peso 460–520 e meta-informação em slate.

**Inputs.** Fundo sutil (`--background-input-box`, ~3% de preto), borda de 1px
e raio de 8px; estado de foco pela cor de marca (`--brand`), sem "glow".

**Badges e status.** Raio `md` (6px), altura enxuta e rótulo em caixa alta ou
peso 520. Status usa cor semântica (verde/âmbar/vermelho) do tema; a marca não
é usada para status.

**Diálogos.** Cartão centralizado com `rounded-2xl`, fundo de superfície e
backdrop `rgba(0,0,0,.4/.6)`. Uma ação primária por diálogo, na cor de marca.

## Do's and Don'ts

- **Faça** aplicar a marca via `n-brand` / `--brand`; **não** escreva `#172A3B`
  dentro de componentes.
- **Faça** usar laranja e marca com parcimônia (destaque e foco); **não**
  pinte áreas grandes nem use a marca para status.
- **Faça** separar superfícies com borda de 1px e camadas tonais; **não**
  empilhe sombras para criar hierarquia.
- **Faça** manter o texto em pt-BR e o tom direto; **não** reintroduza a marca
  original nem strings em inglês na interface.
- **Faça** respeitar a escala de 4px e os raios 6/8/12px; **não** invente cantos
  retos duros nem use `rounded-2xl` em cartões.
- **Faça** um único cabeçalho de página para todos os módulos; **não** crie um
  layout de página por módulo.

## Operação (regras de produto)

O EIXO é usado o dia todo por quem atende, orça e cobra. Toda decisão visual
serve à tarefa: achar, decidir, agir. Referência de qualidade: Linear, Attio,
Stripe e Intercom, pela precisão e contenção, não pela aparência.

### Anatomia da página
- **Cabeçalho de módulo** (`ModulePageHeader`): altura mínima de `56px`,
  recuo de 16 px em telas estreitas e 24 px a partir de `sm`, com borda
  inferior. O título é um `h1` em `text-base` e peso 600. O apoio opcional
  usa `text-sm` e `slate-11`. Título, apoio e ações podem quebrar linha
  para preservar o conteúdo em telas estreitas. Use até uma ação primária.
- **Barra de ferramentas** (`ModuleToolbar`): usa o mesmo recuo do cabeçalho,
  agrupa busca e filtros com 8 px entre controles e permite quebra por linha.
  A busca (`ModuleSearchField`) reutiliza o campo e o ícone existentes,
  mantém 32 px de altura e recebe nome acessível. Datas seguem a mesma
  altura, com o rótulo ao lado do campo.
- **Conteúdo** encostado na grade de 4px; listas e tabelas ocupam a largura e
  rolam dentro do próprio contêiner.

### Hierarquia tipográfica (rem fixo, razão ~1.2)
| Uso | Classe | Peso |
|---|---|---|
| Título de página | `text-base` (16px) | 600 |
| Título de seção/cartão | `text-sm` (14px) | 600 |
| Corpo e células | `text-sm` (14px) | 420 |
| Metadado | `text-xs` (12px) `slate-11` | 420 |
| Rótulo de coluna | `text-xs` `slate-11` | 520, sem caixa alta |
| Número de destaque | `text-xl`/`text-2xl` `tabular-nums` | 600 |

Caixa alta fica restrita a siglas. Nada abaixo de 12px, exceto contadores em
pílulas (11px).

### Cor e estado
- Marca (`n-brand`) só em ação primária, seleção atual e foco.
- Status usa as cores semânticas (teal = sucesso/recebido, ruby = erro/atraso,
  amber = atenção). Nunca roxo/índigo para “IA”.
- Ícones de navegação e de cartão em `slate-11`, monocromáticos. Quadradinhos
  coloridos atrás de ícone só quando a cor carrega um status.
- Estados obrigatórios em todo controle: repouso, hover (`bg-n-alpha-1/2`),
  foco visível (anel de 2px na marca), ativo, desabilitado (50%),
  carregando (o próprio botão mostra o spinner; listas usam esqueleto) e erro
  (texto `ruby-11` junto do campo, nunca só um toast).

### Elevação
Plano por padrão. Sombra só em camadas que flutuam (menus, popovers, diálogos,
cartão sendo arrastado). Sem `backdrop-blur` fora de menus sobrepostos, sem
degradê decorativo, sem brilho colorido.

### Movimento
150–200ms, `ease-out`, só para mudança de estado (abrir, fechar, selecionar,
arrastar). Sem animação de entrada da página. `prefers-reduced-motion` troca
deslocamento por opacidade.

### Estados vazios
Ícone pequeno em `slate-10`, título em `text-base`, uma frase de como começar,
no máximo três linhas curtas de “como funciona” em lista simples e **uma** ação
(com filtro ativo, a ação é limpar os filtros). Sem ilustração, sem passos
numerados em cartões, sem emoji.

### Densidade
Use `RecordTable` nas listas tabulares de operação. Cabeçalhos de coluna
usam 12 px em caixa normal. O corpo usa 14 px, com linhas de pelo menos
40 px, divisores discretos e realce equivalente em hover e foco interno.
Os recuos das células são de 12 px no estreito e 16 px a partir de `sm`.
Linhas com metadados ou controles de toque ganham altura conforme o conteúdo.
Tabelas largas têm rolagem dentro da região nomeada e acessível por teclado.

O nome do registro faz a navegação por link quando há página de detalhe.
Ações secundárias existentes ficam na célula final, com nomes acessíveis
e confirmação para excluir. Use 32 px para os controles da linha e
44 px com ponteiro de toque. O rodapé de paginação quebra linha e mantém
a contagem e os botões visíveis.

Contatos e Empresas usam listas que acomodam identificação e propriedades
sem forçar a densidade tabular. Cartões do funil mantêm nome, valor e uma
linha de contexto. Painéis laterais permitem editar e consultar mantendo
o registro em foco.

### Valores e estados

Apresente valores monetários completos em português brasileiro, com
alinhamento ao fim da célula e números tabulares. O resumo financeiro
empilha receitas, despesas e saldo abaixo de `lg`, mostra os
desdobramentos e permite a quebra de texto quando a largura exige.
O sinal do saldo e o rótulo da situação complementam a cor. Nas linhas
estreitas do Financeiro, o vencimento aparece abaixo da descrição.

### Registros e atendimento

Na abertura de um registro, mantenha a identificação e o estado juntos
e permita que as ações quebrem linha. A ficha de Contatos mantém o
contexto e o histórico no painel existente. No atendimento, o
cabeçalho cresce com o conteúdo e usa apenas a altura necessária para
identificação, estado e ações. Preserve o espaço de mensagens e resposta.

### Listagens e detalhes comerciais

Use a mesma tabela e os mesmos controles de linha para Produtos, Categorias
e Fornecedores. A busca local de Categorias e Fornecedores mantém o título
e as ações fora da região rolável. Coloque o estado do registro e os valores
perto do título. Nos detalhes de Propostas e Pix, mantenha os vínculos com
contato e negociação na ficha, e deixe a consulta do link separada das
ações da venda. No Pix, agrupe QR Code, código copiável e situação; os dados
do recebedor e da cobrança completam a leitura.

Distinga carregamento, lista vazia, busca sem resultados e falha na consulta.
Em falhas recuperáveis, mantenha o erro visível na região da lista e ofereça
**Tentar novamente** com os filtros atuais. Quando a API negar acesso,
mostre a falta de permissão. O resultado de uma consulta substituída por
outra busca não pode atualizar a listagem.

### Formulários e ações destrutivas

- Um só estilo de campo: texto, seletor e busca com fundo `bg-n-alpha-black2`
  e contorno `outline-n-weak`; transição de 150ms.
- Erro aparece **depois** de a pessoa sair do campo ou tentar salvar
  (`useRevealErrors`), nunca num formulário recém-aberto. O botão Salvar não
  fica desabilitado sem explicação: ao clicar, os erros aparecem.
- Com uma única opção possível (ex.: uma conta financeira), ela já vem marcada.
- Excluir pede um segundo clique que **diz em palavras** o que faz
  (“Confirmar”), não só muda de cor (`ConfirmButton`).
- Ações de linha que aparecem no hover também aparecem no foco do teclado e
  ficam sempre visíveis em telas de toque.
- Botões só com ícone têm `aria-label` e `title`; o ícone corresponde à ação.

Na navegação móvel, o botão do menu informa seu nome e estado. A barra
lateral fechada fica fora da ordem de foco.

### Cor da marca

- `n-brand` para texto, contorno e foco; `n-brand-solid` para superfícies
  preenchidas com texto branco (botão primário). No tema escuro as duas
  diferem para manter 4,5:1 nos dois usos.

### Anti-padrões (a “cara de IA” que o EIXO evita)
- Degradês, brilho, vidro fosco e sombras grandes como enfeite.
- Ícone em quadradinho colorido em todo cartão; roxo/brilhinho (✨) para IA.
- Cartão dentro de cartão; grade de três passos numerados em estado vazio.
- Sobretítulo em caixa alta acima de cada título; badges que não mudam nada.
- Banner de configuração repetido em todas as telas.
- Emojis em textos da interface.

