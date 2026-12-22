# Fase 5 — relatório final

Data: 22/12/2026. Branch `feat/maturidade-produto-f5`, worktree
`tmp/fase5-worktree`. Candidata local `0.8.0-beta.20`, homologada na
revisão `5ec12f64f3`, sem tag e sem publicação. A produção continua na
`0.8.0-beta.19` (`5bb0b02459`), com o Agente de IA pausado. O registro
detalhado de cada unidade está em
[FASE_5_MATURIDADE_PRODUTO.md](FASE_5_MATURIDADE_PRODUTO.md).

As conclusões vêm de empresas fictícias no laboratório, percorridas no
navegador (Playwright/Chromium) a 1440 px e a 390 px, nos temas claro e
escuro:

- **Conta 25:** "Ateliê", uma pessoa.
- **Conta 26:** "Casa Ipê Interiores", seis pessoas.
- **Contas 1 e 10:** usadas nas Fases 2 e 4, para a jornada comercial
  integrada e a produtividade.

Não houve aparelho físico, leitor de tela, usuário real, CI remoto nem
servidor em modo production. Nada aqui declara conformidade WCAG nem que
o produto está pronto para venda sem acompanhamento.

## Classificação da beta.20

**Pronta com ressalvas documentadas.**

- Não há P0 nem P1 em aberto.
- As regras financeiras estão cobertas por testes e pela jornada no
  navegador: aceite não é pagamento, parcial não é ganho, ganho e
  recebimento são estados distintos e webhook repetido não duplica.
- As falhas que restam no RSpec local são de ambiente e passam na CI do
  `main`.

Ressalvas:

- o CI remoto não rodou, porque o push não foi autorizado;
- canais reais, Pix com banco real e resposta real do agente de IA não
  foram testados;
- não houve leitor de tela, aparelho físico nem medição em modo
  production.

A publicação depende de autorização e de CI remoto verde.

## 1. Módulos auditados

- Cadastro e autenticação, primeiro acesso, onboarding e Início.
- Atendimento: conversa fictícia de API, painel da conversa.
- Contatos, empresas, negociações, funil e propostas, incluindo página
  pública e aceite.
- Pix, Financeiro, produtos, Agenda, Consultas e busca global.
- Visualizações salvas, campos personalizados, colunas, edição rápida,
  ações em massa e atalhos.
- Relatórios, agente de IA (central e rascunho no laboratório),
  configurações, equipes, páginas públicas e Central de Ajuda.

## 2 e 3. Funcionalidades identificadas e testadas

A matriz completa, com cenário, perfil, evidência e estado por módulo,
está na seção "Matriz de cobertura (final)" do registro detalhado.

| Área | Testadas no navegador | Como |
|---|---|---|
| Primeiro acesso, guia, início | todas | conta nova, 1440 e 390 px, por papel |
| Jornada comercial | atendimento → contato → negociação → proposta → aceite → Pix parcial → restante → Financeiro → histórico | E2E `commercial-continuity` (1/1, 390 e 1440 px, claro e escuro) e jornada do autônomo (13 etapas) |
| Atendimento | criar negociação pelo painel da conversa | conversa fictícia de API, conta 1 |
| CRM e produtividade | funil, visibilidade, relatório, edição em massa, visões salvas, campos, colunas, atalhos, concorrência | E2E `crm-saved-views` 9/9 e telas 7/7, contra a revisão atual |
| Empresas | criar pela interface, ficha, editor de campos | conta 26 |
| Equipes e permissões | criar equipe, membros, visibilidade | conta 26, seis perfis |
| Agente de IA | criar rascunho fictício e percorrer as abas, sem ativar | conta 1, sem provedor |
| Relatórios | Visão geral e seletor de período | conta 26 |
| Produtos, Agenda, Consultas, Central de Ajuda | só abertura e estado vazio | perfil atendente |
| Conversas por canal real | não | proibido enviar mensagens reais |

## 4. Aprovadas

