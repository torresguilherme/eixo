# Beta.19 — publicação controlada

Publicação da produtividade comercial (Fase 4). Candidata homologada em
[FASE_4_PRODUTIVIDADE_COMERCIAL.md](FASE_4_PRODUTIVIDADE_COMERCIAL.md).
Código da aplicação igual a `b2a9f074a0`. Os commits posteriores alteram
apenas documentação e roteiros de teste.

## Validação final antes do corte (22/12/2026)

Executada no laboratório CE após religar o Docker Desktop, com dados
fictícios. Logs em `tmp/` na worktree `tmp/fase4-worktree`.

- **Migrações e retorno só da aplicação.** O clone `eixo_f19_rollback`
  partiu de `eixo_f3_visual`, da época da beta.18, com 275 migrações.
  1. O código da beta.18 criou filtros legados de conversa e de contato.
  2. A beta.19 aplicou as duas migrações, chegando a 277. O índice
     `index_custom_filters_on_account_type_visibility` foi criado, sem
     índices inválidos. Os filtros legados ficaram com `shared=false` e
     `lock_version=0`.
  3. A beta.19 criou uma visão de negócios compartilhada, uma visão de
     empresas pessoal e uma visão de contatos compartilhada por outra
     pessoa.
  4. O código da beta.18 rodou sobre o schema novo. Listou, leu, editou,
     criou e removeu filtros sem erro. O enum devolve `nil` para os tipos
     `deal` e `company`, que não aparecem nas listas dela. As visões
     compartilhadas de outras pessoas ficam invisíveis. O bloqueio
     otimista passou a valer também na beta.18 e incrementou a versão na
     edição.
  5. A beta.19, de volta, encontrou as quatro visões intactas, com tipo,
     visibilidade, versão e query.

  Conclusão: o retorno é feito trocando só a imagem e preserva os dados.
  As down migrations não devem ser usadas, porque removeriam `shared` e
  `lock_version` das visões criadas depois do corte. Roteiros em
  `tmp/b19-rollback-*.rb`.
- **RSpec.** 201 exemplos, 0 falhas, em 13 arquivos: visões, edição em
  lote, etiquetas em lote, campos de Contatos, Empresas e Negociações,
  filtros, ações em lote, negociações, catálogo, empresas e contatos.
  Log em `tmp/b19-final-rspec.log`.
- **Vitest.** 84 testes aprovados nas 12 suítes alteradas desde a beta.18.
- **ESLint.** 0 erros e 17 avisos de chave i18n dinâmica nos arquivos
  alterados. Log em `tmp/b19-final-js.log`.
- **RuboCop.** 34 arquivos Ruby alterados, sem ofensas. Log em
  `tmp/b19-final-rubocop.log`.
- **Hooks.** O pre-commit executa `lint-staged` (ESLint em `app/**/*.{js,vue}`)
  e RuboCop nos arquivos Ruby. Os dois equivalentes passaram no
  contêiner. No host Windows falta o Bundler, e a parte Ruby do hook
  termina em `|| true`. O pre-push (`bin/validate_push`) só bloqueia
  `master` e `develop`.
- **Ambiente.** As primeiras tentativas de Vitest, ESLint e RuboCop
  falharam por causa do ambiente: fonte com CRLF em `/candidate-beta19`
  e `node_modules` ligado fora da raiz do Vite. A rodada válida usou
  um export LF (`git -c core.autocrlf=false archive`) em contêiner sem
  rede, com o volume `p13-node_modules`.
- **Chromium.** 10 de 10 cenários aprovados em 5 minutos, no servidor
  local da candidata (`http://127.0.0.1:31634`, que responde como
  0.8.0-beta.19). Foram nove cenários de CRM: visão legada e
  compartilhada na conta, segmento de contato somente leitura para a
  colega, seleção múltipla e filtro, colunas pessoais e compartilhadas,
  edição em lote, editores de Contatos e Empresas, atalhos, etiquetas
  em lote e gravação simultânea da mesma revisão. O décimo foi a jornada
  comercial: conversa, proposta, dois Pix simulados, histórico e
  Financeiro em 390 e 1440 px. Log em `tmp/b19-final-playwright.log`.
