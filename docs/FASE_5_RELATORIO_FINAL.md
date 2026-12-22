# Fase 5 — relatório final

Data: 22/12/2026. Branch `feat/maturidade-produto-f5`, worktree
`tmp/fase5-worktree`. Candidata local `0.8.0-beta.20` (`27563ebf68`),
sem tag e sem publicação. Produção continua na `0.8.0-beta.19`
(`5bb0b02459`), com o Agente de IA pausado. O registro detalhado de cada
unidade está em [FASE_5_MATURIDADE_PRODUTO.md](FASE_5_MATURIDADE_PRODUTO.md).

Base das conclusões: duas empresas fictícias no laboratório, com o
navegador (Playwright/Chromium) a 1440 px e a 390 px, no tema claro e no
escuro.

- **Conta 25:** "Ateliê", uma pessoa.
- **Conta 26:** "Casa Ipê Interiores", com seis pessoas.

Não houve aparelho físico, leitor de tela, usuário real nem servidor em
modo production. Por isso nada aqui declara o produto pronto para venda.

## 1. Módulos auditados

Início, guia de primeiros passos, cadastro e onboarding, sessões, CRM
(funil, negociações, prévia, ajustes, visibilidade, relatório de vendas,
visão geral), propostas (lista, formulário, detalhe, página pública e
aceite), Pix (lista, formulário, recebedor, detalhe, webhook assinado),
Financeiro (visão geral, conciliação), contatos, equipes, agentes,
Catálogo, Agenda, Consultas, Rastreamento, Campanhas de rastreamento,
Central de Ajuda (tela vazia) e Agente de IA (tela vazia; specs com
provedores simulados).

## 2 e 3. Funcionalidades identificadas e testadas

| Área | Identificadas | Testadas no navegador | Como |
|---|---|---|---|
| Primeiro acesso, guia, início | onboarding, guia, cartões do início, sessões | todas | conta nova, 1440 e 390 px |
| CRM | funil por modelo, negociação com contato novo, prévia, etapas, visibilidade, relatório, busca | todas | contas 25 e 26, como administrador e como agente |
| Propostas | criação, itens e desconto, página pública, aceite, saldo recebido | todas | conta 25 |
| Pix | recebedor, cobrança, confirmação manual, saldo, webhook repetido | todas (webhook pela API, simulando o banco) | conta 25 |
| Financeiro | conta padrão, conciliação, estados vazios por papel | todas | contas 25 e 26 |
| Equipes e agentes | criar equipe, membros, permissões | todas | conta 26 |
| Catálogo, Agenda, Consultas, Rastreamento, Campanhas | telas e estados vazios | só abertura e textos | conta 26 |
| Agente de IA | central, conhecimento, respostas | tela vazia; o resto só por spec | conta 26 e RSpec |
| Conversas e canais | caixas, mensagens | não | sem canal real no laboratório |

## 4. Aprovadas

- Jornada do autônomo até o Pix pago (13 etapas).
- Montagem de equipe e permissões da Casa Ipê (13 etapas).
- Primeiro acesso.
- Estados vazios de Catálogo, Agenda, Consultas, Rastreamento,
  Campanhas e Agente de IA.

O estado de cada etapa está nas tabelas do registro detalhado.

## 5. Reprovadas

Nenhuma funcionalidade testada ficou reprovada. Cinco foram reprovadas
na primeira passada e aprovadas depois da correção:

- relatório de vendas (P1);
- confirmação do Pix pago;
- textos das equipes;
- 401 no Início dos agentes;
- telas vazias do Financeiro e do Pix para agentes.

## 6. Não testadas e por quê

