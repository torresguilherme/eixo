# Fase 5 — relatório final

Data: 23/12/2026. A beta.20 (`0.8.0-beta.20`) está em produção desde
22/12/2026, às 23h43, na revisão `a59d865967`, com a tag
`v0.8.0-beta.20`. O Agente de IA continua pausado.

- A publicação está registrada em
  [BETA_20_PUBLICACAO_CONTROLADA.md](BETA_20_PUBLICACAO_CONTROLADA.md).
- O registro detalhado de cada unidade está em
  [FASE_5_MATURIDADE_PRODUTO.md](FASE_5_MATURIDADE_PRODUTO.md).

As conclusões vêm de empresas fictícias no laboratório, percorridas no
navegador (Playwright/Chromium) a 1440 px e a 390 px, nos temas claro e
escuro:

- **Conta 25:** "Ateliê", uma pessoa.
- **Conta 26:** "Casa Ipê Interiores", seis pessoas.
- **Conta 27:** "Volume F5 Móveis", usada nas medições de desempenho
  com volume.
- **Contas 1 e 10:** usadas nas Fases 2 e 4, para a jornada comercial
  integrada e a produtividade.

**Todas as notas são heurísticas,** dadas por quem fez a auditoria, sem
usuários reais. Não houve aparelho físico nem leitor de tela. Nada aqui
declara conformidade WCAG nem que o produto está pronto para venda sem
acompanhamento.

## Classificação da beta.20

**Publicada e saudável. Pronta para um piloto acompanhado, com
ressalvas documentadas.**

- Não há P0 nem P1 em aberto.
- **Regras financeiras:** cobertas por testes e pela jornada no
  navegador.
  - O aceite da proposta não é pagamento.
  - O pagamento parcial não ganha a negociação.
  - Ganho e recebimento são estados distintos.
  - O webhook repetido não duplica o recebimento.
- **CI remoto completo:** verde no PR #58, no PR #59 e no `main`.
- **Produção:** o corte passou com backup restaurado e conferido, o
  smoke de todos os módulos dentro de transação desfeita e as contagens
  de registros idênticas antes e depois.

Ressalvas:

- canais reais, Pix com banco real e resposta real do agente de IA não
  foram testados;
- não houve leitor de tela, aparelho físico nem usuários reais;
- o desempenho foi medido no laboratório, não na VPS;
- há uma exceção de segurança temporária: o jwt, com severidade baixa,
  descrito na seção 19.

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
| Produtos, Agenda, Consultas, Central de Ajuda | criar, validar, buscar, editar, excluir; produto usado numa proposta; portal público | conta 26, dados fictícios, 1440 e 390 px |
| Busca global | negociações na paleta e na página de resultados, com visibilidade | conta 26, vendedora Bianca |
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
| Google Agenda e lembrete por e-mail | Integração externa e envio real |
| Leitor de tela e aparelho físico | Sem recurso nesta sessão |
| Desempenho na VPS | Medido só no laboratório, com o build de produção; não se faz carga na produção compartilhada |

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
- **P3 de desempenho:**
  - o Funil leva cerca de 2,3 s com 1.500 negociações;
  - CLS de 0,18 no Funil e de cerca de 0,13 em Negociações e Busca.
- **P3 da busca:** a ordem das seções difere da ordem das abas.
- **P3 de produto, que são regra:**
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

## 13 a 17. Avaliação por módulo (0 a 10)

**Notas heurísticas,** dadas por quem fez a auditoria, sem usuários
reais.

Quando há "antes → depois", o "antes" é a nota dada no começo da Fase 5,
na primeira passada. Nenhuma nota retrospectiva foi inventada. Um número
sozinho é a nota final, porque não havia avaliação anterior naquela
dimensão. "n.a." significa sem evidência suficiente para dar nota.

Dimensões:

| Sigla | Dimensão |
|---|---|
| Func | Funcionamento |
| Int | Intuitividade |
| Apr | Facilidade de aprendizado |
| Vis | Qualidade visual |
| PT | Português brasileiro |
| Cons | Consistência |
| Prod | Produtividade |
| Resp | Responsividade (390 px) |
| A11y | Acessibilidade (axe e teclado, sem leitor de tela) |
| Des | Desempenho (build de produção no laboratório, nunca na VPS) |