- **Smoke de produção.** O `tmp/beta19-smoke.rb` estende o da beta.18 com
  campo de seleção múltipla, filtro por campo e visão compartilhada lida
  por uma colega sem permissão de edição. Cobre também a negativa entre
  contas, a edição em lote com recusa de revisão desatualizada, as
  etiquetas em lote e a busca de empresas. Ele roda numa transação
  revertida e passou no clone fictício.

## Preflight da VPS (22/12/2026, 10h39 BRT)

Produção na beta.18, revisão `4a63458bb1`, nos dois serviços. Rails,
PostgreSQL e Redis estavam saudáveis e o Sidekiq em execução, todos
sem reinícios. O banco tinha 25 MB, 275 migrações e nenhum índice
inválido. A IA estava pausada, sem agentes ativos fora da pausa. As
filas, retentativas e descartes estavam zerados. Havia 2,3 GB de memória
disponível e a swap cheia, sem troca na amostra (`si`/`so` = 0). O disco
estava com 42% de uso. As imagens de retorno da beta.17 e da beta.16
estão presentes, e a da beta.18 está em execução. Log em
`tmp/b19-vps-preflight.log`.

## Push, merge e CI do `main`

- A branch `feat/produtividade-comercial-f4` foi enviada. O `main` saiu de
  `0aff18c36e` e recebeu um merge `--no-ff` em `5bb0b02459`, com árvore
  idêntica à da branch. Por esse merge, o `main` passou a conter também
  as betas 16, 17 e 18, que até então só tinham sido publicadas por tag.
  A tag anotada `v0.8.0-beta.19` aponta para `5bb0b02459`.
- Os hooks rodaram em todos os commits e pushes. O worktree temporário do
  `main` recebeu uma cópia do auxiliar gerado `.husky/_`.
- Primeira execução do CI do `main` com as betas 16 a 19:
  - Frontend: 693 de 695 arquivos aprovados.
    - `MessageList.spec.js` também falha na beta.18 (cinco testes de links),
      portanto é falha herdada.
    - `PipelineReview.spec.js` passava na beta.18 e falhou na beta.19. A
      causa estava no teste: o mock genérico de `useMapGetter` devolvia um
      objeto para `attributes/getDealAttributes`, getter usado pelo novo
      painel de campos personalizados da negociação. O getter real sempre
      devolve lista. Corrigido em `580bfe58ff` e levado ao `main` em
      `5a31119076`. O código da aplicação da tag não mudou.
  - Backend: seis grupos de RSpec passaram e dois tiveram oito falhas:
    sete em `Line::IncomingMessageService` e uma no extrator de PDF do
    Agente de IA. Nenhum desses arquivos mudou desde a beta.18.
  - Lint: sete ofensas em arquivos do Agente de IA da beta.16
    (`knowledge_conflicts_controller.rb` e `retrieval_review_spec.rb`).
  - `audit`: um aviso novo para `action_text-trix` pede a versão 2.1.20
    ou superior.

  Esses três pontos de backend são anteriores à beta.19 e não bloqueiam
  a publicação. Eles ficam para a F5.4.

## Corte (22/12/2026, 11h14–11h19 BRT)