- A jornada comercial integrada, nas duas larguras e nos dois temas.
- A jornada do autônomo até o Pix pago.
- Equipe e permissões da Casa Ipê.
- Os 9 cenários de produtividade: isolamento entre contas, visão
  compartilhada somente leitura e gravação simultânea da mesma revisão.
- As telas do CRM (7/7) e o fluxo de API da secretária (1/1).
- As páginas públicas: 211 exemplos, 0 falhas.
- Criação de empresa e rascunho do agente de IA pela interface.

## 5. Reprovadas

Nenhuma funcionalidade ficou reprovada na revisão final. Na primeira
passada, foram reprovadas e depois corrigidas:

- o relatório de vendas (P1);
- a confirmação do Pix;
- os textos das equipes;
- o 401 no Início dos agentes;
- as telas vazias para agentes;
- o E2E da secretária;
- as mensagens de erro em inglês do servidor;
- as datas em inglês na ficha da empresa, nos relatórios e na conversa
  adiada.

## 6. Não testadas e por quê

| Funcionalidade | Motivo |
|---|---|
| WhatsApp, Instagram, e-mail e chat do site | Bloqueado por integração externa; mensagens reais são proibidas |
| Resposta real do agente de IA | Proibido reativar ou fazer chamadas pagas; coberto por specs com provedores simulados e pelo rascunho no laboratório |
| Pix com banco real | Proibido; webhook simulado com assinatura HMAC |
| Produtos, Agenda, Consultas e Central de Ajuda com dados | Só os estados vazios foram vistos nesta fase |
| Leitor de tela e aparelho físico | Sem recurso nesta sessão |
| Desempenho em modo production | Sem servidor production com a candidata no laboratório |
| CI remoto | Depende de push autorizado |

## 7. Problemas por gravidade

- **P0:** nenhum.
- **P1:** relatório de vendas com os totais dos outros vendedores
  (corrigido).
- **P2:**
  - 242 textos de interface e 22 mensagens do servidor em inglês;
  - datas em inglês;
  - Pix pago sem confirmação;
  - nova cobrança sem o recebedor;
  - proposta sem o saldo;
  - menu do celular;
  - 401 no Início;
  - telas vazias para agentes;
  - "Chatwoot" e "time" nos textos;
  - falhas de acessibilidade: contraste, rótulos, nomes de botões e de
    interruptores.

  Todos corrigidos.
- **P3:** veja as seções 8 e 9.

## 8. Corrigidos

O P1, todos os P2 e os P3 de texto. Nesta rodada também entraram:

- plurais reais na paginação, na Central de Ajuda e na central de IA;
- o cabeçalho da lista de negociações;
- o seletor de período e o mapa de calor em português;
- os rótulos do formulário de empresa;
- o contraste dos fatos vazios da empresa;
- o procedimento de rollback self-hosted.

Commits na seção 22.

## 9. Restantes

- **P3 de interface:**
  - etapas cortadas no quadro;
  - Origem sem placeholder;
  - "#0" nas etapas;
  - "Voltar" centralizado;
  - "Catálogo & estoque";
  - "CRM com pipelines" no login;
  - 10 e 11 px no editor de automações.
- **P3 externo:** o resumo "N rows across M columns." do gráfico de mapa
  de calor está fixo na biblioteca `@chatwoot/viz`.
- **P3 de produto, que são regra:**
  - a busca global não procura negociações;
  - os nomes de equipe ficam em minúsculas, por isso "Todas As Equipes"
    capitalizado;
  - o valor da negociação não acompanha a proposta aceita.
- **API:** uma proposta criada pela API sem moeda não recebe Pix. A
  mensagem é clara e a interface sempre envia BRL.
- **Limitação de produto:** quem só lança no Financeiro precisa ser
  administrador.
- **Observação técnica:** o `Current` usa variáveis de thread. As
  requisições web o limpam no fim, mas os jobs do Sidekiq não. Nenhum job
  atual envia e-mail do Devise, então o risco é baixo; fica registrado.

## 10 e 11. Português (pt-BR)