| Módulo | Func | Int | Apr | Vis | PT | Cons | Prod | Resp | A11y | Des |
|---|---|---|---|---|---|---|---|---|---|---|
| Primeiro acesso e guia | 7→9 | 5→8 | 8 | 6→8 | 7→9 | 6→8 | n.a. | 6→8 | 4→8 | 7 |
| Início | 7→9 | 6→8 | 8 | 6→8 | 7→9 | 6→8 | 7 | 6→8 | 4→8 | 7 |
| Atendimento | 7 | 7 | 6 | 6 | 8 | 6 | 8 | 7 | n.a. | 8 |
| Contatos e empresas | 8→9 | 7→8 | 8 | 7→8 | 7→9 | 6→8 | 8 | 7→8 | 4→8 | 8 |
| Negociações e funil | 8→9 | 7→8 | 8 | 7→8 | 8→9 | 6→8 | 9 | 7→8 | 4→8 | 6 |
| Busca global | 9 | 8 | 8 | 8 | 9 | 7 | 9 | n.a. | n.a. | 8 |
| Propostas | 8→9 | 7→8 | 8 | 7→8 | 8→9 | 7→8 | 8 | 6→8 | 4→8 | 8 |
| Pix | 7→9 | 5→8 | 7 | 6→8 | 6→9 | 6→8 | 8 | 7→8 | 4→8 | n.a. |
| Financeiro | 7→8 | 5→7 | 6 | 6→7 | 7→8 | 6→7 | 7 | 7→8 | 4→8 | 8 |
| Produtos | 8 | 7 | 8 | 7 | 7→9 | 7 | 8 | n.a. | n.a. | n.a. |
| Agenda | 8 | 8 | 8 | 7 | 7→9 | 8 | 7 | 8 | 8 | n.a. |
| Consultas | 8 | 7 | 7 | 7 | 7→9 | 8 | 7 | 8 | 8 | n.a. |
| Central de Ajuda | 8 | 7 | 6 | 7 | 9 | 7 | n.a. | 8 | 8 | n.a. |
| Relatórios | 8 | n.a. | n.a. | n.a. | 5→9 | n.a. | n.a. | n.a. | n.a. | n.a. |
| Equipes, agentes e configurações | 8→8 | 5→8 | 7 | 5→7 | 4→8 | 5→8 | n.a. | n.a. | 3→8 | n.a. |
| Agente de IA (central) | n.a. | n.a. | n.a. | n.a. | 3→9 | n.a. | n.a. | n.a. | 5→8 | n.a. |

Justificativas:

- **Primeiro acesso e guia.**
  - A conta nova leva ao funil, à proposta e ao Pix, e o formulário cria
    o contato sem sair dele.
  - As telas vazias não pedem ao agente o que só o administrador faz.
  - Des 7: do login ao Início, 1,7 s.
- **Início.**
  - O 401 dos agentes e os totais vistos por quem não podia foram
    corrigidos.
  - Prod 7: o Início faz 31 chamadas, com `labels`, `teams` e
    `pipelines` repetidas.
  - Des 7: 1,2 s.
- **Atendimento.**
  - Func 7: criar a negociação pelo painel da conversa funciona, mas
    canais reais não foram testados.
  - Apr e Cons 6: o menu é longo e o visual ainda lembra o produto de
    origem.
  - Des 8: 0,4 s, e abrir uma conversa leva 103 ms.
- **Contatos e empresas.**
  - Visões, colunas, campos e etiquetas em massa funcionam.
  - Des 8: 0,8 s com 3.000 contatos.
- **Negociações e funil.**
  - Prod 9: edição em massa, visões, atalhos e filtro por etapa em
    138 ms.
  - Des 6: o Funil leva cerca de 2,3 s com 1.500 negociações, e a lista
    1,2 s. É a pior medida da fase.
- **Busca global.**
  - Func 9: passou a mostrar negociações na página de resultados,
    respeitando a visibilidade. O Ctrl+K encontra uma negociação em
    161 ms.
  - Cons 7: a ordem das seções difere da ordem das abas.
- **Propostas.** O saldo recebido por Pix aparece, e o produto do
  catálogo preenche nome e preço. Des 8: 0,7 s.
- **Pix.**
  - Pagar pede confirmação, e a cobrança já vem com o recebedor.
  - Apr 7: a confirmação automática exige webhook com HMAC, o que é
    técnico.
- **Financeiro.**
  - Apr 6: a conciliação exige leitura, e só o administrador lança.
  - Int 7: o "aguardando conciliação" confunde quem recebeu o Pix antes
    de existir conta financeira.
  - Des 8: 0,6 s.