| Funcionalidade | Motivo |
|---|---|
| Conversas, WhatsApp, Instagram, e-mail, chat do site | Bloqueada por integração externa: sem canal no laboratório, e mensagens reais são proibidas |
| Resposta real do Agente de IA | Proibido reativar ou fazer chamadas pagas; coberto só por 330 exemplos de RSpec com provedores simulados |
| Relatórios gerais, Central de Ajuda com portal, Catálogo com produtos, Agenda e Consultas com eventos | Faltou tempo; só as telas vazias foram vistas |
| Pix com banco real | Proibido; o webhook foi simulado com assinatura HMAC |
| Celular físico e leitor de tela | Sem aparelho e sem leitor de tela nesta sessão |

## 7. Problemas por gravidade

- **P0:** nenhum.
- **P1:**
  - O relatório de vendas mostrava os totais dos outros vendedores
    quando a visibilidade era "cada agente vê as suas".
- **P2:**
  - Pix marcado como pago sem confirmação.
  - Nova cobrança sem o recebedor salvo.
  - Proposta sem o saldo recebido.
  - Menu do celular cobrindo a página depois de navegar.
  - 401 no Início dos agentes.
  - Telas vazias pedindo ao agente ações de administrador.
  - 42 textos "Chatwoot".
  - "Time" no lugar de "equipe".
  - Falhas de acessibilidade em todas as telas: `lang`, zoom bloqueado,
    contraste e botões sem nome.
- **P3:**
  - Termos técnicos (txid, segredo do webhook).
  - Rótulos do menu com iniciais maiúsculas.
  - "Status" e "situação" misturados.
  - "Centro" e "Central de Ajuda" misturados.
  - Etapas cortadas no quadro.
  - Origem sem placeholder.
  - Nomes de equipe em minúsculas.
  - Etapas exibidas como "#0".
  - "Catálogo & estoque".
  - "CRM com pipelines" no login.
  - "Voltar" centralizado.
  - Busca global sem negociações.

## 8. Corrigidos

- O P1.
- Todos os P2 da lista.
- Os P3 de textos: txid, segredo do webhook, menu, situação, Central de
  Ajuda.

Commits na seção 22.

## 9. Restantes

- **P3 de interface:**
  - etapas cortadas no quadro;
  - Origem sem placeholder;
  - "#0" nas etapas;
  - "Voltar" centralizado;
  - situação repetida (seletor e selo);
  - "Catálogo & estoque";
  - "CRM com pipelines" no login.
- **P3 de produto, não alterados por serem regra:**
  - busca global sem negociações;
  - nomes de equipe em minúsculas;
  - o valor da negociação não acompanha o total da proposta aceita.
- **Contraste:**
  - iniciais dos avatares, com cor gerada pelo nome;
  - um texto secundário nos ajustes do funil, no tema escuro.
- **Limitação de produto:** quem só lança no Financeiro precisa ser
  administrador e passa a ver tudo. Não há papel intermediário, e criá-lo
  está fora do escopo.

## 10 e 11. Traduções

Encontradas e corrigidas:

- **Textos em inglês na tela:**
  - data e dispositivo no limite de sessões;
  - "Content Templates".
- **Produto chamado de Chatwoot:** 42 textos.
- **"Time" no lugar de "equipe":** 90 textos em 16 arquivos, mais o
  arquivo de equipes reescrito.
- **"Centro de Ajuda":** 9 textos.
- **Termos e caixa:**
  - "Status" virou "situação" em Agenda e Consultas;
  - 11 rótulos do menu passaram para caixa de frase.
- **Textos de ajuda novos:** Pix, Financeiro e propostas.

Não foram procuradas chaves ausentes em todos os módulos. A procura
cobriu as telas visitadas.

## 12. Terminologia

Glossário em [FASE_5_MATURIDADE_PRODUTO.md](FASE_5_MATURIDADE_PRODUTO.md):

- equipe;
- funil e etapa;
- negociação;
- situação;
- recebedor;
- Central de Ajuda;
- EIXO;
- Salesbot (nome próprio).

Inconsistência que permanece: "CRM com pipelines" no login.

## 13 a 17. Avaliações por módulo (0 a 10, antes → depois)