- **Comparação completa de chaves en × pt_BR:**
  - painel: 242 faltando, agora 0;
  - backend: 22 faltando, agora 0;
  - widget e pesquisa de satisfação: já completos.
- **Plurais:** 4 chaves sem forma singular e 6 com "(s)" ou "(ões)"
  corrigidas.
- **Datas:** a ficha da empresa, o seletor de período (meses, dias da
  semana, intervalo), o mapa de calor e a conversa adiada seguem o
  idioma do painel, com dia antes do mês e relógio de 24 horas. Testes
  cobrem os dois idiomas.
- **Dinheiro:** R$ com vírgula decimal nas telas vistas.
- **Persistência do idioma:** a conta é criada com `locale` pt_BR, e as
  datas acompanham a troca de idioma sem recarregar, porque o idioma é
  reativo.
- **"Chatwoot":** a única ocorrência restante é o nome de uma variável,
  invisível ao usuário.
- **Varredura cruzada:** nenhum texto em inglês do arquivo de tradução
  apareceu nas telas capturadas na revisão final.

## 12. Terminologia

Glossário no registro detalhado: equipe, funil e etapa, negociação,
situação, recebedor, Central de Ajuda, EIXO e Salesbot. Continua
inconsistente "CRM com pipelines" no login.

## 13 a 17. Avaliação por módulo (0 a 10, antes → depois)

Notas de quem fez a auditoria, não de usuários. Dimensões: **Func**
(funciona), **Enc** (encontrável), **PT** (português), **Vis** (visual),
**A11y** (axe e teclado), **Resp** (390 px), **Perm** (permissões),
**Des** (desempenho), **Cons** (consistência) e **Int** (intuitividade).
"n.a." significa não avaliado, por falta de evidência comparável antes e
depois. O desempenho não foi avaliado em nenhum módulo, porque só existe
medição em modo development.

| Módulo | Func | Enc | PT | Vis | A11y | Resp | Perm | Des | Cons | Int |
|---|---|---|---|---|---|---|---|---|---|---|
| Primeiro acesso e guia | 7→9 | 5→8 | 7→9 | 6→8 | 4→8 | 6→8 | n.a. | n.a. | 6→8 | 5→8 |
| Início | 7→9 | 7→8 | 7→9 | 6→8 | 4→8 | 6→8 | 5→9 | n.a. | 6→8 | 6→8 |
| CRM (funil e negociações) | 8→9 | 7→8 | 8→9 | 7→8 | 4→8 | 7→8 | 5→9 | n.a. | 6→8 | 7→8 |
| Propostas | 8→9 | 7→8 | 8→9 | 7→8 | 4→8 | 6→8 | n.a. | n.a. | 7→8 | 7→8 |
| Pix | 7→9 | 7→8 | 6→9 | 6→8 | 4→8 | 7→8 | 6→8 | n.a. | 6→8 | 5→8 |
| Financeiro | 7→8 | 7→7 | 7→8 | 6→7 | 4→8 | 7→8 | 6→7 | n.a. | 6→7 | 5→7 |
| Contatos e empresas | 8→9 | 8→8 | 7→9 | 7→8 | 4→8 | 7→8 | n.a. | n.a. | 6→8 | 7→8 |
| Equipes e agentes | 8→8 | 5→8 | 4→8 | 5→7 | 3→8 | n.a. | 8→8 | n.a. | 5→8 | 5→8 |
| Relatórios | n.a. | n.a. | 5→8 | n.a. | n.a. | n.a. | 5→9 | n.a. | n.a. | n.a. |
| Agente de IA (central) | n.a. | n.a. | 3→9 | n.a. | 5→8 | n.a. | n.a. | n.a. | n.a. | n.a. |
| Produtos, Agenda, Consultas | n.a. | n.a. | 7→8 | n.a. | n.a. | n.a. | n.a. | n.a. | n.a. | n.a. |

## Medidas objetivas (CI, acessibilidade e desempenho)

