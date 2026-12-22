# Fase 5 — maturidade do produto

Objetivo: preparar o EIXO para receber usuários reais, consolidando o que
já existe, sem reconstruir o CRM nem adicionar funcionalidades grandes.
Recortes: F5.1 primeiro acesso, F5.2 experiência operacional, F5.3
desempenho, F5.4 segurança e confiabilidade, F5.5 acessibilidade e
experiência móvel, F5.6 operação e documentação, F5.7 homologação da
beta.20. A beta.20 só será publicada com autorização.

## Estado

- Produção: 0.8.0-beta.19, revisão `5bb0b02459`, desde 22/12/2026.
  Detalhes em [BETA_19_PUBLICACAO_CONTROLADA.md](BETA_19_PUBLICACAO_CONTROLADA.md).
  O Agente de IA continua pausado.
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
- Fixture da conta 25 (Ateliê, autônomo): `tmp/f5-fx-b.json`. Uma conta
  nova sai de `/tmp/f51.rb` (veja a seção Laboratório).

## Próxima ação

Continuar a jornada da conta 25 pela interface: abrir a negociação
"Banheiro suíte — Rafael Teixeira", criar a proposta (com e sem
catálogo), revisar, simular o envio e o aceite, gerar o Pix simulado,
registrar pagamento parcial e depois o restante, e conferir o
Financeiro e o histórico. Em seguida: Casa Ipê Interiores com equipe
(recorte B), matriz de cobertura e glossário.