- **Produtos.** Criar, buscar por SKU, editar, excluir e usar numa
  proposta funcionam. O formulário não abre mais com erros, e as
  validações estão em português.
- **Agenda.**
  - O término antes do início é avisado no campo e não envia.
  - axe com 0 violações; as ações em toque foram corrigidas.
  - O Google Agenda não foi testado.
- **Consultas.** Mesmo padrão da Agenda, com axe 0. Apr 7: a finalidade
  da tela não é evidente para quem não é de clínica.
- **Central de Ajuda.**
  - Acentos no endereço, portal em pt-BR e datas corretas.
  - Apr 6: fica fora da jornada comercial.
- **Relatórios.**
  - O relatório de vendas respeita "cada agente vê as suas".
  - O mapa de calor está em português, inclusive o resumo para leitor de
    tela.
  - As outras dimensões não foram avaliadas com dados de volume.
- **Equipes, agentes e configurações.**
  - Equipes e papéis estão em português e são encontráveis.
  - Vis 7: as configurações herdam o visual de origem.
- **Agente de IA.** Pausado. Só o texto e a acessibilidade da central
  foram avaliados.

**Melhores módulos:** Negociações e funil (exceto no desempenho com
volume), Busca global e Propostas.

**Piores módulos:** Financeiro (aprendizado e intuitividade) e
Atendimento (visual herdado e canais reais não testados). O Agente de IA
não pôde ser avaliado.

## Qualidades e melhorias

As cinco principais qualidades:

1. **A jornada comercial é íntegra.** Vai da conversa ao Pix e ao
   Financeiro, com as regras de dinheiro testadas e o smoke aprovado em
   produção.
2. **Permissões e isolamento.**
   - O agente só vê o que pode.
   - A visão compartilhada é somente leitura.
   - Na busca, uma negociação de outra conta nunca aparece.
   - Coberto por specs, E2E e smoke.
3. **Português completo.** 264 textos e as datas foram traduzidos, e o
   fuso de datas comerciais foi corrigido.
4. **Produtividade no CRM.** Ctrl+K em 161 ms, visões salvas, edição em
   massa e colunas.
5. **Publicação segura.** CI completo verde, backup restaurado e
   conferido, rollback pronto e smoke sem deixar dados.

As cinco principais melhorias:

1. **Funil com volume (cerca de 2,3 s).** Paginar por etapa no servidor.
   Fica registrado como oportunidade futura.
2. **Financeiro mais fácil de aprender.** A conciliação e o lançamento
   por quem não é administrador.
3. **Atendimento e configurações.** Têm o visual e o menu herdados do
   produto de origem.
4. **Validação real.** Usuários, leitor de tela, aparelho físico e
   canais reais.
5. **Dependências.**
   - Atualizar o jwt para 3.3.1 com as gems de integração, o que remove
     a exceção.
   - Atualizar as ferramentas de lint (domutils).
   - Resolver os alertas médios de build e teste.
   - Reduzir o CLS do Funil (0,18).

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
- **Desempenho (build de produção, laboratório, não é a VPS):**
  - a conta 27 tem 3.000 contatos, 300 empresas, 1.500 negociações, 400
    conversas com 2.400 mensagens, 300 propostas e 600 lançamentos;
  - o primeiro dado aparece entre 0,4 e 1,2 s nas telas principais:
    Atendimento 0,4 s, Financeiro 0,6 s, Propostas 0,7 s, Contatos 0,8 s
    e Início, Negociações e Busca cerca de 1,2 s;
  - do login ao Início, 1,7 s; o Funil leva cerca de 2,3 s;
  - Ctrl+K leva 161 ms, abrir uma negociação 63 ms, filtrar por etapa
    138 ms e abrir uma conversa 103 ms;
  - a tarefa longa máxima é de 132 ms, sem erros;
  - detalhes no registro detalhado, seção "Desempenho com o build de
    produção".
- **Build de produção do frontend:** aprovado em 1 min 59 s no contêiner isolado `eixo-f5-deps`, com `pnpm install --frozen-lockfile`.

## 18. CI e homologação

### CI remoto final

| Execução | Revisão | Resultado |
|---|---|---|
| PR #58 | `9b55ef4915` | tudo aprovado, exceto `audit` (jwt) |
| PR #58 | `1782a2cfeb` | 16/16 aprovados |
| `main`, depois do merge | `9d1bf9db27` | backend, frontend e E2E aprovados |
| PR #59 (axios) | `2393b52f95` | 17/17 aprovados |
| `main`, revisão da tag | `a59d865967` | backend, frontend e E2E aprovados |
| Imagens Docker | `a59d865967` | amd64, arm64 e manifesto aprovados |