A beta.19 foi instalada na VPS e publicada como
[pré-release](https://github.com/torresguilherme/eixo/releases/tag/v0.8.0-beta.19).
Rails e Sidekiq executam a revisão
`5bb0b024597b49dad6316d122822f3f4f3e1a255`. As imagens vêm do
[workflow 51073629951](https://github.com/torresguilherme/eixo/actions/runs/51073629951)
(amd64, arm64 e manifest aprovados). O alias `sha-5bb0b02` aponta para
o mesmo índice.

| Artefato | Digest |
| --- | --- |
| Índice OCI e alias do commit | `sha256:96e773a3072de93676a234f51a09e28cdaabb0ae1648559cb473e491a30bec26` |
| linux/amd64 na VPS | `sha256:d24b8306bfeaad04b7ad85605b685a5f8972afd1966f8411964bed1d6f3e2b8d` |
| linux/arm64 no GHCR | `sha256:2e7d2f214e3f378d0c236caf0e2d409f3cc18110f4acda706a87fa46ac2b7165` |

- **Backup** em `/opt/eixo-app/backups/beta19-20261222-111448`: dump,
  anexos, configuração dos serviços, `.env` e `stack.conf`. O dump foi
  restaurado em PostgreSQL isolado e as 13 contagens, incluindo
  `custom_filters` e `custom_attribute_definitions`, bateram com o banco
  vivo. Todos os blobs locais estavam no arquivo de anexos, e os hashes
  conferiram.
- **Sequência** do `beta19-deploy.sh`, guardado no diretório do backup:
  1. Conferiu os hashes do backup, a versão `0.8.0-beta.18`, o digest e
     a revisão em execução. Também conferiu a pausa da IA, as filas
     vazias, zero índices inválidos, schema e contagens iguais aos do
     backup e memória disponível acima de 1 GB.
  2. Marcou `eixo-rollback:0.8.0-beta.18`, baixou o digest amd64 e
     conferiu a arquitetura e a revisão gravada na imagem. As únicas
     migrações pendentes eram `20261221021945` e `20261221022034`.
  3. Observou cinco amostras sem atividade de swap e drenou o worker
     com TSTP até ele ficar ocioso.
  4. Rodou a migração uma única vez, num contêiner avulso com a imagem
     nova. Foram 277 migrações, exatamente as duas novas, sem índices
     inválidos. O índice de visibilidade foi criado e nenhuma linha
     existente foi alterada.
  5. Trocou a web, depois o worker (cinco threads), e conferiu a revisão,
     a versão, `RAILS_ENV` e a ausência de processos Node. A configuração
     dos serviços (env, mounts, secrets, configs, command) foi preservada.
  6. Executou o smoke transacional `beta19-smoke.rb`, com saúde, login e
     asset via HTTPS. Atualizou `stack.conf` para `VERSAO=0.8.0-beta.19`
     e `VERSAO_ANTERIOR=0.8.0-beta.18`.
- **Smoke de produção** (`BETA19_SMOKE_OK`), com registros fictícios
  numa transação revertida e filas em memória. Cobriu login,
  atendimento, contato, negociação, proposta, Pix, Financeiro, empresas,
  catálogo, configurações, contexto, histórico e referências. Também
  cobriu campo de seleção múltipla, filtro por campo, visão compartilhada
  lida pela colega e recusa da edição da colega, edição em lote com
  revisão desatualizada recusada, etiquetas em lote, busca de empresas e
  isolamento entre contas. As contagens antes e depois foram idênticas
  (`1/3/3/25/0/0/0/0/6/0/0/0/0`).
- **Pós-corte, 60 s depois.** A API respondeu `0.8.0-beta.19` via HTTPS,
  a saúde respondeu `woot` e o asset compilado retornou 200. Rails estava
  saudável e Sidekiq em execução, ambos sem reinícios. Havia 277
  migrações, zero índices inválidos, IA pausada e filas, retentativas e
  descartes zerados. A memória disponível era 2,5 GB, sem atividade de
  swap. O Chromium carregou o login de produção em 1440 px claro e
  390 px escuro, sem erros de console.

Logs locais na worktree da Fase 4: `tmp/b19-vps-preflight.log`,
`tmp/b19-vps-backup.log`, `tmp/b19-vps-deploy.log`,
`tmp/b19-vps-postcheck.log`, `tmp/beta19-digests.json` e
`tmp/b19-prod-login-*.png`.

## Retorno operacional

A VPS conserva `eixo-rollback:0.8.0-beta.18`, correspondente ao digest
`ghcr.io/torresguilherme/eixo@sha256:efccf8715938b2ec3bd8adcbb8a59f559dc9cf7b18c9e53a52806d1d2fb41855`.

Em incidente, volte Rails e Sidekiq a esse digest e **não reverta as
migrações**. A beta.18 opera sobre o schema da beta.19, como validado no
clone `eixo_f19_rollback`. As visões criadas na beta.19 ficam preservadas
e voltam a aparecer quando a beta.19 for reinstalada. Depois da
convergência, ajuste `stack.conf` e confira HTTPS, filas e a pausa da IA.

Restaurar o backup só se justifica num incidente de integridade, e isso
descarta o que foi gravado depois do corte. Siga o
[procedimento de retorno da beta.17](BETA_17_PUBLICACAO_CONTROLADA.md#retorno-operacional).
