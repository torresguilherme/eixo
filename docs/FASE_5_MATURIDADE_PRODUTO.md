# Fase 5 — maturidade do produto

Objetivo: preparar o EIXO para receber usuários reais, consolidando o que
já existe, sem reconstruir o CRM nem adicionar funcionalidades grandes.
Recortes: F5.1 primeiro acesso, F5.2 experiência operacional, F5.3
desempenho, F5.4 segurança e confiabilidade, F5.5 acessibilidade e
experiência móvel, F5.6 operação e documentação, F5.7 homologação da
beta.20. A beta.20 só será publicada com autorização.

## Estado

- **Produção:** 0.8.0-beta.20, revisão `a59d865967`, desde
  22/12/2026 às 23h43. Detalhes em
  [BETA_20_PUBLICACAO_CONTROLADA.md](BETA_20_PUBLICACAO_CONTROLADA.md).
  O Agente de IA continua pausado.
- **Fase 5:** encerrada. Relatório em
  [FASE_5_RELATORIO_FINAL.md](FASE_5_RELATORIO_FINAL.md).
- Branch `feat/maturidade-produto-f5`, worktree `tmp/fase5-worktree`,
  criada a partir do `main` publicado.
- Fora do escopo: P2 do agente, Meta, ERP, automação de marketing,
  disparos em massa, estoque avançado, objetos personalizados,
  plataforma no-code e novos provedores financeiros.

## Pendências herdadas, registradas na publicação da beta.19

- CI do `main`:
  - `MessageList.spec.js`, com cinco testes de links (já falhava na
    beta.18);
  - `Line::IncomingMessageService`, com sete exemplos;
  - extrator de PDF do Agente de IA, com um exemplo;
  - sete ofensas de RuboCop em arquivos do agente;
  - aviso do `bundle-audit` para `action_text-trix` (atualizar para
    2.1.20 ou superior).
- Vite: chunks acima de 500 kB, ainda sem medição de impacto.
- Validação em dispositivos físicos e com leitores de tela ainda não
  realizada.

Situação em 22/12/2026, noite: as cinco pendências da CI estão
resolvidas na branch (`e61dd7190b`, `2c44692db6`, `cb95804c6d`,
`188cf72a0d`, `beefd66a20`). Ainda falta confirmar no CI remoto, que só
roda depois de um push autorizado.

## Laboratório

O laboratório usa `eixo-f2-pg`, `eixo-f2-redis`, `eixo-f42-dev` e
`eixo-f42-loopback-http`, com o clone fictício `eixo_f42_visual` em
`http://127.0.0.1:31634`. A árvore da F5 é exportada para
`/candidate-f5` no contêiner, com `node_modules` ligado a `/build`, e o
bundle vai para `public/vite-f5`. O servidor guarda o PID em
`/tmp/f5-browser.pid`. Para trocar o bundle: copiar os arquivos
alterados, rodar `pnpm exec vite build --mode production` com
`VITE_RUBY_PUBLIC_OUTPUT_DIR=vite-f5` e reiniciar o servidor com as
variáveis da seção "Homologação local concluída" da Fase 4, trocando o
diretório e a saída.

Vitest e ESLint rodam no contêiner sem rede `eixo-b19-static`
(`/candidate` em LF, com o volume `p13-node_modules`). Depois de uma
hora ele para sozinho, e `docker start` o reabre. No worktree, o
`node_modules` é uma junction para o da Fase 4, o que permite rodar os
hooks.

Primeiro acesso: `tmp/f51-first-access-fixture.rb` cria uma conta pelo
`AccountBuilder`, como no cadastro, e `tmp/f51-walk.cjs` percorre o
onboarding e as telas no Chromium. Variáveis: `F51_FLOW=1` conclui o
onboarding, `F51_PAGES` lista as rotas e `F51_WAIT` define a espera. O
`NODE_PATH` aponta para `../fase4-worktree/tests/playwright/node_modules`.

## F5.1 — primeiro acesso, unidade 1

O percurso com uma conta recém-criada mostrou:

1. **Título ilegível.** O título do guia "Primeiros passos" aparecia
   escuro sobre o cartão azul-marinho, porque o estilo global de `h1`
   anulava o `text-white` herdado.
2. **Guia voltado ao atendimento.** Eram essenciais o Perfil (concluído
   só com site cadastrado), o Canal, a Equipe (concluída só com mais de
   um usuário) e o Funil. Quem trabalha sozinho e ainda não conectou
   canal recebia lembretes de passos desnecessários para vender. A seção
   comercial vinha por último e não havia passo de cobrança.
3. **Canal repetido.** A página inicial pedia "Conectar canal" em três
   blocos. Um deles, "O que precisa da sua atenção", contrariava a regra
   do próprio código de não repetir o que outro bloco já mostra.
4. **Defeito anterior do guia.** "Pular por enquanto" e "Já fiz isso"
   avançavam dois passos quando o passo exibido era o padrão.

Correções:

- O título do guia recebeu cor explícita e o brilho decorativo saiu,
  conforme o DESIGN.md.
- A ordem do guia agora é Espaço de trabalho, Para o seu negócio e
  Atendimento. Os essenciais passam a ser Perfil, Funil e o novo
  **Recebimento por Pix**, que leva à tela de Pix e é detectado pelo
  recebedor configurado. Canal e Equipe continuam como recomendados.
- O Perfil é concluído quando o onboarding termina, porque o formulário
  já confirma empresa, idioma e fuso. O site continua opcional.
- O guia abre no primeiro passo essencial pendente e fixa o passo
  exibido antes de mudar o estado dele.
- O aviso de canal repetido saiu da página inicial. A chave
  `HOME.INSIGHTS.NO_INBOX` foi removida de `en` e `pt_BR`.
- O texto do onboarding passou a ser "Funil de vendas, Pix, canais e
  equipe, no seu ritmo".

Validação:

- **Vitest:** 26 testes aprovados no guia e na página inicial, com
  novos casos para a ordem, os essenciais, o perfil sem site e a
  detecção do Pix.
- **ESLint:** zero erros. Fica um aviso existente de chave dinâmica.
- **Build:** o bundle `vite-f5` foi compilado.
- **Chromium:** com contas novas, em 1440 px claro e 390 px escuro, o
  Perfil aparece concluído (1 de 14), o guia abre no Funil, pular o
  Funil leva ao Pix e a página inicial sugere Funil e Pix, sem o aviso
  repetido. Não houve erros de console. Evidências em `tmp/f51-walk`
  (antes), `tmp/f51-after` e `tmp/f51-final-*` (depois).

## Triagem de segurança (22/12/2026, commit `beefd66a20`)

Alertas abertos no Dependabot: 37 (3 críticos, 18 altos). O
`bundle-audit` do CI listou cinco gems.