Os 16 checks da execução de `1782a2cfeb`:

- RSpec 0 a 7;
- `lint` (ESLint e RuboCop dos arquivos alterados);
- `test` (Vitest);
- `community-edition`;
- `secretary-flow` (E2E);
- `test-build` amd64 e arm64;
- `audit`;
- "Validate PR title".

**Lint PR.** O workflow terminava em `startup_failure` em todas as 90
execuções desde 08/12, porque o GitHub bloqueia `pull_request_target` em
repositórios públicos por padrão. Ele passou a usar `pull_request`
(`236ee045eb`), que dá um token só de leitura e basta para validar o
título. Agora passa. A política da conta não foi alterada, e as falhas
anteriores não foram contadas como aprovação.

**Fusos horários.** Dois testes do `DealCard` falhavam em
America/Sao_Paulo porque a fixture usava a meia-noite UTC, e o
componente mostrava corretamente a data local. A fixture foi corrigida.

A investigação achou um defeito real: a data prevista de fechamento,
que é uma data comercial, aparecia um dia antes no Brasil. Isso foi
corrigido (`a3d91144c2`). Os testes do CRM passam (213/213) em quatro
fusos:

- UTC;
- America/Sao_Paulo;
- UTC+14;
- UTC−11.

### Homologação local (revisão `5ec12f64f3`)

| Verificação | Resultado |
|---|---|
| Vitest completo | 699 arquivos, 6.183 testes, 0 falhas |
| ESLint completo | 0 erros, 724 avisos (o mesmo número da CI do `main`; são chaves i18n dinâmicas e textos crus herdados) |
| RuboCop completo | 3.340 arquivos, 15 ofensas herdadas em 9 migrações e 1 spec que a branch não alterou (a CI só confere arquivos alterados); 0 nos arquivos alterados |
| RSpec completo | 10.483 exemplos, 10 falhas, 147 pendentes |
| Páginas públicas | 211 exemplos, 0 falhas, com assets Vite reais |
| E2E contra o laboratório | telas 7/7, API 1/1, produtividade 9/9, jornada comercial 1/1 |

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

**No momento da publicação, no `main`:**

- **Críticos:** nenhum.
- **Alto:** um, o domutils, que só chega pela ferramenta de lint.
- **Médios e baixos:** 13, em ferramentas de build e teste.
- **`bundle-audit`:** aprovado, com uma exceção registrada.

Os 21 alertas críticos e altos do começo da fase foram fechados como
corrigidos depois do merge.

| Dependência | Gravidade | Versão no `main` | Exposição em produção |
|---|---|---|---|
| vite (GHSA-p4f5-76q4-ffq7, GHSA-587h-7wmj-h5pm) | 2 críticos, 1 alto | 6.4.6 | nenhuma: a imagem serve o bundle compilado |
| papaparse (GHSA-2m3w-6mh6-8j3w) | 2 altos | 5.7.1 | baixa: trava só o navegador de quem importa um CSV hostil |
| cross-spawn, fast-uri, js-yaml, brace-expansion | 1 crítico, 15 altos | corrigidas (overrides) | nenhuma: só nos testes Playwright |
| rubyzip | alto (bundle-audit) | 3.9.0 | média: upload de DOCX e XLSX por administrador |
| action_text-trix | alto (bundle-audit) | 2.1.21 | baixa: o EIXO não usa ActionText |
| pdf-reader | 7 altos (bundle-audit) | 2.17.0 | média: PDF malicioso na base de conhecimento |
| rack-mini-profiler | XSS (bundle-audit) | 5.0.2 | nenhuma: só em desenvolvimento |
| axios (GHSA-6746-99mh-37fc) | alto, aberto depois do merge | 1.21.0 | nenhuma: o painel usa XHR, não o adaptador `fetch` |
| domutils (GHSA-42h4-gpjh-8xhf e 2 médios) | alto, aberto | 3.1.0 | nenhuma: só no `eslint-plugin-html`, fora da imagem |

**Exceção do JWT (GHSA-gp6v-qjfx-hrxc).** Um `nbf` não numérico pula a
checagem de tempo do jwt 2.10.3. A severidade é baixa (CVSS 3.7), e a
correção só existe na 3.3.1.