- **Acessibilidade (axe-core 4, regras WCAG 2 A/AA):**
  - nas 12 telas auditadas, 0 violações em 390 e 1440 px, claro e
    escuro, na revisão final;
  - nas telas desta rodada (empresas, relatórios e três abas da central
    de IA), também 0 nos dois temas;
  - o funil é escolhido pelo teclado nos ajustes;
  - não houve leitor de tela.
- **Responsividade:**
  - nenhuma rolagem lateral nas 12 telas a 390 px;
  - o menu fecha ao navegar;
  - nenhum aparelho físico.
- **Desempenho:**
  - no laboratório (modo development), as chamadas respondem em 28 a
    95 ms;
  - o Início faz cerca de 30 chamadas, e em paralelo leva até 8,6 s;
  - não há medição em modo production.
- **Build de produção do frontend:** aprovado em 1 min 59 s no contêiner isolado `eixo-f5-deps`, com `pnpm install --frozen-lockfile`.

## 18. CI e homologação (revisão `5ec12f64f3`)

| Verificação | Resultado |
|---|---|
| Vitest completo | 699 arquivos, 6.183 testes, 0 falhas |
| ESLint completo | 0 erros, 724 avisos (o mesmo número da CI do `main`; são chaves i18n dinâmicas e textos crus herdados) |
| RuboCop completo | 3.340 arquivos, 15 ofensas herdadas em 9 migrações e 1 spec que a branch não alterou (a CI só confere arquivos alterados); 0 nos arquivos alterados |
| RSpec completo | 10.483 exemplos, 10 falhas, 147 pendentes |
| Páginas públicas | 211 exemplos, 0 falhas, com assets Vite reais |
| E2E contra o laboratório | telas 7/7, API 1/1, produtividade 9/9, jornada comercial 1/1 |
| CI remoto | não executado (sem push) |

As 10 falhas do RSpec são de ambiente e passam na CI do `main`:

- **`WebsiteBrandingService` (8):** o laboratório não tem DNS, e a
  proteção contra SSRF resolve o domínio antes do stub do WebMock.
- **Instalador Linux (2):** o contêiner Alpine não tem `bash`.

Os 147 pendentes são MFA e criptografia sem chaves no ambiente.

Causas das falhas herdadas da CI do `main`, todas corrigidas:

- **Line (7):** specs fora da transação apagavam só a conta. Os contatos
  com `destroy_async` sobravam e entravam na contagem do Line
  (`2c44692db6`).
- **PDF (1):** a fixture foi gravada como texto e perdeu 198 bytes, o que
  invalidava o xref. Agora `*.pdf` é binário (`cb95804c6d`).
- **MessageList (5):** corrigido em `e61dd7190b`.
- **RuboCop do agente (7):** corrigido em `188cf72a0d`.
- **E2E da secretária:** seletor e dados de teste (`954c2a46e2`).

Falha nova, encontrada e corrigida: `agent_builder_spec` dependia da
ordem, porque `Current` vazava entre exemplos (`6415ff2095`).

## 19. Alertas de segurança

No GitHub há 37 alertas abertos: 3 críticos, 18 altos, 13 médios e 3
baixos. Todos são avaliados no `main`, e os 21 críticos e altos estão
corrigidos na branch.

| Dependência | Gravidade | Corrigida em | Exposição em produção | Situação na branch |
|---|---|---|---|---|
| vite (GHSA-p4f5-76q4-ffq7, GHSA-587h-7wmj-h5pm) | 2 críticos, 1 alto | 6.4.6 | nenhuma: a imagem serve o bundle compilado | 6.4.6, build aprovado |
| papaparse (GHSA-2m3w-6mh6-8j3w) | 2 altos | 5.7.1 | baixa: trava só o navegador de quem importa um CSV hostil | 5.7.1 |
| cross-spawn | 1 crítico, 2 altos | 7.1.1 | nenhuma: só nos testes Playwright, no Windows | 7.1.1 (override) |
| fast-uri | 8 altos | 3.1.7 | nenhuma: só nos testes | 3.1.7 (override) |
| js-yaml | 3 altos | 4.3.2 | nenhuma: só nos testes | 4.3.2 (override) |
| brace-expansion | 2 altos | 1.1.16 e 5.0.7 | nenhuma: só nos testes | 1.1.16 e 5.0.7 (override) |
| rubyzip (bomba zip) | alto (bundle-audit) | 3.9.0 | média: upload de DOCX e XLSX por administrador | 3.9.0 |
| action_text-trix | alto (bundle-audit) | 2.1.21 | baixa: o EIXO não usa ActionText | 2.1.21 |