São notas de quem fez a auditoria, não de usuários.

| Módulo | Visual | Intuitividade | Comentário |
|---|---|---|---|
| Primeiro acesso e guia | 6 → 8 | 5 → 8 | O guia agora leva ao funil e ao Pix, não a canais |
| Início | 6 → 8 | 6 → 8 | Sem pedidos repetidos; respeita o papel |
| CRM | 7 → 8 | 7 → 8 | O caminho da negociação à proposta ficou visível; "quem vê" ainda fica escondido no fim dos ajustes |
| Propostas | 7 → 8 | 7 → 8 | Saldo recebido visível; página pública com a marca |
| Pix | 6 → 8 | 5 → 8 | Confirmação, recebedor salvo, textos sem jargão |
| Financeiro | 6 → 7 | 5 → 7 | A conciliação é explicada, mas o conceito ainda exige leitura |
| Equipes e agentes | 5 → 8 | 5 → 8 | Termos, rótulos e seleção corrigidos |
| Contatos | 7 → 7 | 7 → 7 | Só a acessibilidade mudou |
| Catálogo, Agenda, Consultas | 7 → 7 | 7 → 7 | Estados vazios claros; sem uso real testado |
| Rastreamento | 6 → 6 | 5 → 5 | Tabela diária de zeros pesa para quem começa |
| Central de Ajuda | 6 → 6 | 5 → 6 | Texto mais claro; artigos de exemplo em fundo |

- **Responsividade:** em 390 px, nenhuma das 12 telas auditadas tem
  rolagem lateral, e o menu passou a fechar ao navegar. A tabela de itens
  da proposta rola dentro do próprio quadro.
- **Acessibilidade (axe-core):** a varredura passou de cinco regras
  violadas nas 12 telas para as iniciais dos avatares e um texto no tema
  escuro. Não há declaração de conformidade WCAG.
- **Desempenho:** no laboratório, cada chamada responde em 28 a 95 ms,
  mas o Início faz cerca de 30 chamadas e, com elas em paralelo, o
  servidor de desenvolvimento leva até 8,6 s. A lentidão é do ambiente
  (modo development). Ainda falta medir em modo production.

## 18. CI

- **Vitest:** 699 arquivos, 6.179 testes, 0 falhas. O `MessageList`, que
  falhava desde a beta.18, foi corrigido.
- **ESLint:** sem erros. Os avisos existentes continuam.
- **RuboCop:**
  - limpo nos arquivos alterados;
  - as 7 ofensas herdadas do agente foram zeradas.
- **RSpec no laboratório:**

  | Conjunto | Resultado |
  |---|---|
  | CRM, Pix, Financeiro, propostas e views | 326 exemplos, 0 falhas |
  | Agente de IA | 330 exemplos, 0 falhas |
  | Line | 10 exemplos, 0 falhas |
  | Páginas públicas | 116 falhas por falta do manifesto Vite de teste no laboratório |

  - **Line:** as 7 falhas sumiram depois de remover 4 contatos órfãos do
    banco de teste local. Falta confirmar se a falha herdada da CI tem a
    mesma causa.
  - **Páginas públicas:** precisam rodar no CI.
- **Build de produção do frontend:** a candidata compilou em 1 min 1 s no
  contêiner `eixo-f5-deps`.
- **CI remoto:** não rodou, porque não houve push.

## 19. Alertas de segurança

- **Dependabot:** havia 37 alertas abertos (3 críticos, 18 altos), e
  nenhum era explorável em produção. Não foi preciso hotfix.
- **Atualizados:**
  - vite 6.4.6;
  - papaparse 5.7.1;
  - rubyzip 3.9.0;
  - action_text-trix 2.1.21;
  - omniauth 2.4.3;
  - overrides nos testes Playwright.
- **Não atualizados:**
  - jwt: googleauth, signet e twilio-ruby exigem a versão 2;
  - rack-mini-profiler: só existe em desenvolvimento.