- A falha foi reproduzida no laboratório.
- Todos os pontos de JWT do EIXO e das dependências foram mapeados. O
  único que verifica tokens de terceiros (`JwtStrategy`) exige `exp` e
  `nbf` numéricos antes da comparação, e por isso recusa o token
  malicioso.
- Testes cobrem `nbf` válido, futuro, texto, vazio, texto numérico, nulo,
  booleano, lista e objeto, `exp` inválido e `nbf` ausente: 67/0.
- A conexão HTTPS não foi considerada mitigação.
- Existe caminho de atualização: jwt 3.3.1 com omniauth-google-oauth2
  1.2, googleauth 1.15 ou mais, signet 0.21 ou mais, twilio-ruby 7.10 ou
  mais e web-push 3.0.2 ou mais. Ele não foi feito agora, porque toca
  login com Google, Google Cloud, Twilio e notificações push, que não
  podem ser validados sem chamadas reais.
- A exceção vale só para esse aviso. Foi revisada em 22/12/2026, a
  reavaliação é até 21/01/2027, e ela sai quando o jwt chegar a 3.3.1.
- Registro completo em [EXCECOES_DE_SEGURANCA.md](EXCECOES_DE_SEGURANCA.md).

Nenhum alerta era explorável em produção, por isso não foi preciso
hotfix.

## 20. Antes e depois

| Indicador | Antes | Depois |
|---|---|---|
| Violações do axe nas 12 telas (390 px, claro) | 5 regras | 0 (nas quatro combinações) |
| Chaves en sem pt-BR no painel | 242 | 0 |
| Chaves en sem pt-BR no backend | 22 | 0 |
| Falhas herdadas da CI do `main` | Line 7, PDF 1, MessageList 5, RuboCop 7, E2E 1 | 0 no CI remoto do `main` |
| Testes Vitest falhando | 5 | 0 (CI remoto verde) |
| Alertas críticos e altos do Dependabot no `main` | 21 | 0 críticos; 1 alto, só no lint |
| Lint PR | `startup_failure` em todas as execuções | aprovado |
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
- **Encerramento e publicação:**
  - busca de negociações: `2464186a34`;
  - módulos com dados: `90b13e9b50`;
  - mapa de calor: `41507a51d7`;
  - Agenda: `27ced4cc1b`;
  - dependências: `f8361064a1`, mais o axios no PR #59;
  - exceção do JWT: `ae12af32b7`;
  - fusos horários: `a3d91144c2`;
  - Lint PR: `236ee045eb`;
  - merges: `9d1bf9db27` e `a59d865967`.

## 23. Limitações

- Não houve usuários reais, aparelho físico nem leitor de tela. As notas
  são heurísticas.
- Canais reais, Pix com banco real, Google Agenda e resposta real do
  agente de IA não foram testados.
- O desempenho foi medido no laboratório, com o build de produção. Na
  VPS só há os tempos de resposta das verificações HTTPS (cerca de
  0,6 a 1,1 s, de fora do Brasil).
- A VPS tem pouca memória livre, e a swap está cheia, mas sem troca
  ativa.
- O produto tem apenas dois papéis: administrador e agente.
- Há uma exceção de segurança temporária, a do jwt.

## 24. Próximos passos

1. Planejar a validação comercial da 0.9.0 em
   [PLANO_0_9_0_VALIDACAO_COMERCIAL.md](PLANO_0_9_0_VALIDACAO_COMERCIAL.md).
   É só um plano: a implementação não começou.
2. Atualizar o jwt para 3.3.1 com as gems de integração até 21/01/2027.
3. Paginar o Funil por etapa no servidor. É uma oportunidade futura, sem
   data.
4. Corrigir os P3 da seção 9.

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
  Continua difícil achar "quem vê cada negociação", no fim dos ajustes.
  A busca global agora mostra as negociações também na página de
  resultados.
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
  de zeros do Rastreamento, o "aguardando conciliação" e o Funil, que
  leva cerca de 2,3 s com volume grande (medido no laboratório).
- **Está pronto para um piloto?** Sim, para um piloto acompanhado com 2
  ou 3 empresas. A beta.20 está publicada e saudável, com o CI verde.
  Para venda sem acompanhamento, não. As notas são heurísticas, e a
  0.9.0 existe para trocá-las por evidência de uso.
- **O que depende de usuários reais:**
  - tempo até a primeira proposta;
  - entendimento da conciliação;
  - uso diário do funil;
  - Pix com banco de verdade;
  - conversas nos canais;
  - percepção de velocidade;
  - uso no celular;
  - leitor de tela.
