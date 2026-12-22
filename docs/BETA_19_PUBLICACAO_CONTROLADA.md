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

## Corte

Registrado após a execução.