- **Falha de segurança encontrada na auditoria:** o P1 do relatório de
  vendas (vazamento de valores entre vendedores), corrigido e coberto por
  spec.

## 20. Antes e depois

| Indicador | Antes | Depois |
|---|---|---|
| Regras do axe violadas a 390 px no tema claro | 5 regras, nas 12 telas | 1 (iniciais dos avatares, em 2 telas) |
| Testes Vitest falhando | 5 | 0 |
| Ofensas de RuboCop herdadas | 7 | 0 |
| "Chatwoot" nos textos pt-BR | 42 | 0 nos textos exibidos (os nomes de variável ficaram) |
| "Time" no lugar de "equipe" | 90+ | 0 |
| O agente vê os totais dos colegas | sim | não |
| Pix pago com um clique, sem confirmação | sim | não |
| Passos até a primeira cobrança (conta nova) | o guia levava primeiro a canais | o guia leva ao funil, à proposta e ao Pix |

## 21. Testes executados

- Vitest completo.
- ESLint nos arquivos alterados.
- RSpec por área, listado na seção 18.
- RuboCop.
- Build de produção.
- Percursos Playwright:
  - primeiro acesso;
  - jornada do autônomo;
  - Casa Ipê com seis perfis;
  - varredura de módulos;
  - saldo da proposta a 390 px.
- axe-core em 12 telas, a 390 px no tema claro e a 1440 px no escuro.
- Webhook Pix assinado e repetido.

As evidências estão em `tmp/f5-*` e `tmp/f51-*`, que o git ignora.

## 22. Commits

Do `e9c4b76a8b` ao `27563ebf68`, 30 commits de código e documentação mais este relatório, todos locais. A lista sai
com `git log --oneline 13e79caf11..HEAD`.

Principais:

- `beefd66a20`: segurança.
- `2a25e5d6fc`, `27bd0eb5ba`, `a04cb9d01a` e `374e746c3e`: primeiro
  acesso e jornada.
- `b6f6e204a1`: Pix.
- `29b9f7a818`: equipes.
- `d8138f12b5`: o P1.
- `7596c5a22d`, `1165fbeba2` e `44adf9249c`: papéis.
- `9fde6f965d`: EIXO.
- `924ccc080c`, `f551d5a951` e `5498f05352`: acessibilidade.
- `ce902a3f53`, `69653d47ff`, `da9f4fb73a` e `e663e4375b`: textos.
- `e61dd7190b`: CI.
- `4397d26cb3`: saldo e menu do celular.
- `188cf72a0d`: RuboCop.
- `27563ebf68`: candidata.

## 23. Limitações

- **Testes do RSpec:**
  - não rodaram no CI remoto;
  - as páginas públicas dependem do manifesto Vite de teste.
- **Desempenho:** sem medição em modo production.
- **Validações ausentes:**
  - aparelho físico;
  - leitor de tela;
  - usuários reais.
- **Canais e mensagens:** não testados.
- **Agente de IA:** só testado por specs com provedores simulados.
- **Pix:** testado com webhook simulado, nunca com banco real.
- **Módulos secundários:** Catálogo, Agenda, Consultas, Relatórios e
  Central de Ajuda foram vistos só nas telas vazias.
- **Papéis:** o produto tem só dois papéis, administrador e agente.

## 24. Próximos passos

1. Com autorização: push da branch, CI completo (RSpec com assets e
   páginas públicas) e decisão sobre a publicação controlada da beta.20.
2. Medir o Início em modo production e, se passar de 2 s, agrupar as
   chamadas de `cache_keys`.
3. Testar com dados os módulos secundários: Catálogo com produtos na
   proposta, Agenda e Consultas, Relatórios gerais.
4. P3 de interface restantes (seção 9).
5. Piloto acompanhado com 2 ou 3 empresas reais e roteiro observado
   (seção "Validações que dependem de usuários reais").