| Dependência | Instalada | Corrigida | Onde | Exposição em produção | Decisão |
|---|---|---|---|---|---|
| vite (crítico, GHSA-p4f5-76q4-ffq7) | 6.4.5 (override) | 6.4.6 | build do frontend | Nenhuma: a imagem serve o bundle compilado e não executa o servidor de desenvolvimento. Risco para quem roda `vite dev` exposto na rede. | Atualizado para 6.4.6. O build de produção passou. |
| cross-spawn (crítico e altos) | 7.0.6 | 7.1.1 | só testes Playwright | Nenhuma (só Windows, ambiente de teste) | Override em `tests/playwright` |
| fast-uri, js-yaml, brace-expansion (altos) | 3.1.0, 4.1.1, 1.1.14/5.0.5 | 3.1.7, 4.3.2, 1.1.16/5.0.7 | só testes Playwright | Nenhuma | Overrides em `tests/playwright` |
| papaparse (alto) | 5.7.0 | 5.7.1 | runtime do navegador (importação CSV) | Baixa: travamento só no navegador de quem importa um CSV hostil | Atualizado |
| rubyzip (alto, bomba zip) | 3.7.1 | 3.9.0 | base de conhecimento do agente (DOCX e XLSX) | Média: um administrador envia o arquivo; o agente está pausado, mas o upload continua disponível | Atualizado; o `Gemfile.lock` mudou só nas três gems |
| action_text-trix (alto e médios, XSS) | 2.1.19 | 2.1.21 | dependência do Rails | Baixa: o EIXO não usa ActionText nem `has_rich_text` | Atualizado |
| omniauth (médio, DoS) | 2.4.1 | 2.4.3 | login com Google | Baixa | Atualizado |
| jwt (baixo) | 2.10.3 | 3.3.1 | várias gems | Baixa | **Não atualizado**: googleauth, signet e twilio-ruby exigem jwt < 3 |
| rack-mini-profiler | 4.0.1 | 5.0.2 | só no grupo development | Nenhuma | Fica para a revisão de desenvolvimento |

Não havia vulnerabilidade crítica explorável em produção, então **não
é preciso hotfix**. As correções entram na candidata beta.20.
Validação:

- `pnpm install --frozen-lockfile` e build de produção com vite 6.4.6,
  no contêiner isolado `eixo-f5-deps`;
- RSpec da base de conhecimento, autenticação e requests com as gems
  novas: 309 exemplos, 300 aprovados e 9 falhas em
  `search_indexing_spec`. As falhas acontecem porque o laboratório não
  tem o manifesto Vite de teste (`ViteRuby::MissingEntrypointError`) e
  não têm relação com as gems. Ainda precisa rodar no CI.

## F5.1 — unidades 2 e 3 (commits `2a25e5d6fc`, `27bd0eb5ba`, `a04cb9d01a`)

Página inicial de conta nova:

- Enquanto não há conversas, tarefas nem negociações e o guia está
  ativo, a ordem é: guia, funil, tarefas e conversas. Os quatro
  indicadores zerados de atendimento saem. Qualquer atividade traz de
  volta o layout de operação.
- A ordem do DOM acompanha a ordem visual (teclado e leitores de tela).
- O cartão de canais vazio não repete o pedido de conectar canal.
- O cabeçalho do cartão de configuração quebra linha no celular (antes
  o título ficava com uma palavra por linha em 390 px).
- O esqueleto de carregamento permanece até os funis carregarem. Antes,
  por alguns segundos, a página dizia "Seu funil ainda não foi criado"
  logo depois de a pessoa criar o funil.
- O subtítulo não mostra mais "acontecendo na agora" enquanto o nome
  da conta carrega.

Guia de primeiros passos:

- Passos de módulos desativados na conta, identificados pelo
  `featureFlag` da rota, ficam de fora.
- O Pix aparece apenas para contas `pt_BR` e continua como passo
  essencial, mas não bloqueia nada. Decisão: Pix é o meio de cobrança
  do produto no Brasil; em outros países o passo não faz sentido.

Primeira negociação:

- O funil por modelo funciona com um clique. "Prestação de serviços"
  serve bem a autônomos.
- O formulário não mostra mais "nome obrigatório" antes de a pessoa
  digitar. O erro aparece ao sair do campo ou ao tentar salvar, e o
  botão Salvar fica habilitado para explicar o que falta.
- O responsável já vem preenchido com quem cria a negociação.
- Contato e Empresa oferecem "Criar “nome”" quando a busca não
  encontra nada. O Salvar espera a criação terminar (achado no teste:
  salvar durante a criação gravava a negociação sem contato).

Testes: Vitest do CRM com 111 testes (21 arquivos), da página inicial
e do guia com 28 testes, e ESLint sem erros. No Chromium, a conta 25 do
`eixo_f42_visual` criou o funil por modelo e a negociação "Banheiro
suíte — Rafael Teixeira", com contato criado no formulário e vínculo
conferido no banco. Evidências em `tmp/f51-u2b-*`, `tmp/f51-u2c`,
`tmp/f5-j1` a `tmp/f5-j7b`.

Achados registrados para depois:

- P3: no quadro do funil, os nomes das etapas aparecem cortados em
  1440 px ("Pedido de o…"), mesmo com espaço sobrando à direita.
- P3: o campo Origem aparece vazio, sem placeholder.
- F5.3: no laboratório, `POST /contacts` levou cerca de 10 s e
  `POST /pipelines` cerca de 5 s. Medir no modo produção antes de
  concluir algo.
- Terminologia: "Salesbot" é o nome do recurso (`docs/PRODUTO.md`) e
  fica como nome próprio no glossário.

## F5.1 — jornada do autônomo até o Pix pago (commit `374e746c3e`)

Conta 25 (Ateliê, uma pessoa, sem canal), conduzida só pela interface,
exceto o webhook assinado, que simula a automação do banco.

| # | Etapa | Resultado | Achado ou correção |
|---|---|---|---|
| 1 | Funil por modelo "Prestação de serviços" | Aprovada | Um clique, com indicador de carregamento |
| 2 | Negociação com contato novo | Aprovada após correção | Criar contato no próprio campo; Salvar espera a criação |
| 3 | Prévia da negociação → Nova proposta | Aprovada após correção | A seção comercial vinha recolhida e escondia a ação |
| 4 | Proposta com 2 itens e 5% de desconto | Aprovada | Título agora vem da negociação; total R$ 8.740,00 conferido |
| 5 | Página pública e aceite | Aprovada após correção | Quantidade "1.0" → "1"; botões nas cores da marca |
| 6 | Aceite → etapa | Aprovada | A negociação vai para "Acompanhamento" e continua aberta |
| 7 | Pix sem configuração prévia | Aprovada | O recebedor é informado no próprio formulário e fica salvo |
| 8 | Entrada de 50% editada e marcada como paga | Aprovada com ressalva | Marcar como Pago no seletor não pede confirmação (P2, pendente) |
| 9 | Cobrança do saldo | Aprovada | O valor sugerido é o saldo (R$ 4.370,00) |
| 10 | Webhook assinado enviado duas vezes | Aprovada | HTTP 200 nas duas vezes, sem duplicar o recebimento |
| 11 | Quitação → negociação | Aprovada | "Ganha" só com a quitação; o parcial manteve aberta (regra do `FollowMoneyService`) |
| 12 | Financeiro | Aprovada após correção | Os Pix pagos antes de existir conta ficam "aguardando conciliação" (regra da Fase 2). O bloco agora explica o motivo e o estado vazio não promete lançamento automático. "Registrar recebimento" lança na conta Caixa |
| 13 | Limite de sessões (achado lateral) | Aprovada após correção | Data em inglês e "Chrome on Windows" → pt-BR; layout no celular |