Os testes feitos foram o build de produção, o RSpec completo (base de
conhecimento, autenticação e requests) e o `pnpm install
--frozen-lockfile`. O risco residual é que os alertas só fecham depois do
merge. O jwt continua em 2.x por exigência de googleauth, signet e
twilio-ruby, e o alerta dele é de gravidade baixa. Nenhum alerta era
explorável em produção, então não foi preciso hotfix.

## 20. Antes e depois

| Indicador | Antes | Depois |
|---|---|---|
| Violações do axe nas 12 telas (390 px, claro) | 5 regras | 0 (nas quatro combinações) |
| Chaves en sem pt-BR no painel | 242 | 0 |
| Chaves en sem pt-BR no backend | 22 | 0 |
| Falhas herdadas da CI do `main` | Line 7, PDF 1, MessageList 5, RuboCop 7, E2E 1 | 0 no laboratório (falta o CI remoto) |
| Testes Vitest falhando | 5 | 0 (6.183 aprovados) |
| O agente vê os totais dos colegas | sim | não |
| Pix pago com um clique | sim | não |
| Guia da conta nova | levava a canais | leva ao funil, à proposta e ao Pix |
| Guia self-hosted com volta de versão | não | sim |

## 21. Testes executados

- **Vitest, ESLint e RuboCop:** completos.
- **RSpec:** completo, três vezes. Na primeira, a cópia CRLF produziu 13
  falhas; na árvore LF, 11; com o reset do `Current`, 10.
- **Build de produção:** executado.
- **Playwright contra o laboratório:**
  - `secretary-screens` (7);
  - secretary flow (1);
  - `crm-saved-views` (9);
  - `commercial-continuity` (1, modo focado);
  - roteiros de exploração 55 a 62: atendente, empresa, central de IA e
    datas.
- **axe-core:** 12 telas em quatro combinações, mais as 6 telas novas
  nos dois temas.
- **Detector do impeccable:** telas comerciais. Ele achou 12 itens: 4
  eram cores de fixtures de teste e 8 eram fontes de 10 e 11 px. Uma
  dessas fontes foi corrigida e as outras ficaram como P3.

As evidências estão em `tmp/f5-*` e `tmp/f51-*`, que o git ignora.

## 22. Commits

São 51 commits locais desde `13e79caf11` (`git log --oneline
13e79caf11..HEAD`). Os principais:

- **Segurança:** `beefd66a20`.
- **Primeiro acesso e jornada:** `2a25e5d6fc`, `27bd0eb5ba`, `a04cb9d01a`
  e `374e746c3e`.
- **Pix e proposta:** `b6f6e204a1` e `4397d26cb3`.
- **Equipes e papéis:** `29b9f7a818`, `7596c5a22d`, `1165fbeba2` e
  `44adf9249c`.
- **O P1:** `d8138f12b5`.
- **PT-BR:**
  - `9fde6f965d`, `ce902a3f53`, `69653d47ff`, `da9f4fb73a` e
    `e663e4375b`;
  - `954c2a46e2`, `7266c4717b`, `b00a7660c8`, `abb6ad6e77`,
    `db65f50f6d`, `c3bf6b35d9`, `1c02a05526` e `6e266cf336`.
- **Acessibilidade:** `924ccc080c`, `f551d5a951`, `5498f05352`,
  `400832c32e`, `93730954e3` e `5ec12f64f3`.
- **Testes e CI:** `e61dd7190b`, `188cf72a0d`, `2c44692db6`,
  `cb95804c6d` e `6415ff2095`.