## Respostas críticas

- **É fácil de aprender?** Para a jornada comercial, sim, com
  ressalvas. O guia e o Início levam ao funil, à proposta e ao Pix, e
  cada passo teve no máximo um tropeço, já corrigido. O Financeiro
  (conciliação, conta padrão) ainda exige leitura. O menu tem muitos
  itens herdados de atendimento (Robôs, Macros, Automação, Fluxo de
  conversa) que confundem quem só vende.
- **Uma empresa consegue configurá-lo sem conhecimento técnico?**
  Funil, equipe, permissões, recebedor Pix e propostas, sim: tudo foi
  feito pela interface. Já a confirmação automática do Pix pede um
  webhook com assinatura HMAC, e isso é técnico. Conectar canais não foi
  testado.
- **Um vendedor consegue usar sem treinamento extenso?** Ver as próprias
  negociações, mover etapas e abrir propostas, sim, como mostrou o perfil
  da vendedora. Sem canal conectado, ele não tem conversas para
  trabalhar, e isso não foi testado.
- **As funcionalidades são fáceis de encontrar?** As comerciais, sim. As
  exceções são "quem vê cada negociação", no fim dos ajustes do funil, e
  a busca global, que não acha negociações.
- **A interface é bonita e profissional?** Sim, nas telas comerciais:
  azul-marinho e laranja consistentes, tipografia limpa, estados vazios
  com orientação. Ainda há marcas de produto herdado: tabela de zeros no
  Rastreamento, artigos de exemplo (fictícios) ao fundo da Central de
  Ajuda vazia e telas de configuração no estilo antigo.
- **Tem identidade própria?** Nas áreas comerciais (propostas, Pix,
  Financeiro, guia), sim. Configurações e atendimento ainda parecem o
  produto de origem.
- **O português está completo nas áreas testadas?** Sim, nas telas
  visitadas, depois das correções. Não há garantia para áreas não
  visitadas.
- **A experiência no celular é confortável?** Usável: sem rolagem
  lateral e com o menu fechando ao navegar. Em telas densas (tabela de
  itens, quadro do funil) é mais apertada. Não houve aparelho físico.
- **A jornada comercial é natural?** Sim, de contato a negociação, a
  proposta, ao aceite, ao Pix, à quitação e ao Financeiro, respeitando
  as regras: aceite não é pagamento, parcial não é ganho e webhook
  repetido não duplica. O ponto menos natural é o Pix pago antes de
  existir conta financeira, que fica aguardando conciliação.
- **Há funcionalidades desconectadas?** O Rastreamento não conversa com o
  funil na experiência de quem começa. A Central de Ajuda e os módulos
  de atendimento ficam à parte da jornada comercial. O valor da
  negociação não acompanha a proposta aceita.
- **Melhores experiências:** propostas, Pix e o guia de primeiros passos.
- **Piores:** Rastreamento vazio, Central de Ajuda vazia e o menu de
  Configurações, longo e técnico.
- **O que pode prejudicar a primeira impressão?**
  - o menu longo com itens de atendimento;
  - a tabela de zeros do Rastreamento;
  - o Financeiro "aguardando conciliação";
  - a lentidão percebida, se a produção repetir a do laboratório (não
    medida).
- **Está tecnicamente preparado para um piloto com empresas reais?** Para
  um piloto acompanhado, de 2 ou 3 empresas, com a beta.20 publicada
  depois do CI verde, sim. Não houve P0 nem P1 em aberto, e as regras
  financeiras estão cobertas por testes. Para venda sem acompanhamento,
  não: canais, desempenho em produção, aparelhos e leitores de tela não
  foram validados.
- **Validações que dependem de usuários reais:**
  - tempo até a primeira proposta;
  - entendimento da conciliação;
  - uso diário do funil por vendedores;
  - Pix com banco de verdade;
  - conversas reais nos canais;
  - percepção de velocidade;
  - uso no celular em campo.