Pendentes desta jornada:

- Corrigido em `b6f6e204a1`: marcar como Paga pede confirmação, com o
  valor e o efeito. Cancelar devolve o seletor para a situação real.
  Verificado no laboratório na cobrança 58 da conta 25 (fictícia).
- Corrigido em `b6f6e204a1` (achado novo): uma nova cobrança aberta pela
  lista de Pix vinha com a chave, o nome e a cidade vazios, mesmo com um
  recebedor salvo, e oferecia salvá-lo outra vez. Agora vem preenchida.
- P2: a página da proposta não mostra quanto já foi recebido nem o
  saldo. A aba "Propostas e pagamentos" da negociação mostra.
- Decisão de produto: o valor da negociação (R$ 9.200,00) não acompanha
  o total da proposta aceita (R$ 8.740,00). A regra não foi alterada.
- Decisão de produto, não alterada: a conta Caixa é criada quando o
  Financeiro é aberto pela primeira vez. Uma tentativa de criá-la no
  primeiro Pix quebrou sete testes da regra da Fase 2 e foi revertida.
- P3: "Identificador da transação" é um termo técnico no formulário do Pix.
- P3: a tela de login diz "CRM com pipelines" (glossário: funil).
- P3: "Voltar" centralizado abaixo do cabeçalho na proposta e no Pix, e
  situação repetida (seletor e selo).

## F5.1 — Casa Ipê Interiores: equipe e permissões

Conta 26 do laboratório, fictícia. A fixture `tmp/f5-casa-ipe-fixture.rb`
cria só pessoas e clientes, e `tmp/f5-casa-ipe-deals.rb` as negociações.
Equipe, funil e visibilidade foram configurados pela interface.

O EIXO tem dois papéis, administrador e agente. Mapeamento usado:
Helena (dona) e Marcos (gerente comercial) são administradores; Bianca
e Diego (vendedores), Júlia (atendente) e Rita (financeiro) são
agentes. Limitação do produto: quem só lança no Financeiro precisa ser
administrador e passa a ver tudo. Fica registrado, não foi criado papel
novo (fora do escopo).

| # | Etapa | Perfil | Resultado | Achado ou correção |
|---|---|---|---|---|
| 1 | Primeiro acesso e guia | Admin | Aprovada | A etapa "Equipe" já vem marcada (6 pessoas) |
| 2 | Encontrar onde montar a equipe | Admin | Aprovada após correção | O guia dizia "Equipes" e o menu dizia "Times" (glossário, `29b9f7a818`) |
| 3 | Criar a equipe Vendas | Admin | Aprovada após correção | "Nome do Time" sem rótulo ligado; botões só com ícone e sem nome; textos errados ("Agente excluído com sucesso" ao excluir equipe, "Sua caixa de entrada está pronta!") |
| 4 | Escolher os membros | Admin | Aprovada após correção | Checkboxes sem nome; clicar no nome não marcava |
| 5 | Funil pelo modelo "Vendas consultivas" | Admin | Aprovada | O seletor da Visão geral ficava vazio enquanto carregava (corrigido) |
| 6 | "Quem vê cada negociação" → "Cada agente vê as suas" | Admin | Aprovada com ressalva | Fica no fim de "Ajustes do funil"; o interruptor "Conversa nova vira negociação" era anunciado como "Alternar botão" (corrigido) |
| 7 | Funil, lista e Início da vendedora | Agente | Aprovada | Vê 3 de 6: as dela e a sem responsável (R$ 99.700,00) |
| 8 | API de negociação de outro vendedor | Agente | Aprovada | 404 nas negociações 63 e 64 |
| 9 | Relatório de vendas do CRM | Agente | Aprovada após correção (P1) | Mostrava o valor em aberto de cada colega; agora segue a visibilidade (`d8138f12b5`) |
| 10 | Busca global | Agente | Aprovada com ressalva | Não vaza, mas também não procura negociações (P3) |
| 11 | Financeiro e Pix vazios | Agente (financeiro) | Aprovada após correção | Pediam ações exclusivas de administrador (`1165fbeba2`) |
| 12 | Início sem canal | Agente | Aprovada após correção | Pedia para conectar canais (`44adf9249c`) |
| 13 | Console | Agente | Aprovada após correção | 401 em `/ai_agents` em todo Início (`7596c5a22d`) |

Pendências registradas:

- P3: nomes de equipe gravados em minúsculas ("vendas"); a lista
  capitaliza, mas o título "Agentes da equipe vendas" não. É regra do
  modelo `Team`, não foi alterada.