- **Visual:** `c99b55a65c`.
- **Documentação self-hosted:** `b8073a4da6`.
- **Candidata e CHANGELOG:** `27563ebf68` e `ba9aad7037`.

## 23. Limitações

- O CI remoto não rodou.
- Não há medição de desempenho em modo production.
- Não houve aparelho físico, leitor de tela nem usuários reais.
- Canais reais, banco real e resposta real do agente de IA não foram
  testados.
- Produtos, Agenda, Consultas e Central de Ajuda foram vistos só nas
  telas vazias.
- O produto tem apenas dois papéis, administrador e agente.

## 24. Próximos passos

1. Com autorização: push da branch, CI remoto completo e decisão sobre a
   publicação controlada da beta.20.
2. Medir o Início em modo production e, se passar de 2 s, agrupar as
   chamadas de `cache_keys`.
3. Testar com dados Produtos, Agenda, Consultas e a Central de Ajuda.
4. Corrigir os P3 da seção 9.
5. Fazer um piloto acompanhado com 2 ou 3 empresas reais, incluindo
   leitor de tela e celular em campo.

## Respostas críticas

- **É fácil de aprender?** A jornada comercial, sim. O guia e o Início
  levam ao funil, à proposta e ao Pix. O Financeiro (conciliação) ainda
  exige leitura, e o menu tem muitos itens herdados de atendimento.
- **Uma empresa consegue configurá-lo sem conhecimento técnico?** Funil,
  equipe, permissões, recebedor Pix, propostas, empresas e o rascunho do
  agente de IA foram configurados pela interface. A confirmação
  automática do Pix pede webhook com HMAC, o que é técnico. Conectar
  canais não foi testado.
- **Um vendedor consegue usar sem treinamento extenso?** Sim, para as
  próprias negociações, as etapas, a edição em massa e as propostas. As
  conversas reais não foram testadas.
- **As funcionalidades são fáceis de encontrar?** As comerciais, sim.
  Continuam difíceis "quem vê cada negociação", no fim dos ajustes, e a
  busca global, que não acha negociações.
- **A interface é bonita e profissional?** Nas telas comerciais, sim:
  cores consistentes, listas com o mesmo cabeçalho e estados vazios
  orientados. Configurações e atendimento ainda lembram o produto de
  origem.
- **Tem identidade própria?** Sim em propostas, Pix, Financeiro, guia e
  central de IA. Não em configurações e atendimento.
- **O português está completo?** As chaves estão completas no painel e no
  servidor, e as datas e os plurais foram corrigidos. Ainda há inglês no
  resumo do gráfico (biblioteca externa) e na caixa de "Todas As
  Equipes".
- **A experiência no celular é confortável?** É usável: sem rolagem
  lateral, com o menu fechando ao navegar e axe limpo a 390 px. As telas
  densas ficam apertadas. Não houve aparelho físico.
- **A jornada comercial é natural?** Sim, e passou de ponta a ponta no
  navegador, respeitando as regras financeiras. O ponto menos natural é o
  Pix pago antes de existir conta financeira, que fica aguardando
  conciliação.
- **Há funcionalidades desconectadas?** O Rastreamento e a Central de
  Ajuda ficam fora da jornada, e o valor da negociação não acompanha a
  proposta aceita.
- **O que pode prejudicar a primeira impressão?** O menu longo, a tabela
  de zeros do Rastreamento, o "aguardando conciliação" e a lentidão, se
  ela se repetir em produção (não medido).
- **Está pronto para um piloto?** Para um piloto acompanhado, com 2 ou 3
  empresas, depois do CI remoto verde e da publicação autorizada, sim.
  Para venda sem acompanhamento, não.
- **O que depende de usuários reais:**
  - tempo até a primeira proposta;
  - entendimento da conciliação;
  - uso diário do funil;
  - Pix com banco de verdade;
  - conversas nos canais;
  - percepção de velocidade;
  - uso no celular;
  - leitor de tela.