- P3: etapas numeradas "#0 · 10%" nos ajustes do funil.
- P3: os itens do menu em pt-BR usam iniciais maiúsculas ("Caixas de
  Entrada", "Atributos Personalizados", "Respostas Prontas"), e o último
  aparece cortado.
- P2: 45 menções a "Chatwoot" nos textos pt-BR. É preciso conferir quais
  aparecem na tela; o texto de integrações e a ajuda do Slack já dizem
  EIXO.
- P3: "Catálogo & estoque" no guia.

## F5.3 — Desempenho no laboratório

Medido pelo navegador: tempo de cada chamada à API ao abrir o Início, o
funil e o Financeiro com a conta da Casa Ipê.

| Medição | Resultado |
|---|---|
| Navegador, abrindo o Início (cerca de 30 chamadas) | 1 a 7 s por chamada; `cache_keys` 7 vezes, até 7,3 s |
| Uma chamada por vez, dentro do contêiner (curl) | 28 a 35 ms; `deals?page=1` 95 ms |
| Uma chamada por vez, pelo proxy do laboratório | 34 a 52 ms |
| 30 chamadas simultâneas, dentro do contêiner | mín. 1,3 s, mediana 4,5 s, máx. 8,6 s |

Conclusão: a lentidão é do ambiente. O servidor roda em modo
development (recarga de código, Bullet, Tidewave, 5 threads), e as
consultas respondem em dezenas de milissegundos. Não houve consulta lenta
nem N+1 grave nas telas medidas; o Bullet só apontou um `includes`
desnecessário na lista de Pix. Observação de produto (P3): o cliente com
cache herdado consulta `cache_keys` uma vez por modelo; não foi alterado.
Um número de produção exige medir em modo production, o que não foi
feito.

## F5.G — Acessibilidade e responsividade (axe-core 4, WCAG 2 A/AA)

Varredura com `tmp/f5-steps/50-auditoria.cjs` em 12 telas (Início,
guia, CRM: visão geral, funil, negociações e ajustes; propostas, Pix,
Financeiro, contatos, equipes, agentes), como administradora da Casa
Ipê. Nenhuma tela tem rolagem lateral a 390 px.

| Rodada | Violações |
|---|---|
| 390 px, claro, antes | `html-has-lang` e `meta-viewport` nas 12 telas; `color-contrast` em 8; `role-img-alt` em 3; `button-name` em 2 (11 botões) |
| 390 px, claro, depois | só `color-contrast` das iniciais dos avatares, em contatos e agentes (cor gerada por nome) |
| 1440 px, escuro, antes | `button-name` (nova conversa) e `color-contrast` (busca da barra lateral) nas 12 telas |
| 1440 px, escuro, depois | iniciais dos avatares (contatos) e um texto secundário nos ajustes do funil |

Correções: `924ccc080c`, `f551d5a951`, `5498f05352`. Isto não é uma
declaração de conformidade WCAG. Não houve teste com leitor de tela nem
em aparelho físico.

## Matriz de cobertura (final, revisão `5ec12f64f3`)

Perfis: **Adm** (administrador), **Vend** (vendedor, agente), **Atd**
(atendente, agente), **Fin** (financeiro). Contas fictícias: 25 (Ateliê,
uma pessoa), 26 (Casa Ipê, seis pessoas) e 1 e 10 (Fase 2 e Fase 4). As
evidências ficam em `tmp/f5-*`, que o git ignora.

| Módulo | Cenário executado | Perfil | Observado | Evidência | Problemas e correções | Estado |
|---|---|---|---|---|---|---|
| Cadastro e autenticação | cadastro, login, limite de sessões | Adm | conta criada; sessões encerradas pela tela | `tmp/f51-*`, specs de auth | data do limite em inglês (corrigido) | Aprovada |
| Primeiro acesso e onboarding | conta nova até o guia | Adm | guia leva ao funil, à proposta e ao Pix | `tmp/f51-*` | guia levava a canais (corrigido) | Aprovada |
| Início | 1440 e 390 px, por papel | Adm, Vend, Fin | sem pedidos de administrador ao agente | `tmp/f5-ipe-*` | 401 e telas vazias (corrigidos) | Aprovada |
| Atendimento (conversas) | conversa fictícia de API → negociação pelo painel | Adm | painel da conversa cria a negociação; "Memória do agente" em inglês | `tmp/f5-j55` | 242 textos de interface sem pt-BR (`7266c4717b`) | Aprovada com ressalva: canais reais não testados |
| Contatos | lista, ficha, campos, etiquetas em massa | Adm, Atd | E2E 9/9 | `crm-saved-views.spec.ts` | plural da paginação (`b00a7660c8`) | Aprovada |
| Empresas | criar pela interface, ficha, editor de campos | Adm, Atd | POST 200, ficha abre | `tmp/f5-j57`, `tmp/f5-j58` | data em inglês (`abb6ad6e77`), campos sem rótulo (`93730954e3`), contraste do "Desconhecido" (`5ec12f64f3`) | Aprovada |
| Negociações e funil | criar, mover, visibilidade, edição em massa, concorrência | Adm, Vend | E2E 9/9 e jornada 1/1 | `tmp/f5-j56`, E2E | relatório vazava totais (P1, `d8138f12b5`); cabeçalho em caixa alta (`c99b55a65c`) | Aprovada |
| Propostas e aceite | criar, página pública, aceite, saldo | Adm | aceite não muda pagamento | jornada F2, `tmp/f5-j53` | saldo recebido ausente (`4397d26cb3`) | Aprovada |
| Pix | cobrança, parcial, restante, webhook repetido | Adm | sem duplicar recebimento | jornada F2 (2 Pix), specs Pix 47/0 | tradução do erro de saldo (`954c2a46e2`) | Aprovada (banco real não testado) |
| Financeiro | lançamento do Pix, conciliação, estado vazio | Adm, Fin | lançamento aparece; agente vê estado próprio | jornada F2, `tmp/f5-ipe-*` | financeiro precisa ser administrador (limitação) | Aprovada com ressalva |
| Produtos, categorias, fornecedores | abertura e estado vazio | Atd | telas em pt-BR, sem erro | `tmp/f5-j56` | — | Parcial: sem cadastro com dados nesta fase |
| Agenda e Consultas | abertura e estado vazio | Atd, Adm | telas em pt-BR | `tmp/f5-j56` | "situação" (`ce902a3f53`) | Parcial: sem eventos |
| Busca global | busca por empresa e contato | Vend | não vaza; não acha negociações | Fase 4 + `tmp/f5-ipe-*` | — | Aprovada com ressalva (P3) |
| Visualizações salvas, campos, colunas, edição rápida, ações em massa, atalhos | 9 cenários E2E (persistência, compartilhamento, isolamento entre contas, concorrência) | Adm, Vend | 9/9 na revisão atual | `crm-saved-views.spec.ts` contra o laboratório | — | Aprovada |
| Relatórios | Visão geral, seletor de período, mapa de calor | Adm | datas e dias em inglês | `tmp/f5-j58` | `db65f50f6d`, `1c02a05526`; resumo do gráfico em inglês na biblioteca (P3) | Aprovada com ressalva |
| Agente de IA | criar rascunho fictício, abas, sem ativar nem provedor | Adm | rascunho desligado; textos em pt-BR | `tmp/f5-j59b`, `tmp/f5-j61`, `tmp/f5-j62` | 236 textos (`7266c4717b`), plurais e interruptores (`6e266cf336`) | Aprovada no laboratório; resposta real não testada |
| Configurações, equipes e agentes | criar equipe, membros, funil | Adm | ok | `tmp/f5-ipe-*` | termos e rótulos (`29b9f7a818`) | Aprovada |
| Páginas públicas | proposta, aceite, Pix, portais | anônimo | 211/0 com assets reais | `spec/controllers/public` | causa era o ambiente | Aprovada |
| Central de Ajuda | abertura e estado vazio | Adm | pt-BR | `tmp/f5-*` | "Visualização 12 de 12" (`b00a7660c8`) | Parcial: sem portal com artigos |
| Conversa adiada | horário de reabertura | — | coberto por teste unitário | `snoozeHelpers.spec.js` | "9.00am" (`c3bf6b35d9`) | Aprovada (sem tela) |

## Glossário (pt-BR)

| Termo no EIXO | Evitar | Observação |
|---|---|---|
| Equipe | Time | Grupo de agentes (`Team`) |
| Agente | Atendente, operador | Papel de quem não é administrador |
| Administrador | Admin | |
| Funil (de vendas) | Pipeline | "Ajustes do funil" |
| Etapa | Estágio, stage | |
| Negociação | Deal, oportunidade | |
| Responsável | Dono, assignee | |
| Proposta | Orçamento (na interface) | Nos modelos, "orçamento" é o nome da etapa |
| Cobrança Pix | Charge | |
| Conciliação / registrar recebimento | Reconciliar | Pix pago → lançamento no Financeiro |
| Lançamento | Transação | Financeiro |
| Caixa de entrada | Inbox | Canal conectado |
| Salesbot | | Nome de produto, mantido |

## Ferramentas de exploração

- `tmp/f5-web.sh` (no contêiner, em `/tmp/f5-web.sh`) recompila o
  `vite-f5` e reinicia o servidor da porta 31634. Use `--no-build` para
  só reiniciar. O ambiente vem de `/tmp/f5.env`, copiado do processo
  original e sem segredos no repositório.
- `tmp/f5-explore.cjs <fixture.json> <passos.cjs> <saída> [largura]
  [tema]` faz login pela interface e executa um módulo de passos com
  `shot()`, que salva a captura e imprime o texto da tela. Também
  registra erros de console e respostas HTTP com status 400 ou mais. Os
  passos ficam em `tmp/f5-steps/`.
- `tmp/f5-lint.sh [caminhos do vitest]`: ESLint com `--fix` e Vitest no
  `eixo-b19-static`. Reabre o contêiner se ele tiver parado e só copia de
  volta leituras não vazias. Não use laços manuais de `docker exec cat`:
  com o contêiner parado, um deles esvaziou 14 arquivos (recuperados).
- `tmp/f5-pix-webhook.rb <id da cobrança>` (rodar com `rails runner` no
  contêiner, a partir de `/tmp/f5-pix-webhook.rb`) envia duas vezes o
  webhook assinado.
- O explorador sai da conta ao final. Se o limite de sessões for
  atingido, ele usa "Encerrar todas as sessões" na própria tela.
- Fixture da conta 25 (Ateliê, autônomo): `tmp/f5-fx-b.json`. Uma conta
  nova sai de `/tmp/f51.rb` (veja a seção Laboratório).

## Rodada de 22/12/2026 (tarde)

- A11y: `f551d5a951` (slate-10, barra lateral, contatos) e `5498f05352`
  (guia e botões faded no escuro). O axe a 1440 px no tema escuro deixou
  só as iniciais dos avatares e um texto dos ajustes do funil.
- PT-BR: Agenda e Consultas dizem "situação" (`ce902a3f53`); "Central de
  Ajuda" unificado (`69653d47ff`); menu em caixa de frase (`da9f4fb73a`);
  txid e segredo do webhook explicados (`e663e4375b`).
- Proposta mostra "Recebido por Pix" e "Falta receber"; o menu do celular
  fecha ao navegar (`4397d26cb3`). Verificado a 390 px na conta 25.
- CI: `MessageList.spec.js` corrigido (`e61dd7190b`). O Vitest completo
  passa: 699 arquivos e 6179 testes.
- RSpec no laboratório:
  - CRM, Pix, Financeiro, propostas e views: 326 exemplos, 0 falhas;
  - agente de IA, com provedores simulados: 330 exemplos, 0 falhas;
  - RuboCop limpo nos arquivos alterados;
  - páginas públicas (portais e Pix): 116 falhas, todas por falta do
    manifesto Vite de teste no laboratório. Precisam rodar no CI.
- `Line::IncomingMessageService` (7 falhas): no laboratório, a causa é
  sujeira no banco de teste. Há 4 contatos órfãos (ids 610–613), criados
  às 17:24 por uma execução sem transação. Não foi limpo. Ainda é preciso
  confirmar no CI se a falha herdada tem a mesma causa.

## Encerramento — pendências técnicas (22/12/2026, noite)

Rodada a partir de `1017b9b4e1`.

- **Line (7 falhas na CI):** a causa foi confirmada no log da CI do
  `main` (`got: "Contact 561"`, em banco novo). `ExecutionEvidence` roda
  fora da transação e apagava só a conta: contatos, conversas e caixas
  usam `destroy_async`, o job nunca rodava e sobravam 4 contatos. O Line,
  que conta `Contact.all`, falhava quando rodava depois no mesmo
  processo. Correção na origem (`2c44692db6`), sem tocar no spec do Line.
  O mesmo tratamento foi aplicado a `conversation_data_exports` e
  `event_sync_concurrency`. Verificado com o banco `eixo_f42_spec`
  recriado e uma contagem de todas as tabelas depois de cada spec: sobra
  só um `active_storage_blob` (remoção assíncrona por desenho).
- **Extrator de PDF (1 falha na CI):** `spec/assets/sample.pdf` foi
  gravado como texto (autocrlf) e o blob perdeu 198 bytes; na CI (Linux)
  o xref apontava para o lugar errado (`MalformedPDFError`). Agora
  `*.pdf` é binário e o arquivo volta aos 3.028 bytes originais
  (`cb95804c6d`). O blob antigo reproduz a falha no laboratório e o novo
  passa. O extrator não mudou: continua recusando PDF corrompido,
  criptografado ou digitalizado, com limites de páginas e caracteres.
- **RuboCop (7 ofensas):** zeradas em `188cf72a0d`, só estilo.
- **Páginas públicas (116 falhas):** a causa era o laboratório, não o
  código. O contêiner herdava `VITE_RUBY_MODE=production` e
  `VITE_RUBY_PUBLIC_OUTPUT_DIR=vite-f3` de outra fase. Sem essas
  variáveis, `pnpm exec vite build --mode test` gera `public/vite-test`,
  como o `autoBuild` da CI faz. Resultado: `spec/controllers/public`, 211
  exemplos, 0 falhas, com assets reais e sem mocks (Pix público, prévia e
  aceite de proposta, portais).
- **E2E "secretary flow" (falhava no `main` desde a beta.19):**
  - o seletor encontrava primeiro o rótulo oculto da seleção em massa;
  - a proposta de teste não tinha itens nem moeda, e a regra de saldo
    recusava o Pix, com razão;
  - ao rodar contra o laboratório apareceu um defeito real: a API dizia
    "Translation missing: pt_BR.pix.proposal_balance". Havia 22 chaves
    de backend sem pt-BR (Pix, visualizações salvas, edição em massa,
    campos personalizados, catálogo e agente de IA), todas traduzidas.
  - Commit `954c2a46e2`. Telas 7/7 e API 1/1 contra a conta fictícia 26.
- **Acessibilidade (`400832c32e`):**
  - iniciais dos avatares;
  - selos teal e amber (Aceita, Paga, Pendente);
  - botões azuis outline, ghost e link no escuro;
  - "Padrão" nos ajustes do funil;
  - o funil passou a ser selecionável pelo teclado.
  - axe-core com 0 violações nas 12 telas, nas quatro combinações (390 e
    1440 px, claro e escuro).
- **P3 de API, não alterado:** uma proposta criada pela API sem moeda
  fica com `currency` vazio, e o Pix a recusa ("em reais"). A interface
  sempre envia BRL.

## Encerramento — homologação (22/12/2026, noite)

Rodada de `bb553ad024` a `5ec12f64f3`. Revisão homologada: `5ec12f64f3`.

**Correções:**

- PT-BR:
  - 242 chaves de interface sem tradução (`7266c4717b`);
  - plurais (`b00a7660c8`, `6e266cf336`);
  - datas em `dateFormat` (`abb6ad6e77`), no seletor de período
    (`db65f50f6d`), na conversa adiada (`c3bf6b35d9`) e no mapa de
    calor (`1c02a05526`).
- Acessibilidade:
  - rótulos do formulário de empresa (`93730954e3`);
  - interruptores da central de IA com nome (`6e266cf336`);
  - contraste dos fatos vazios da empresa (`5ec12f64f3`).
- Visual: cabeçalho da lista de negociações (`c99b55a65c`).
- Documentação self-hosted: procedimento para voltar à versão anterior
  e README (`b8073a4da6`).
- Testes: `Current` vazava entre exemplos (`6415ff2095`). Causa
  confirmada: o `account_builder_spec` deixava `Current.account` com uma
  conta desfeita no rollback, que ia parar no e-mail de confirmação do
  `agent_builder_spec`. Em produção, o `ApplicationController` já faz
  `Current.reset`.

**Homologação na revisão `5ec12f64f3`:**

| Verificação | Resultado | Classificação |
|---|---|---|
| RSpec completo (árvore LF, banco recriado) | 10.483 exemplos, 10 falhas, 147 pendentes | 10 falhas de ambiente: 8 do `WebsiteBrandingService` (o laboratório não tem DNS, e o SafeFetch resolve antes do stub) e 2 do instalador Linux (sem `bash` no Alpine). As três passam na CI do `main`. Os pendentes são MFA e criptografia sem chaves no ambiente |
| Primeira rodada com a cópia CRLF | 13 falhas | `schedule_spec` e ordenação de contatos vinham do CRLF da cópia e somem na árvore LF |
| RuboCop completo | 3.340 arquivos, 15 ofensas | herdadas, em 9 migrações e 1 spec que a branch não alterou; a CI só confere arquivos alterados; migrações não foram tocadas |
| Vitest completo | 699 arquivos, 6.183 testes, 0 falhas | aprovado |
| ESLint completo | 0 erros, 724 avisos (o mesmo número da CI do `main`) | aprovado |
| Build de produção do frontend | aprovado em 1 min 59 s (`eixo-f5-deps`, lockfile congelado) | aprovado |
| E2E contra o laboratório | telas 7/7, API 1/1, produtividade 9/9, jornada comercial 1/1 | aprovado |
| axe-core, 12 telas | 0 violações em 390 e 1440 px, claro e escuro; mais as 6 telas desta rodada nos dois temas | aprovado (não é declaração WCAG) |
| Leitor de tela, aparelho físico | não executado | sem recurso nesta sessão |
| CI remoto | não executado | depende de push autorizado |

**Segurança (seção 4):** os 21 alertas críticos e altos do Dependabot
continuam abertos no GitHub porque ele avalia o `main`. Na branch, todos
estão nas versões corrigidas: vite 6.4.6 (dois críticos e o alto do
launch-editor), papaparse 5.7.1, cross-spawn 7.1.1, fast-uri 3.1.7,
js-yaml 4.3.2, brace-expansion 1.1.16 e 5.0.7. As gems também:
rubyzip 3.9.0, action_text-trix 2.1.21 e omniauth 2.4.3. A exposição
de cada um está na triagem acima.

**Pendências P3 novas, sem correção:**

- O resumo "N rows across M columns." do mapa de calor está fixo na
  biblioteca `@chatwoot/viz`, sem opção de tradução.
- "Todas As Equipes" aparece capitalizado pela classe `capitalize`, que
  existe porque os nomes de equipe ficam em minúsculas (regra já
  registrada).
- O detector do impeccable apontou 10 e 11 px no editor de automações.

## Encerramento definitivo — pendências da beta.20 (22/12/2026, madrugada)

Pedido: busca global de negociações, módulos vistos só vazios, mapa de
calor, desempenho em modo production, push, CI, merge, tag e publicação
controlada. Push, merge, tag e publicação foram autorizados nesse pedido,
condicionados aos critérios de segurança e qualidade.

### Busca global de negociações (`2464186a34`)

- Diagnóstico: a paleta Ctrl+K já buscava negociações desde
  `bd51e5f921` (título, contato, e-mail do contato e empresa, pelo
  endpoint `/deals?q=`, que já filtra por conta e por visibilidade). A
  falha estava na página "Ver todos os resultados", que só conhecia
  contatos, conversas, mensagens e artigos. Não foi regressão.
- Correção: aba e seção **Negociações** na página de busca, com o mesmo
  endpoint, cancelamento da consulta anterior (AbortController), valor,
  situação, contato e etapa. Também a concordância do estado vazio
  ("Nenhum resultado em negociações…") e "Messagem" → "Mensagens".
- Testado como a vendedora Bianca (agente, conta 26) no Chromium: a
  própria negociação aparece e abre com Enter; a negociação de um colega
  que ela não pode ver não aparece; a busca sem resultado mostra o estado
  vazio; a última consulta prevalece. Spec nova: negociação homônima de
  outra conta nunca aparece (`deals_controller_spec`, 41/0).

### Produtos, Agenda, Consultas e Central de Ajuda com dados (`90b13e9b50`)

Dados fictícios na conta 26, criados pela interface como administradora:
categoria "Madeira maciça F5", fornecedor "Serraria Fictícia F5",
produto "Painel ripado F5", evento "Medição na casa da Fernanda F5",
consulta da Fernanda com a profissional Bianca e o portal "Central Casa
Ipê F5" com uma categoria e um artigo publicado.

| Módulo | Fluxo exercitado | Defeitos encontrados e corrigidos |
|---|---|---|
| Produtos | criar, validar, buscar por SKU, busca vazia, filtro por categoria, editar, custo negativo, usar numa proposta (nome e preço vêm do catálogo, total R$ 1.990,00), excluir | formulário abria com erros em vermelho (o SidePanel tirava o foco do campo); "Price deve ser…"; exclusão sem rótulo de confirmação distinto |
| Agenda | criar, validar, término antes do início, editar situação, filtrar, excluir, 390 px | "Término must be after the start time"; "Negócio" em vez de "Negociação"; ações invisíveis em toque |
| Consultas | finalidade: agendar atendimentos com contato, profissional e situação; criar, buscar, editar situação, excluir, 390 px | mesmos padrões de validação e ações em toque |
| Central de Ajuda | criar portal, categoria e artigo, publicar, portal público, busca pública e global, 390 px | slug perdia letras acentuadas; portal nascia em inglês; "How can we help?", datas em inglês e data do autor no lugar da do artigo; "Published" e "Portuguese (Brazil)"; dois botões só com ícone sem nome |

axe (WCAG 2 A/AA) com dados: Agenda 0, Consultas 0, lista de artigos 0
após a correção. Sem rolagem horizontal da página em 390 px. Limitações:
Google Agenda (integração externa) e lembrete por e-mail não testados.

### Mapa de calor (`41507a51d7`)

O resumo para leitor de tela vem fixo da `@chatwoot/viz` 0.1.6, sem
opção de idioma. O parágrafo da biblioteca é escondido pela classe
pública `cw-viz-heatmap__description` e o componente tem resumo próprio
traduzido ("7 dias nas 24 horas."), conferido no navegador. Encontrada e
corrigida uma regressão desta fase: a data longa das linhas quebrava
sobre o dia da semana; agora "16 de dez".

### Desempenho com o build de produção (22/12/2026)

**Ambiente (local, não é capacidade da VPS):** contêiner `eixo-f42-dev`
no Docker Desktop do Windows, Rails 8.1 em `RAILS_ENV=production`
(Puma modo único, 5 threads), bundle `vite build --mode production`,
Postgres e Redis em contêineres vizinhos, Chromium headless 1440×900 no
mesmo computador, sem compressão (na VPS o Traefik comprime em br/gzip).
Conta fictícia "Volume F5 Móveis" (conta 27 do laboratório) criada por
`tmp/f5-volume-seed.rb`: 3.000 contatos, 300 empresas, 1.500
negociações (um funil de 7 etapas), 400 conversas com 2.400 mensagens,
300 propostas e 600 lançamentos. Mediana de 3 visitas com cache quente
do navegador; "utilizável" = até o primeiro dado real aparecer.
Roteiro: `tmp/f5-perf.cjs`; resultado bruto: `tmp/f5-perf-prod.json`.

| Tela | Utilizável (ms) | Requisições à API | Duplicadas | CLS | Erros |
|---|---|---|---|---|---|
| Login (primeira carga, sem cache) | 302 | — | — | — | 0 |
| Login → Início | 1.678 | 36 | ver abaixo | — | 0 |
| Início | 1.201 | 31 | `pipelines`, `labels`, `teams` 2x; `cache_keys` | 0,063 | 0 |
| Atendimento | 396 | 17 | `cache_keys` 3x | 0,068 | 0 |
| Contatos | 823 | 14 | `cache_keys` 3x | 0,048 | 0 |
| Negociações | 1.194 | 18 | `cache_keys` 3x | 0,130 | 0 |
| Funil (1.500 negociações) | 2.308 | 35 (20 páginas) | `cache_keys` 3x | 0,184 | 0 |
| Propostas | 706 | 14 | `cache_keys` 3x | 0,051 | 0 |
| Financeiro | 578 | 17 | `cache_keys` 3x | 0,051 | 0 |
| Busca global ("cozinha") | 1.183 | 19 | `cache_keys` 3x | 0,138 | 0 |

| Ação | Mediana (ms) |
|---|---|
| Ctrl+K: digitar e ver a negociação | 161 |
| Abrir negociação a partir da lista | 63 |
| Filtrar negociações por etapa | 138 |
| Abrir conversa | 103 |

Tarefas longas: no máximo 132 ms (Contatos). Nenhum erro de JavaScript
nem resposta 4xx/5xx nas medições finais. O JavaScript baixado no
primeiro acesso soma cerca de 8,4 MB sem compressão (o pacote principal
tem 4,6 MB, ou 1,27 MB com gzip).

**Achados e decisões (sem nova campanha de otimização):**

- Funil: o quadro carrega até 20 páginas de 25 negociações, uma após a
  outra (cerca de 65 ms cada no servidor), e mostra o aviso de quadro
  parcial acima de 500. Testei buscar as páginas 4 a 4 em paralelo: o
  tempo não mudou (2,2–2,3 s), porque o servidor processa por CPU e as
  requisições só se enfileiraram (cada uma passou a cerca de 275 ms). A
  mudança foi descartada, sem commit; o diff ficou na área temporária da
  sessão. A solução de verdade é paginar por etapa no servidor, que é
  item de planejamento, não desta beta.
- CLS do funil (0,12 das 0,18): as colunas vazias são estreitas de
  propósito e se alargam quando as negociações chegam, no mesmo quadro em
  que a camada opaca de carregamento some; a métrica conta, mas a pessoa
  não vê o salto. Testei alinhar o esqueleto ao quadro: sem efeito
  medido, descartado.
- Um deslocamento de 4 px do menu lateral (cerca de 0,06) aparece em
  todo carregamento completo, não na navegação interna; na lista de
  Negociações a linha de filtros entra acima da tabela (0,05) e na Busca
  os esqueletos somem (0,08). Ficam como melhoria (P3).
- Requisições duplicadas: `cache_keys` repetido é comportamento herdado
  do Chatwoot; `labels`/`teams`/`pipelines` 2x no Início vêm do menu
  lateral e do guia de configuração, são pequenas (≈30 ms) e não
  justificam mudança.
- Não há comparação com uma medição anterior em modo production: ela não
  existia. A medição em modo desenvolvimento do F5.3 não é comparável.

### RuboCop, revisão de UX, segurança e CI (22/12/2026, noite)

**RuboCop (15 ofensas antigas).** O CI só aplica o RuboCop aos arquivos
alterados (`backend.yml`), então elas não bloqueiam a esteira.
- Corrigidas: as duas do spec do Super Admin (`update_column` →
  `update!`, `532c711282`, 14/0).
- Não corrigidas: as 13 das migrações já aplicadas (12 de tamanho de
  método e uma de alinhamento). Mexer em uma delas faria o CI passar a
  vê-la como alterada e reprovar as ofensas de tamanho que já existiam
  nela; reescrever migrações aplicadas não traz ganho.

**Revisão de UX das telas alteradas** (heurística, sem usuários reais):
- Busca: o cartão da negociação tem hierarquia clara (nome, valor à
  direita, situação, contato e etapa). Fica como P3 herdado: a ordem das
  seções (Mensagens antes de Conversas) difere da ordem das abas, e as
  seções vazias ocupam espaço em "Todos os resultados".
- Agenda: o erro de término antes do início aparecia só num aviso sobre
  o título do painel. Agora aparece sob o campo Término e o formulário não
  envia (`27ced4cc1b`), conferido no Chromium em modo production: zero
  POST e a mensagem no campo.

**Verificações locais antes do push.**
- ESLint oficial (`pnpm run eslint`, `.js`/`.vue`): 0 erros e 725 avisos.
  Rodar o ESLint sobre a pasta inteira acusa 67 erros nos JSON de
  tradução, que o CI não verifica.
- Vitest completo: 6.194 aprovados. A única falha foi uma corrida (o spec
  novo da Agenda foi copiado durante a execução); isolado, passa (15/15).
- Build de produção do Vite aprovado.

**Segurança.**
- Os 21 alertas críticos e altos do Dependabot seguem abertos porque
  apontam para o `main`. Os lockfiles da branch têm vite 6.4.6,
  papaparse 5.7.1, cross-spawn 7.1.1, fast-uri 3.1.7, js-yaml 4.3.2,
  brace-expansion 1.1.16/5.0.7, rubyzip 3.9.0, action_text-trix 2.1.21
  e omniauth 2.4.3, todas iguais ou acima das versões corrigidas.
- Novo nesta rodada: o `bundle-audit` com a base de avisos atual
  apontou o `pdf-reader` 2.16.0 (sete avisos altos de negação de serviço
  com PDF malicioso, lido pelo extrator da base de conhecimento) e o
  `rack-mini-profiler` 4.0.1 (XSS, só em desenvolvimento). Ambos foram
  atualizados para 2.17.0 e 5.0.2 (`f8361064a1`), com o checksum das
  gems conferido no rubygems.org. Specs do extrator: 49/0.
- Resta o `jwt` 2.10.3 (GHSA-gp6v-qjfx-hrxc, severidade baixa: `nbf`
  não numérico pula a checagem). A correção exige jwt 3.3.1, bloqueada
  por googleauth, signet e twilio-ruby (`< 3.0`). Não se aplica na
  prática: o único JWT de terceiros verificado
  (`ContactIdentity::Strategies::JwtStrategy`) já exige `exp` e `nbf`
  numéricos, e os outros são assinados pelo próprio EIXO ou chegam do
  provedor por TLS. Ele faz o job `audit` falhar. Registrar a exceção
  no `.bundler-audit.yml` depende de decisão do responsável; ela não foi
  aplicada.

**Push e CI.**
- Branch enviada sem force push.
- Os workflows só rodam em PR para `main`, em push no `main` ou
  manualmente, e o de frontend não aceita disparo manual. Por isso foi
  aberto o [PR #58](https://github.com/torresguilherme/eixo/pull/58).
- "Lint PR" termina em `startup_failure` em todos os PRs do repositório,
  inclusive nos do Dependabot: problema de infraestrutura preexistente.

### Exceção do JWT, fusos horários e Lint PR (23/12/2026)

**CI em `9b55ef4915`:** aprovaram RSpec (8/8), Vitest, ESLint,
RuboCop, edição comunitária, E2E e build Docker amd64 e arm64. Só o
`audit` falhou, pelo `jwt`.

**JWT (GHSA-gp6v-qjfx-hrxc).** Autorização do responsável condicionada
à análise.
- A falha foi reproduzida na 2.10.3: `nbf="never"` é aceito pelo
  `JWT.decode`.
- Todos os pontos de JWT do EIXO e das dependências foram mapeados.
- O único caminho com tokens de terceiros (`JwtStrategy`) recusa o mesmo
  token, porque exige `nbf` numérico antes da comparação de tempo.
- Testes novos cobrem `nbf` numérico, futuro, texto, vazio, texto
  numérico, nulo, booleano, lista, objeto, `exp` inválido e `nbf`
  ausente (67/0).
- A atualização compatível existe, mas exige a `jwt` 3 e a troca de
  seis gems de integração.
- Exceção só desse aviso, com reavaliação até 21/01/2027
  (`ae12af32b7`). Registro completo em
  [EXCECOES_DE_SEGURANCA.md](EXCECOES_DE_SEGURANCA.md).
- `bundle-audit` local, com a base atual: nenhuma vulnerabilidade.

**Fusos horários (`a3d91144c2`).** As duas falhas do `DealCard.spec.js`
em São Paulo vinham da fixture.
- O `updatedAt` é um instante, e a fixture usava a meia-noite UTC de
  01/01/2024, que no Brasil é 31/12/2023. O componente estava certo em
  mostrar a data local. A fixture agora usa o meio-dia UTC.
- A investigação achou um defeito real: a aba Detalhes da negociação
  lia a data comercial `expectedCloseDate` ("2026-12-31") como
  meia-noite UTC e mostrava o dia anterior no Brasil. Datas sem horário
  agora são lidas como o dia local; instantes seguem como instantes.
- Testes do CRM: 213/213 em UTC, America/Sao_Paulo,
  Pacific/Kiritimati (UTC+14) e Pacific/Pago_Pago (UTC−11).
- Com o código antigo, os seis testes novos falham em São Paulo.
- O Chromium em America/Sao_Paulo mostra "31 de dez. de 2026".
- Trocar `process.env.TZ` dentro do Vitest não muda o fuso dos workers,
  por isso a validação é feita rodando a suíte com `TZ`.

**Lint PR (`236ee045eb`).** A página da execução diz que o GitHub
bloqueia `pull_request_target` em repositórios públicos por padrão. As
90 execuções, desde 08/12, terminaram em `startup_failure`. O workflow
passa a usar `pull_request`, que dá um token só de leitura e basta para
validar o título. A política da conta não foi alterada.

### Merge, tag e publicação (23/12/2026)

- **PR #58:** CI 16/16 verde em `1782a2cfeb`. Merge com commit de merge
  em `9d1bf9db27`. O CI do `main` passou.
- **Alerta novo do axios (GHSA-6746-99mh-37fc, alto):** o Dependabot o
  abriu logo após o merge. O axios foi para 1.21.0 no PR #59 (17/17),
  com merge em `a59d865967`, antes da tag. O CI do `main` passou de
  novo.
- **Correção de um registro anterior:** este documento dizia que a
  atualização do jwt estava bloqueada por googleauth, signet e
  twilio-ruby. Estava errado: existe um caminho compatível, descrito em
  [EXCECOES_DE_SEGURANCA.md](EXCECOES_DE_SEGURANCA.md). Ele não foi
  feito agora porque toca integrações que só se validam com chamadas
  reais.
- **Tag e imagens:** a tag `v0.8.0-beta.20` e o pré-release ficaram em
  `a59d865967`. Imagens:
  - índice `b0d709fd30…`;
  - amd64 `a0f9fa80bb…`;
  - arm64 `9aa718b98a…`.

  A revisão e a versão nos rótulos conferem.
- **VPS:**
  - pré-voo saudável;
  - backup `beta20-20261222-233930` restaurado e conferido;
  - corte sem migrações;
  - `BETA20_SMOKE_OK` com todos os módulos;
  - contagens de registros iguais antes e depois;
  - HTTPS, versão, revisão e login no Chromium conferidos.

  Não houve rollback.
- **Fica para depois:** o Funil (cerca de 2,3 s com 1.500 negociações)
  como oportunidade futura, o jwt 3.3.1 até 21/01/2027 e as ferramentas
  de lint (domutils).

## Próxima ação

A Fase 5 está encerrada. O próximo passo é decidir a validação
comercial da 0.9.0 a partir de
[PLANO_0_9_0_VALIDACAO_COMERCIAL.md](PLANO_0_9_0_VALIDACAO_COMERCIAL.md).
Nada da 0.9.0 foi iniciado.
