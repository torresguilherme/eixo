# Fechamento da prontidão comercial — candidata 0.8.0-beta.26

O rastreamento vigente usa GitHub Issues e Pull Requests. Os registros datados abaixo
retratam o estado da auditoria no momento de cada rodada.

A auditoria de continuidade e o build canônico posterior estão registrados em
[Prontidão comercial do EIXO CRM](PRONTIDAO_COMERCIAL_9_10.md).

**Atualização de 28/12/2026.** A seção N registra a imagem final desta rodada. As seções anteriores preservam o histórico e identificam as revisões ensaiadas.

**Decisão em 26/12/2026:** a beta.25 continua em produção. A beta.26 é uma
candidata local em validação. A demonstração restrita da jornada fictícia segue
viável. Divulgação ampla, admissão de empresas e cadastro público permanecem bloqueados.

| Pergunta | Decisão |
| --- | --- |
| Pode ser divulgado? | A divulgação pública aguarda o fechamento da beta.25 no GitHub e no site, com política verdadeira e verificação após publicação autorizada. |
| Pode ser demonstrado? | Sim, em ambiente isolado com dados fictícios, baixa Pix simulada e IA pausada. |
| Pode receber empresas piloto? | Ainda não. Faltam SMTP no ambiente do piloto, regressão completa de autorização, integridade e recuperação e o aceite dos limites de segurança. |
| Pode abrir cadastro público? | Não. A oferta hospedada continua com cadastro fechado. Entrega de e-mail, termos, recuperação e fluxo autônomo precisam de homologação. |
| O que falta? | Fechar os bloqueadores da tabela abaixo, completar os testes restantes e obter as autorizações operacionais específicas. |
| O que pode esperar? | Integrações opcionais de bancos e canais, IA automática, refinamentos visuais e otimização de funis grandes que excedam o perfil admitido no piloto. |

## Comparação e origem

- **Produção:** `/api` responde 0.8.0-beta.25. A tag anotada aponta para
  `b0744f152f9f64fba565c04aed9ea53f6ad0f44c`, revisão da main remota e da imagem
  registrada no PR #70. A resposta pública não informa o SHA efetivamente em memória na VPS.
  [API](https://app.eixocrm.cv/api) · [Tag](https://github.com/torresguilherme/eixo/tree/v0.8.0-beta.25) ·
  [Registro de produção](https://github.com/torresguilherme/eixo/pull/70).
- **Inconsistência pública reproduzida:** faltava a Release da beta.25. O workflow diário
  falhou nessa dependência, enquanto README, home, Novidades e `versao.json` ainda exibiam beta.21.
  A última estável é 0.7.3. O roteiro especial de corte deixou o encerramento para depois.
  [Execução do workflow](https://github.com/torresguilherme/eixo/actions/runs/51978493903) ·
  [Releases](https://github.com/torresguilherme/eixo/releases).
- **Git:** trabalho no worktree da branch `audit/prontidao-comercial-eixo-20261226`,
  com `31cc21392d`, `ccf09f6960` e `fd411f841c` preservados. Os PRs #63, #65 e #66
  seguem como rascunhos de IA independentes. O checkout original permanece na branch de IA
  com as duas edições que já existiam.
- **Nota:** beta.25 publicada **5,9/10**, com a escala e os nove pesos da
  [auditoria executiva](AUDITORIA_PRONTIDAO_COMERCIAL_EIXO.md). A nota da candidata depende da
  evidência ainda pendente. **8,5/10** permanece a meta do piloto.
- **Base da cobertura:** 85/170 resultados, **50,0%**. Das 85 ações avaliadas,
  47 foram aprovadas integralmente (**55,3%**), 30 com ressalvas e oito reprovadas.
  As restantes incluem 74 não testadas, dez com dependência externa e uma experimental.
  [Matriz original](auditoria-prontidao-comercial/MATRIZ.csv) ·
  [98 capturas](auditoria-prontidao-comercial/capturas) ·
  [Oito pareceres originais](auditoria-prontidao-comercial/agentes).

## A. Segurança e privacidade

- Política e página de exclusão revisadas no site local. A política descreve HTTPS,
  mascaramento das telas, a fase de cifragem desligada no hospedado e o escopo dos tokens
  fora da cifra. Mostra a natureza não oficial do WhatsApp por QR, o papel dos webhooks e a
  disponibilidade da IA registrada. O Chromium abriu política, exclusão e jornada a 390 e 1440 px.
- Pix em laboratório usa rotas dedicadas no Traefik, filtro de caminhos e parâmetros do
  Active Record, filtragem na trilha de erro e exclusão dos eventos de tracing do Sentry.
  A rota de pagamento público envia `no-store` e `no-referrer`. Em Traefik 3.3.7 e Rails
  com nível DEBUG, cinco valores fictícios tiveram zero ocorrências nos logs do Rails e
  contêiner de proxy. O log de controle comum continuou presente. Lograge, transporte simulado
  do Sentry e coletor OTLP local foram exercitados. A validação do ingress compartilhado,
  APM externo, arquivos históricos e cabeçalhos de logs em produção permanece pendente.
- O token de callback por cobrança aparece no detalhe administrativo autorizado. O segredo
  de assinatura e a URL Bacen aparecem na configuração administrativa. CSV financeiro e eventos
  comerciais revisados não incluem esses tokens. Um link de pagamento compartilhado pode
  permanecer no histórico e em exportações autorizadas da conversa.
- O achado histórico do laboratório usou tokens fictícios. Antes de decidir sobre substituição,
  o proprietário deve identificar rotas afetadas, janela temporal, retenção e pessoas com acesso
  aos logs, mantendo os valores fora do relatório. Se houver exposição Bacen confirmada, planejar
  troca autorizada do segredo e atualização do endpoint no provedor. Se houver exposição de
  links de pagador, avaliar revogação ou reemissão preservando o histórico financeiro. Manter
  a retenção normal e restringir acesso aos arquivos.
- **Fase 2:** o registro indica gravação cifrada desligada. A disponibilidade das chaves e
  o cofre da VPS aguardam conferência autorizada. Credenciais de canais, segredos de assinatura
  e tokens usados em chamadas externas precisam de leitura posterior. Tokens pessoais, de
  consulta pública e de callback por cobrança podem migrar para verificação por resumo quando
  o contrato de exibição, reemissão e compatibilidade estiver definido. A chave de assinatura
  Bacen permanece recuperável. A migração atual não transforma esses tokens de busca.
  [Runbook de cifra, backup, restauração e rollback](CRIPTOGRAFIA_CREDENCIAIS.md).
- A auditoria de dependências sinalizou cinco avisos do Puma 7.2.3, resolvidos no lockfile
  com 7.2.5 sem alteração das dependências transitivas. O `pdf-reader` ainda tem aviso de
  alta severidade sem release corrigida. O uso identificado está na extração de conhecimento
  do agente de IA, caminho que fica fora do piloto. O SimpleCov também foi sinalizado no
  grupo de teste. A CI de segurança segue aberta até disposição desses avisos.
  [Puma 7.2.4](https://github.com/puma/puma/releases/tag/v7.2.4) ·
  [Puma 7.2.5](https://github.com/puma/puma/releases/tag/v7.2.5) ·
  [PDF](https://github.com/yob/pdf-reader/security/advisories/GHSA-ch63-h7wf-rxf2) ·
  [SimpleCov](https://github.com/simplecov-ruby/simplecov/security/advisories/GHSA-v34c-wjr3-v6v9).

## B. Acesso e operação

- **SMTP:** laboratório isolado com capturador local. A caixa fictícia e o navegador foram
  usados para confirmação e redefinição de senha. A captura também recebeu aviso
  administrativo e notificação operacional. A entrega do ambiente do piloto está pendente.
- **O que o proprietário precisa fornecer:** provedor SMTP já contratado ou conta existente
  autorizada a enviar, host, porta, método de autenticação, modo TLS, remetente e caixa de
  validação sob seu controle. Inserir senha de aplicação ou credencial no ambiente seguro.
  Se o provedor exigir, autorizar SPF, DKIM e DMARC do domínio escolhido. Configurar
  `TERMS_URL` e `PRIVACY_URL` para as páginas do serviço. Depois de autorização específica,
  validar chegada de convite, confirmação, recuperação e aviso na caixa controlada, abrir
  os links, testar expiração e registrar horário e resultado sem conteúdo sensível.
- **Recuperação:** dump de banco e tar do storage em volumes separados de destino, Rails e
  Sidekiq reiniciados com Postgres e Redis independentes. Foram restaurados nove tenants
  fictícios, 28 usuários, 13.112 contatos, 2.456 conversas, 6.539 negociações, sete propostas,
  dez cobranças, onze lançamentos, uma automação e um anexo. Após o reinício, o Chromium
  autenticou a Casa Ipê, localizou Marina Ribeiro e recuperou o conteúdo do anexo da conversa.
  Uma mensagem fictícia enfileirada depois da retomada levou o worker a aplicar a etiqueta
  `visita-tecnica`. O primeiro HTTP 200 veio em 25,7 s e ainda tinha `data_services: failing`.
  A seção de retomada registra a separação entre liveness e a prontidão de banco e fila.
  Jobs que já estavam enfileirados, Redis persistido, storage remoto e Evolution exigem outro ensaio.

## C. Confiabilidade comercial e financeira

- Uma proposta preparada para envio continua em rascunho até existir confirmação de envio
  no canal, aceite do SMTP ou registro explícito de compartilhamento manual. A mera geração
  do link segue sem efeito no estado. A abertura pública anônima não identifica quem visualizou.
  Aceite, recusa, expiração e cancelamento precisam preservar os estados terminais.
- Para a Casa Ipê, o cálculo de referência permanece R$ 18.000,00 em proposta
  (2 × R$ 8.490,50 + R$ 1.019,00), entrada de R$ 5.000,00, restante de R$ 13.000,00,
  despesa de R$ 349,90 e estorno parcial de R$ 100,00. O saldo esperado é R$ 17.650,10
  antes do estorno e R$ 17.750,10 depois dele. A [jornada da beta.25](auditoria-prontidao-comercial/JORNADAS.md)
  contém a trilha e as capturas anteriores.
- O piloto mantém baixa manual com administrador. A permissão de confirmação financeira
  permite a conciliação de um Pix já pago. A baixa manual no próprio Pix e a leitura
  da visão financeira geral são permissões distintas. Vendedor opera pagamentos vinculados
  ao negócio dentro da política de visibilidade. A matriz completa de leitura e escrita
  por papel, concorrência entre usuários e estorno simultâneo segue necessária.

## D. Cobertura, experiência e desempenho

- As 170 linhas originais e os pareceres divergentes ficam preservados. Regressões de
  componente, operações pela API e navegação por persona são evidências diferentes.
  As dependências de integração continuam identificadas.
- O seletor de responsável fica dentro de um `label`. Ao clicar numa opção, a propagação
  era interrompida, mas a ação padrão do rótulo ainda podia reativar o botão. O seletor passa
  a cancelar a ação padrão, fechar e devolver o foco ao botão. Escape fecha primeiro a
  lista. A correção tem teste de regressão de seleção e Escape.
- O funil carrega até 20 páginas de 25 negociações em sequência e repete contagem e
  montagem de dados de cartão por página. A base anterior mediu medianas de 705 ms e
  4.275 ms em contas de 30 e 5.000 negociações. O limite de 500 cartões e o filtro aplicado
  aos cartões carregados precisam ser explícitos ao admitir contas maiores.
  [Método e resultados de base](auditoria-prontidao-comercial/DESEMPENHO.md).

## E. Demonstração, piloto e publicação

**Demonstração de cinco minutos.** Na Casa Ipê Interiores fictícia, comece por Marina Ribeiro
pedindo orçamento de cozinha e instalação. Mostre caixa de entrada e histórico, abra a
negociação vinculada e a proposta de dois itens, confira o aceite e mostre os Pix fictícios
de R$ 5.000,00 e R$ 13.000,00. Abra o Financeiro para explicar as entradas, a despesa e o
estorno. Use o catálogo de marcenaria para explicar de onde vêm valores e itens. O ambiente
de retomada usa a imagem beta.25 e os dados restaurados. Para a apresentação da candidata,
reexecutar com a imagem final e revisar as capturas antes do uso público.

**Piloto de duas ou três PMEs.** O perfil inicial é uma equipe pequena de atendimento
e venda consultiva, com operação manual disponível e um administrador identificável.
Antes de convidar, assinar o escopo, escolher canal homologado e acordar suporte,
responsabilidade pelos dados, backup, RPO e RTO. Após os bloqueadores, criar acesso
controlado, validar os convites, testar importação de contatos com amostra consentida,
configurar caixas, operadores e catálogo e treinar do primeiro atendimento à baixa Pix.
Manter IA automática desligada, Pix manual e acompanhamento do proprietário. Testar
exportação de contatos, histórico e financeiro antes da entrada. Combinar com cada empresa
quem recebe os arquivos e como solicitar encerramento e exclusão.
[Checklist da auditoria](auditoria-prontidao-comercial/CHECKLISTS.md).

| Bloqueador de aceite | Condição para avançar |
| --- | --- |
| Divulgação | Aprovar o texto operacional, encerrar a beta.25 ou a versão autorizada, revisar site/release/badges/changelog e obter a conferência pública verde. |
| SMTP do piloto | Obter configuração autorizada e testar entrega e uso dos links na caixa controlada do proprietário. |
| Segurança | Validar matriz de isolamento e permissão, disposição dos avisos de dependências, redação no ingress efetivo, backup e ativação de cifra se aprovada. |
| Jornadas essenciais | Confirmar envio/aceite, baixa manual e simulada, exportação e concorrência na imagem final. Resolver P0 e P1 que afetam essas jornadas. |
| Recuperação e release | Concluir rollback e ensaio com a imagem final, completar a matriz e obter CI verde. |
| GitHub | Associar o ticket exigido pelo AGENTS.md antes de abrir o PR em rascunho. |

Depois do aceite, confirmar versão e revisão, executar o teste de fumaça e o
[encerramento da publicação](PUBLICACAO.md). Registrar a Release, o resultado da
checagem e o ponto de rollback antes de divulgar. Manter cadastro fechado até uma
decisão de abertura independente.

## F. Retomada da auditoria

O worktree `eixo-auditoria-comercial` já estava na branch `audit/prontidao-comercial-eixo-20261226`.
O HEAD era `278cbb9abe`, sem mudanças no índice, com 40 arquivos rastreados alterados e sete
arquivos ainda não rastreados. Os commits anteriores preservados incluem `fd411f841c` (auditoria
e evidências), `02f73e608c` (conferência pública), `e14c92f8eb` (seletor) e `278cbb9abe` (lock do Puma).
A matriz original contém 170 registros e os oito pareceres permanecem em `agentes/`.

| Área | Evidência e revisão | Pendência |
| --- | --- | --- |
| Publicação | A API pública informou beta.25, Postgres e Redis em `ok`. A conferência leu 81 links, confirmou imagem disponível e estável 0.7.3 e falhou por release beta.25 ausente, versões antigas no README e site e link de boas práticas inacessível. Os nove testes locais dos scripts passaram. `3d0ef40e07` vincula o encerramento à versão no início e no fim da conferência. | Criar a release beta.25 e sincronizar somente em uma etapa de publicação autorizada. |
| Pix e financeiro | Playwright `secretary-flow`: 1/1 no laboratório interno 34938, imagem `b2afb3a50ed8` que declara beta.25. Dois HTTP 200, cobrança paga e um único lançamento de R$ 250,50. O processo anterior de carga do esquema e cinco arquivos de RSpec de finanças/credenciais encerrou com código 0 segundo os eventos Docker. `83082efb59` registra o teste Playwright e a rechecagem da chave de estorno sob lock. | Validar a regressão de estorno e repetir na imagem final. Verificar o ingress e o coletor de produção antes de declarar encerrada a proteção dos logs. |
| Propostas e seletor | `846c95d122` consolida a transição após envio e a origem pública para compartilhamento. Dois arquivos focados de Vitest passaram (sete testes antes do novo teste de origem). Chromium como vendedora fictícia viu o problema de foco na instância 34948 com asset `dashboard-B4a1fUC_.js`; o vínculo desse asset à correção está pendente. Copiar o link e reabrir proposta fictícia preservou Rascunho. | Repetir com assets e worker da candidata. A revisão automática bloqueou a ação persistida de marcar Enviada no laboratório 34948. |
| Prontidão | `c44ff27ec8` separa `/health` do gate de publicação. Em laboratório isolado com imagem parcial `48f546a8d4a7` (beta.25 no `/api`), falha de banco e de Redis rejeitaram o gate; o Rails manteve o mesmo ID e zero reinicializações. A recuperação liberou o gate e web e worker subiram em reinício controlado. `6091064b8a` corrige falso negativo do pool frio medido até sem proxy. | Repetir na imagem final com a nova verificação de conexão. O gate cobre HTTP, banco e Redis. Fila ainda exige um job de fumaça de Sidekiq. |
| Restauração | Na bancada isolada, uma tarefa fictícia persistiu após reinício de Redis. Um dump de 678.365 bytes restaurado em outro Postgres produziu a empresa fictícia esperada. Ao voltar, Sidekiq processou a tarefa apenas na origem. Um ensaio anterior recuperou anexo e conversa da Casa Ipê. | Atualização e rollback completos no Swarm local, restauração de armazenamento remoto e componentes opcionais. O script comum atual produz dump SQL; o plano de publicação precisa cobrir também os anexos. |
| Acesso e SMTP | `1cae7c4c54`. Foram recuperados três resultados do RSpec anterior: 90 exemplos com dois erros e seis pendentes em uma execução, 90 exemplos sem falhas e seis pendentes na revisão mais rápida, e seis exemplos de MFA sem falhas. O artefato local `invite-acceptance-result.json` registra convite capturado e aceito. `invitation-result.json` registra primeiro login com senha. | A identificação da imagem final e a entrega no relay autorizado do piloto seguem pendentes. |
| Dependências e CI | `7e422ff343` ajusta o mínimo de Puma ao 7.2.5 do lock. Contêineres legados ainda trazem Puma 7.2.3 e não provam execução da atualização. A verificação de CI do PR #70 é de outra revisão e contém falha em `audit`. | Validar build com Puma 7.2.5. Leitura de PDF ainda é alcançável por administradores de tenant com o recurso disponível mesmo com a IA automática pausada. Tratar o aviso de PDF e verificar a migração de SimpleCov. |
| Linear e PR | `AGENTS.md` exige ticket. O plugin Linear está disponível para conexão e não está instalado nesta sessão. | Confirmar ticket real antes de abrir PR em rascunho. O PR deve ligar o ticket a este relatório e incluir teste pela UI para responsável, proposta, acesso e pelo laboratório para recuperação. |

A limpeza local removeu 12 proxies parados com camadas graváveis abaixo de 50 KB cada.
O cache de build com mais de 14 dias devolveu 0 B. Uma bancada nova liberou cerca de 148 MB
ao remover seus próprios cinco contêineres depois do ensaio. Foram preservados os volumes e
backups, inclusive o dump fictício no diretório `tmp/` do checkout original. O contêiner histórico
`eixo-f42-dev` tem uma cópia de trabalho própria de 16,4 GB e foi preservado para evitar perda de alterações.

A referência continua **85/170** ações avaliadas na beta.25, com **47 aprovações**, **30 ressalvas**
e **8 reprovações**. Entre as ações restantes, 74 não foram executadas, dez têm dependência
externa e uma é experimental. Os ensaios deste registro não mudam retroativamente os resultados
da beta.25 nem constituem uma pontuação da imagem final da candidata.

**Próxima ação.** Fechar os resultados do build local iniciado em `6091064b8a` e da suíte Node 24.
Depois validar RSpec/RuboCop, executar as jornadas na imagem correspondente e vincular o resultado
às linhas da matriz. Antes de qualquer deploy autorizado, conferir migrações, rollback, restauração e
bloqueadores de dependência.

## G. Segurança, rollback e validação por revisão

- `0312b49c7b` atualiza SimpleCov de 0.22.0 para 1.3.3 e remove os formatters separados que
  passaram a vir na própria gem. O Bundler reproduziu o lock com `bundle lock --local` e a
  execução Ruby 3.4.13 produziu e conferiu `coverage/coverage.json` para uma fonte fictícia.
  O consumo por um serviço externo de cobertura segue sem ensaio nesta rodada.
- A auditoria do lock com Puma 7.2.5 e SimpleCov 1.3.3 deixou somente `pdf-reader` 2.17.0, sem
  patch upstream. Como o upload e o job de extração são alcançáveis com a IA automática
  pausada, `0312b49c7b` também remove o leitor, bloqueia novas fontes PDF e recusa
  reprocessar o PDF já armazenado. O conteúdo histórico indexado permanece disponível.
  A geração de propostas em PDF continua usando Prawn.
- O lock atual passou em `bundle-audit check` com a base `61b180c61f9129e9428c13ad5eb0518305d17294`.
  `pnpm audit --json` retornou zero avisos. A CI remota da candidata ainda não existe.
- `578e772dbb` impede gravar a versão como atual antes de migrar, iniciar e confirmar a prontidão.
  O script de atualização passou com SSH e Docker simulados. Falta de backup, falha de migração
  e rollback do Swarm mantiveram o registro anterior. Atualização e `--voltar` bem-sucedidos
  gravaram as versões corrente e anterior esperadas.
- Restauração da Casa Ipê em banco Docker próprio com `pg_restore --exit-on-error`. A revisão
  `67ecd44b9b` do código candidato rodou `rails db:migrate` e inicializou em modo de produção.
  Depois a imagem de rollback `eixo-lab:0.8.0-beta.25` abriu o mesmo banco. Ambas leram nove
  empresas fictícias, 28 usuários, 2.456 conversas, sete propostas, dez Pix, onze lançamentos
  e um anexo. Não há migração própria da candidata entre a base publicada e esta branch.
  Esse ensaio valida a leitura após troca de revisão em banco isolado. O failover real do Swarm,
  storage remoto e Evolution ficaram fora dele.
- No Node 24.22.1, o Vitest completo anterior contou 6.335 aprovados e uma falha no teste Shopify.
  O seletor passou a declarar `type=button` e o teste selecionava o primeiro botão desse tipo
  em vez de Cancelar. `91d339f7be` seleciona o rótulo e verifica se o diálogo fechou. A rodada
  focada na revisão corrigida passou 28 testes em cinco arquivos. Uma nova rodada completa
  foi iniciada com a correção.
- A limpeza descartou também quatro contêineres parados de instalação e auditoria, com
  **126.885.888 bytes** de camadas graváveis. O lock gerado no contêiner antigo ficou guardado
  em `%TEMP%/eixo-b26-acesso-gems-resolved.Gemfile.lock`. As cópias históricas `eixo-f42-dev` e
  `eixo-b19-static` têm árvores próprias de código e storage, então seguem preservadas.

### Rascunho para abertura do PR

Corrige o fechamento da publicação, evita registrar uma proposta como rascunho após envio
confirmado e preserva a consistência financeira em reenvios. Separa prontidão de liveness,
reforça a proteção dos tokens Pix e corrige os avisos de dependências tratados nesta rodada.

**Como verificar.** Em ambiente fictício, selecionar um responsável por clique e teclado, enviar
uma proposta pela conversa, conferir o estado e aceitar pelo link público. Confirmar o mesmo Pix
duas vezes simultaneamente e conferir lançamento único. Convidar uma pessoa de teste, confirmar
a conta e recuperar a senha. Simular indisponibilidade de banco e fila e confirmar a recuperação
sem reiniciar o processo web por perda transitória de dependência.

**Closes.** Preencher somente com o ticket do Linear confirmado. O ticket e o PR devem vincular
este relatório. A revisão completa e a configuração autorizada de SMTP continuam como critérios
antes de receber empresas.

### Relação com a matriz de 170 ações

As linhas abaixo se referem ao [CSV original](auditoria-prontidao-comercial/MATRIZ.csv),
contando o cabeçalho. A matriz registra a baseline da beta.25. Esta tabela reúne apenas a
evidência recuperada ou reexecutada que pode mudar a classificação de uma linha.

| Linhas | Nova evidência | Situação na candidata |
| --- | --- | --- |
| 4–5, 10 | O site e o README públicos ainda mostram a beta.21. A API mostra beta.25 e falta a release correspondente. O site local já contém o texto corrigido. | Aguardando publicação autorizada e conferência pública. |
| 17–19, 27 | Cadastro fechado no hospedado. Captura SMTP e Chromium registraram confirmação, convite, primeiro login e recuperação fictícios. | Fluxos de laboratório evidenciados. Entrega externa pendente. |
| 89–90 | A correção de transição após envio tem regressões no serviço, job e mailer. Copiar o link preservou Rascunho no navegador do laboratório. | Envio completo pela UI da candidata e entrega SMTP externa pendentes. |
| 104–105 | Callbacks simultâneos no laboratório beta.25 passaram. Redação de tokens em Rails, Traefik, Lograge, Sentry e OTLP foi ensaiada anteriormente de forma isolada. | Reexecutar na revisão da candidata e conferir o ingress efetivo após autorização. |
| 116 | Nova regressão registra o reaproveitamento do mesmo estorno após o lock. | Cenário com dois operadores e exportação final pendentes. |
| 157–160 | Banco e anexo restaurados e comparados com o checksum armazenado. A beta.26 local migrou a cópia e a beta.25 abriu a mesma base. Redis reteve uma tarefa fictícia até a volta do Sidekiq. | Cobertura parcial. Faltam failover real, storage remoto e Evolution. |
| 164 | A matriz histórica contém evidência parcial. A regressão de autorização financeira cobre permissões delegadas e fronteira por conta em RSpec. | Falta reexecutar a matriz ampla de isolamento no navegador. |

Os testes de frontend na revisão com o ajuste de Shopify concluíram **726 arquivos e 6.336 testes**
sem falhas no Node 24.22.1. ESLint encerrou sem erros, com seis avisos no frontend e oito avisos no
cenário Playwright. O primeiro RSpec focado registrou 287 exemplos, quatro falhas e uma pendência de MFA.
Três falhas de página Pix eram falta de manifesto Vite no contêiner. A falha de conciliação vinha de
uma receita automática criada pelo próprio fixture. `460602a75b` ajusta o fixture e as duas ocorrências
do RuboCop. A repetição utiliza o manifesto pré-compilado e a base de testes isolada.

### Condições de publicação

1. Concluir a verificação da imagem candidata e dos bloqueadores de piloto. Vincular PR em rascunho ao
   ticket real e verificar a CI na revisão apresentada.
2. Antes de autorizar um corte, verificar backup de banco e anexos, ensaiar restauração, definir o ponto de
   rollback e confirmar a configuração efetiva do SMTP e da pausa da IA.
3. Com autorização, o operador valida a imagem e a revisão, faz o corte e executa fumaça de web, banco,
   Redis e Sidekiq. Só então encerra com `deploy/encerrar-publicacao.sh` e registra os resultados de API,
   release, README, site e links. Se preservar beta.25 for o objetivo, a mesma conferência encerra
   a beta.25 sem anunciar a candidata. Um rollback também requer a conferência pública.

## H. Registros verificados ao final da retomada

- **RSpec e lint Ruby.** `2f474d5ca7`: 287 exemplos, zero falhas, incluindo o cenário MFA com
  chaves fictícias. RuboCop aprovou 41 arquivos. As falhas iniciais das páginas Pix foram resolvidas
  ao fornecer o manifesto Vite ao laboratório. A regressão financeira confirmou o contrato
  vigente: delegar conciliação concede também leitura de financeiro. Exportação e baixa manual
  continuam separadas. Nenhuma mudança de política foi necessária para esse teste.
- **Frontend.** Vitest no Node 24.22.1 aprovou 726 arquivos e 6.336 testes. No Chromium, o
  componente atual dentro de um formulário real fechou a lista com clique, devolveu foco ao
  botão, manteve o diálogo aberto no primeiro Escape e fechou no segundo. Os assets do dashboard
  também foram compilados localmente no Node 24. O teste isolado da UI não salva negociações.
- **Pix na candidata local.** Rails e Sidekiq do código de `67ecd44b9b` iniciaram na rede interna.
  A API informou beta.26, Postgres e Redis em `ok`. O Playwright passou 1/1 nessa bancada, com
  dois callbacks HTTP 200 e exatamente uma receita paga de R$ 250,50. Nenhum callback foi
  enviado a um provedor externo.
- **Anexo e rollback.** O arquivo do tar fictício correspondeu ao checksum guardado na base
  restaurada. A leitura de banco por beta.25 após a migração do código beta.26 preservou as
  contagens registradas na seção anterior.
- **Build Docker.** O Dockerfile oficial concluiu para `578e772dbb` em Linux amd64, com
  manifesto `sha256:4cea4829995f2e0b76930f28399e2e485e0de2796862e7d5399fcc2d5f5c0e55`.
  O histórico de build inclui dez avisos de sintaxe preexistente do Dockerfile. A imagem local
  da revisão `2f474d5ca7` foi iniciada depois do RSpec para repetir a fumaça no pacote exato.
- **Docker.** A remoção das quatro execuções descartáveis após preservar logs liberou mais
  **920.633.344 bytes** de camadas graváveis. A operação foi por nome, sem apagar volumes.
- **PR.** A consulta pelo head da branch retornou lista vazia. Falta acesso ao Linear ou
  indicação de um ticket relacionado. O rascunho está na seção G.

A aprovação de piloto depende da validação do SMTP autorizado, da jornada restante de propostas
no navegador, do ingress real e de um ensaio de recuperação compatível com as integrações
oferecidas. A divulgação institucional depende do encerramento público da versão no ar.
A cobertura e a nota da beta.25 seguem como a referência histórica. A rodada da candidata
ainda não tem evidência suficiente para recalcular a nota pelos nove pesos originais.


## I. Retomada e revisão do pacote

- Worktree `eixo-auditoria-comercial`, branch `audit/prontidao-comercial-eixo-20261226`. O HEAD recuperado era `2f474d5ca7510b1dd4f373415deebd443d338242`. Fora deste documento, duas alterações preexistentes de finais de linha em snapshots foram preservadas. Não havia arquivos não rastreados nem mudanças no índice.
- O build que parecia interrompido terminou em `qrqkivzaj6at5bec4skiucb0o`. O índice local é `sha256:f725dccfd27fa4a21a4d1d28b04dd9d188eb2544c6a6e4ad6e011420220aff16`, e o manifesto amd64 é `sha256:a8ec17c30f90ef455a7860f150b077dce6f7dd82b82bd4ef0bbf8e881ec57cca`. A imagem gravou esse HEAD em `/app/.git_sha`; `/health` e `/api` responderam HTTP 200, versão 0.8.0-beta.26, banco e fila em `ok`. O web e o worker usam esse digest sem montar código. O build `578e772dbb` continua histórico.
- Os logs recuperados confirmam 287 exemplos RSpec e 41 arquivos RuboCop em `2f474d5ca7`. O Vitest completo passou 6.336 testes em 726 arquivos na árvore de frontend equivalente antes do ajuste de PDF desta retomada. O arquivo de estado do Playwright anterior registra sucesso sem identificar o cenário, então a evidência isolada não certifica a suíte.
- `91543dad7a` fecha uma lacuna de PDF. A restrição precisa aparecer ao subir, substituir e reprocessar. A ingestão registra a recusa de bytes PDF, preserva a revisão pronta anterior e ignora repetição de um job para revisão já pronta. A imagem histórica beta.25, examinada localmente, contém `pdf-reader` 2.17.0. O advisory alto informa versões afetadas até 2.17.0 e nenhuma versão corrigida. O risco é esgotamento de CPU ao extrair texto de um PDF não confiável. Nenhum arquivo de exploração foi criado ou executado. [Advisory](https://github.com/yob/pdf-reader/security/advisories/GHSA-ch63-h7wf-rxf2).
- A leitura pública confirmou beta.25 no app, beta.21 no site/README e HTTP 404 para a Release da beta.25 na API do GitHub. A conferência inspecionou 81 links e registrou a URL de boas práticas do WhatsApp inacessível. Os nove testes de publicação passaram. O diretório de plugins confirmou Linear disponível para conexão, ainda sem instalação. A consulta do PR pela branch retornou vazia.
- Próxima ação exata. Conferir o build de `91543dad7a` em `%TEMP%/eixo-b26-official-91543dad7a.log`, o Vitest e o RSpec focado de mesmo sufixo. Os quatro shards completos da revisão anterior são `eixo-b26-full-0` a `eixo-b26-full-3`. A cópia do dump da Casa Ipê está no Postgres dedicado `eixo-b26-fechamento-pg` e o tar foi extraído no volume `eixo-b26-fechamento-storage`. Iniciar web e worker com o novo digest nessa rede interna para executar migração, fumaça, jornadas, perda de banco e fila e rollback.

### Reativação de PDF

Manter a restrição até existir uma versão corrigida pelo mantenedor ou um extrator mantido com avaliação equivalente. Antes de reativar, auditar a dependência e confirmar cobertura contra regressões, limites de CPU, memória e tempo e isolamento do processamento em relação ao worker principal. Ensaiar upload, substituição, versões antigas, fila e retomada com arquivos benignos em laboratório. Reprocessar arquivos existentes somente por solicitação explícita e com a versão corrigida. Até lá, usar DOCX, XLSX, CSV, texto simples ou Markdown. A geração de propostas usa Prawn.


### Pacote refeito após a regressão de revisão

A rodada de `91543dad7a` encontrou a ordenação ascendente já aplicada pela associação. Acrescentar `order(number: :desc)` mantinha a primeira ordenação e fazia o worker ignorar a revisão nova em fontes com histórico. `40a2697ceaafce98596ff0cebd054ff4afe26960` substitui essa ordenação nos caminhos de ingestão, reprocessamento e inclusão. O motivo de recusa de bytes PDF no teste de extração acompanha o novo código `pdf_disabled`.

O RSpec de `91543dad7a` teve 289 exemplos e cinco falhas. Duas expuseram a regressão de ordenação e a asserção antiga. Três eram das páginas Pix porque o Vite tentou invocar pnpm no ambiente Ruby de teste. A primeira tentativa de lint, por arquivo CRLF, indicou as quebras de linha do arquivo exportado e uma ofensa real de complexidade em `perform`. O novo pacote de teste usa o snapshot LF do commit, manifesto pré-compilado e `VITE_RUBY_AUTO_BUILD=false`. O RSpec completo está dividido em oito grupos do snapshot final. Quatro grupos preliminares com Redis compartilhado foram substituídos antes de usar seus resultados.

A suíte Vitest passou 6.336/6.336 em 726 arquivos com Node 24.22.1 após executar no worktree com suas dependências, na mesma árvore de frontend de `40a2697cea`. A primeira execução a partir do clone temporário, com `node_modules` vinculado, falhou na resolução de dependências. Os 15 arquivos JS/Vue da mudança passaram no ESLint com oito avisos e zero erros. Novo `pnpm audit` dos locks da candidata retornou zero alertas e `bundle-audit` atualizado para `61b180c61f9129e9428c13ad5eb0518305d17294` informou zero vulnerabilidades.

A imagem intermediária `91543dad7a` restaurou o login e o anexo da Casa Ipê em Chromium. A jornada HTTP passou com proposta de R$ 18.000,00, endereço inválido preservando Rascunho, envio interno confirmado, aceite, PDF da proposta, Pix simultâneo gerando receita única de R$ 5.000,00, saldo de R$ 13.000,00 quitado, despesa de R$ 349,90, estorno concorrente único de R$ 100,00, cancelamento e exportação. A comparação em memória encontrou zero tokens de callback nos logs Rails. Esses caminhos serão repetidos no pacote `40a2697cea`. O trabalho no GitHub segue local. Os PRs #63, #65 e #66 permanecem abertos em rascunho, com seus heads consultados em leitura.

**Retomada.** A imagem `eixo-b26-audit:40a2697cea` usa o Dockerfile oficial. O log está em `%TEMP%/eixo-b26-official-40a2697cea.log`. A bancada fica na rede interna `eixo-b26-40a`, proxy de loopback na porta 34977. Os resultados de Chromium, financeiro, SMTP e recuperação ficam em `%TEMP%/eixo-b26-40a/`. O RSpec focado e Ruby lint escrevem `%TEMP%/eixo-b26-focused-40a2697cea.log`. Os quatro primeiros shards finais chamam-se `eixo-b26-40a-full-0` a `-3` e os quatro restantes `eixo-b26-40a-shard-4` a `-7`. Cada resultado completo é gravado em `/tmp/rspec-result.json` no contêiner correspondente.


## J. Evidências confirmadas e cobertura

- **Revisão de aplicação** `40a2697ceaafce98596ff0cebd054ff4afe26960`. Commits posteriores são documentação. O RSpec focado executou 289 exemplos, com zero falhas. RuboCop passou em 43 arquivos. Vitest passou em 726 arquivos e 6.336 testes no Node 24.22.1, com frontend idêntico entre `91543dad7a` e `40a2697cea`. ESLint completo em checkout LF terminou com zero erros, 791 avisos e 3.022 arquivos. A primeira execução em CRLF falhou por finais de linha. Os locks da candidata passaram nas duas auditorias. A exceção documentada de JWT `GHSA-gp6v-qjfx-hrxc` continua no arquivo de configuração e deve ser reavaliada até 21/01/2027. Não houve auditoria independente dos pacotes do sistema da imagem.
- **Playwright em 91543dad7a.** Secretária API e Continuidade Comercial passaram. Sete testes falharam. O roteiro de vendedor não encontrou o estado vazio esperado. Onboarding, login e criação de caixa tiveram falhas de rota ou carregamento. O teste de contato não recebeu as variáveis E2E de login. Houve 19 pulados e seis não executados. Parte da suíte exige fixtures adicionais. Não há aprovação do conjunto. O log e o JSON estão em `%TEMP%/eixo-b26-fechamento/`.
- **Casa Ipê em 91543dad7a.** Login e download do anexo após restauração no Chromium. HTTP e Sidekiq confirmaram a proposta de R$ 18.000,00, a recusa de endereço inválido ainda em Rascunho, Enviada após a mensagem interna, aceite e geração de PDF. A jornada liquidou R$ 5.000,00 e R$ 13.000,00 em lançamentos únicos. Também criou despesa de R$ 349,90, estorno concorrente único de R$ 100,00, cancelamento e download CSV. O callback da entrada respondeu duas vezes HTTP 200, com zero tokens fictícios literais no log Rails. A alteração posterior de código é restrita ao conhecimento e tem regressões específicas. A execução integral na imagem final segue identificada separadamente.
- **Publicação e privacidade.** O site local abriu em 320, 390, 768, 1024, 1440 e 1920 px. Canonical e metadado Open Graph estavam presentes. Termos, exclusão, privacidade e boas práticas abriram localmente. Em produção, as três primeiras páginas retornaram 200 e boas práticas retornou 404. A política pública ainda afirma cifragem dos tokens. O texto local corresponde ao registro operacional da etapa desligada. [Roteiro de regularização](PUBLICACAO.md).
- **Docker.** Preservados volumes, backups, imagens históricas, serviços existentes, bancos e PRs experimentais. O acumulado recuperado permanece aproximadamente **1,2 GB**. A primeira tentativa oficial em `40a2697cea` perdeu o daemon durante a compilação Vite. Depois de o Docker voltar sem reinício assistido, iniciou-se a repetição com as execuções pesadas em etapas. A primeira bateria RSpec completa em oito bancos perdeu o carregamento do esquema por timeout/cancelamento. Ela não é evidência de suíte verde nem de falha de comportamento.

### Matriz retomada

A [matriz beta.26](auditoria-prontidao-comercial/MATRIZ_BETA_26.csv) conserva os 170 IDs da
[matriz beta.25](auditoria-prontidao-comercial/MATRIZ.csv) e discrimina revisão, escopo e ressalvas.
A rodada histórica registrou 85/170 resultados e 47 aprovações integrais, ou 55,3% das executadas.
Nesta retomada, há 50/170 ações com alguma execução verificável, **29,4%**, incluindo evidência
compatível de laboratório e leituras públicas explicitadas por linha. Onze dessas ações não tinham
resultado anteriormente. A cobertura cumulativa entre as duas rodadas é **96/170 (56,5%)** e não
representa execução do pacote final.

| Classificação na retomada | Ações |
| --- | ---: |
| Aprovada | 19 |
| Aprovada com ressalvas | 29 |
| Reprovada | 2 |
| Não executada | 106 |
| Dependente de integração externa | 11 |
| Temporariamente indisponível | 3 |
| Total classificado | 170 |

Classificação **170/170 (100%)**. Aprovação integral **19/50 (38,0%)** das ações com execução na
retomada. Incluindo ressalvas, **48/50 (96,0%)**. Há casos com cobertura parcial por perfil, variante,
canal ou ambiente. As 106 não executadas nesta retomada incluem linhas com resultado histórico,
que continua no CSV original.

| Prioridade | Situação |
| --- | --- |
| P0 | Nenhum demonstrado. Evidência incompleta de concorrência, isolamento, restauração e CI mantém a verificação aberta. |
| P1 | SMTP do piloto sem entrega homologada, política hospedada incompatível com o registro da cifra, redação Pix no ingress/APM pendente, PDF alto presente no pacote antigo e suspenso na candidata. Faltam aceites de recuperação no ambiente alvo e isolamento amplo. |
| P2 | Release beta.25 ausente, metadados públicos desatualizados, roteiro de vendedor pendente, avisos de lint, limites de funil e lacunas de usabilidade documentadas nos achados originais. |
| P3 | Nenhum achado novo classificado. Os ajustes de acabamento seguem subordinados ao escopo e às evidências da auditoria original. |


## K. Imagem final e ensaios na revisão exata

- **Pacote local** `eixo-b26-audit:40a2697cea`, Linux amd64. Índice OCI `sha256:905efd0bc30267c8304485303263c0f4edafd6b54b72c3f0d19938fe5512c768`, manifesto amd64 `sha256:a00661feb34ac19d9f8d3539cb35d79556e0cb34122c9c88d56663c13a3b93a5`. O build oficial foi concluído na segunda tentativa e preservou os dez avisos de sintaxe do Dockerfile. O rótulo OCI e `/app/.git_sha` conferem com `40a2697ceaafce98596ff0cebd054ff4afe26960`. O processo web e o Sidekiq usam o mesmo índice sem montar código. Ambos rodaram na rede interna `eixo-b26-40a`. `/api` informou `0.8.0-beta.26`. O manifesto Vite tem 272 entradas, 279 arquivos referenciados e zero ausências. O dashboard retornou HTTP 200, e a imagem inclui entradas para widget, SDK, portal e Pix.
- **Casa Ipê exata.** Na cópia independente do dump, `db:migrate` terminou com código 0. O Chromium autenticou, recuperou o anexo da conversa e abriu a automação restaurada. A jornada financeira HTTP repetiu a proposta de R$ 18 mil, o envio interno e o aceite, R$ 5 mil de entrada com dois HTTP 200 concorrentes e única receita, R$ 13 mil de saldo, despesa de R$ 349,90, estorno concorrente único de R$ 100,00, cancelamento e exportação. A comparação em memória retornou zero ocorrências de tokens Pix nos logs Rails. A verificação do ingress real e APM continua pendente. O ensaio concorrente usou a mesma chave de idempotência e o mesmo perfil administrador.
- **Dois tenants.** A API recusou leitura financeira, exportação, contatos, propostas, consulta de mensagens e escrita financeira cruzadas. A mesma sessão perdeu acesso depois da revogação. A concessão de conciliação permitiu leitura financeira e não autorizou escrita arbitrária ou exportação. A exportação foi liberada e removida com sua permissão própria. O caminho padrão de baixa manual continua administrativo conforme a regressão Ruby.
- **Recuperação.** Durante falha de Postgres, `/health` respondeu 200 e o gate rejeitou a prontidão. Uma requisição a `/api` atingiu o timeout Rack de 15 s e outra registrou banco em `failing`. O Postgres levou cerca de dois minutos para sincronizar e concluir a recuperação no host que também executava os testes. Rails manteve ID e zero reinícios. Com Redis parado, `/health` respondeu 200 e `/api` marcou fila em `failing`. Após reiniciar Redis, os dois jobs de conhecimento que aguardavam Sidekiq continuavam na fila. O worker do pacote final leu somente o texto permitido, recusou bytes PDF mesmo com nome .txt, preservou o arquivo da nova revisão e o conteúdo já pronto. A verificação de bytes do anexo restaurado correspondeu ao checksum no banco, e a credencial fictícia do canal continuou disponível. Web, Postgres, Redis e Sidekiq voltaram à operação. Não se mediu RPO/RTO do ambiente do piloto.
- **Rollback de aplicação.** A imagem beta.25 `b2afb3a50ed8` com SHA `b0744f152f9f64fba565c04aed9ea53f6ad0f44c` abriu a mesma cópia migrada, usando outro banco lógico de Redis. Liveness, prontidão, login HTTP, leitura da conversa com anexo e lançamentos passaram. O Swarm real, storage remoto e Evolution continuam fora desse ensaio. O rollback não habilitou um worker antigo para consumir PDF.
- **SMTP e cadastro.** Na imagem final, a captura SMTP recebeu a confirmação, o convite, o link de recuperação e o alerta administrativo. O Chromium usou a confirmação, o convite e a redefinição. O cadastro público permaneceu fechado. A regressão confirma resposta equivalente e trabalho de derivação de senha para contas existentes e novas. A equivalência de latência ponta a ponta ainda precisa ser medida antes de abrir cadastro. O relay externo precisa do host, porta, modo TLS, remetente autorizado, autenticação se exigida e caixa de recepção controlada. Priorizar o relay já incluído no serviço de e-mail ou na VPS, conferir a precedência das configurações e validar entrega e links. [Checklist SMTP](auditoria-prontidao-comercial/ACESSO_E_SMTP_BETA_26.md).

### Comparação comercial

| Dimensão | Peso | Beta.25 publicada | Beta.26 candidata | Evidência da diferença |
| --- | ---: | ---: | ---: | --- |
| Qualidade funcional | 20% | 6,5 | 7,0 | Proposta saiu do rascunho após envio, aceite e operação após restauração. |
| Segurança e privacidade | 15% | 5,0 | 5,5 | Máscara Pix no Rails, restrição PDF, isolamento financeiro amostral e política local corrigida. Ingress e estado público pendentes. |
| UX/UI | 15% | 6,5 | 6,75 | Foco corrigido e layout institucional local; testes UI preexistentes ainda têm lacunas. |
| Confiabilidade financeira | 15% | 7,5 | 8,0 | Baixas parciais, idempotência, estorno, cancelamento e exportação no pacote exato. |
| Onboarding | 10% | 4,0 | 4,5 | Captura e uso de convite, confirmação e redefinição. Entrega do piloto pendente. |
| Desempenho | 10% | 6,0 | 6,0 | Mesmas restrições de volume, sem nova comparação de desempenho comercial. |
| Integrações | 5% | 4,0 | 4,0 | Integrações reais continuam fora do aceite. |
| Documentação e suporte | 5% | 6,0 | 6,5 | Roteiro de envio, recuperação, regularização, trava de publicação e reativação PDF. |
| Apresentação comercial | 5% | 5,0 | 5,0 | Inconsistências públicas ainda abertas. |
| **Total ponderado** | **100%** | **5,9/10** | **6,3/10** | Nota comercial de evidência, sujeita às lacunas da matriz. |

| Decisão | Beta.25 publicada | Beta.26 local |
| --- | --- | --- |
| Divulgação institucional | Aguarda regularização da release, site, README e política. | Aguarda publicação autorizada e a conferência da versão no ar. |
| Demonstração | Sim, com roteiro assistido no laboratório fictício. | Sim, no laboratório isolado, com os limites de PDF, IA e integrações descritos. |
| Piloto acompanhado | Pendente. | Pendente de SMTP real, CI e aceite operacional dos bloqueadores P1. |
| Cadastro público | Fechado. | Fechado. |
| Uso comercial sem acompanhamento | Pendente. | Pendente. |
| Versão 1.0 | Pendente. | Pendente. |


## L. Fechamento da candidata local

**Pacote de referência** `eixo-b26-audit:4764f48d7e` em Linux amd64, com o SHA
`4764f48d7ed46b96c3e3b0b8ba910f8e2827c449` no rótulo OCI e em `/app/.git_sha`.
O índice OCI é `sha256:23093d3e75c24e2737ea5e513ac44dd289dc794ac0760ced4f65683f3fbe119a`
e o manifesto amd64 é `sha256:8b4b05b664453ce0225a2636a997816a079d2e02f7d42e70ba7bae110209bfc5`.
O pacote oficial anterior, `40a2697cea`, permanece preservado como referência intermediária.
Entre ambos, mudaram quatro arquivos de teste e a documentação. A árvore da aplicação e os locks
são idênticos. Os testes específicos modificados, a fumaça, as jornadas de vendedor e Casa Ipê e
os ensaios operacionais abaixo usam o pacote mais recente ou seu snapshot de testes.

- **Fumaça e correlação.** A API da porta local 34982 informou beta.26, Postgres e Redis em ok. Rails e Sidekiq usam o mesmo índice. Vite conferiu 272 entradas, 279 arquivos e zero ausências. Migração, login, conversa, anexo, automação, envio e aceite de proposta, Pix parcial e integral, concorrência, estorno, cancelamento e exportação foram repetidos no pacote final. O cenário Secretária voltou a passar com dois callbacks simultâneos e um único lançamento de R$ 250,50. O caso de estorno sobre receita verificou saldo de R$ 17.550,10. A rodada histórica estornou uma despesa, operação de sentido inverso. A amostra com ambos os estornos ficou em R$ 17.650,10.
- **PDF e SMTP.** A imagem final usa Puma 7.2.5 e não contém `pdf-reader`. A beta.25 de rollback contém a gem 2.17.0. A candidata bloqueia upload e reprocessamento de PDF, inclusive no worker após reinício de Redis, preservando dados e aceitando texto benigno. A captura SMTP confirmou convite, verificação, recuperação, redefinição e alerta administrativo. A proposta enviada por SMTP de captura mudou para Enviada e trouxe PDF anexo. Um relay recusado preservou Rascunho no pacote intermediário com a mesma árvore da aplicação. A entrega em produção e a equivalência temporal ponta a ponta do cadastro permanecem pendentes. Cadastro público fechado.
- **Falhas e retorno.** Na imagem final, `/health` permaneceu HTTP 200 com Postgres parado e a verificação de prontidão excedeu o limite de cinco segundos. Depois de iniciar o banco, a prontidão voltou. Com Redis parado, liveness continuou e a API marcou a fila em failing. Ambos os jobs pendentes persistiram, Sidekiq consumiu os dois e Rails manteve o mesmo ID e zero reinícios. A comparação dos bytes do anexo restaurado com checksum e a leitura da credencial fictícia passaram. A beta.25 informou banco em failing quando reaproveitou a conexão anterior à queda de Postgres. Após reiniciar apenas o contêiner de rollback, essa imagem abriu o banco atualizado, autenticou e leu conversa com anexo e lançamentos. Nenhuma troca foi feita fora do laboratório.
- **RSpec.** Os quatro grupos do snapshot `40a2697cea` executaram **11.002 exemplos**. A rodada teve 14 falhas de ambiente e duas pendências do módulo Enterprise ausente na edição CE. Os 14 casos que falharam foram rechecados no snapshot `4764f48d7e` junto com três casos do mesmo conjunto, **17/17**. As falhas iniciais foram Bash ausente na imagem Alpine de teste, DNS de example.com indisponível na rede interna mesmo com HTTP simulado, e FRONTEND_URL ausente no spec Shopify. O teste isolado recebeu Bash e os dois specs passaram a configurar seus insumos. O conjunto focado anterior passou 289/289. RuboCop do snapshot final passou em 45 arquivos.
- **Frontend.** Vitest passou **6.336 testes em 726 arquivos** no Node 24.22.1, com árvore de frontend idêntica. ESLint completo passou em 3.022 arquivos, zero erros e 791 avisos. O lint dos dois roteiros Playwright alterados tem zero erros e dez avisos. As primeiras rodadas Playwright tiveram falhas de fixtures, limites do proxy e asserções inadequadas. Com os ajustes, **34 cenários distintos passaram**. O roteiro completo do vendedor passou no pacote final quando o proxy passou a encaminhar WebSocket. A repetição da Secretária API também passou na imagem final.
- **Auditorias.** Nove testes dos scripts de publicação, auditorias Ruby e npm passaram nos locks. A exceção de baixa gravidade do JWT `GHSA-gp6v-qjfx-hrxc` continua documentada. O advisory alto do PDF permanece registrado para a beta.25. Auditoria do sistema operacional da imagem e validação do ingress/APM efetivo continuam pendentes. O registro da hospedagem mantém a etapa 2 de cifra desligada. Nenhuma ativação foi feita.


### Cobertura consolidada

| Resultado na retomada | Ações |
| --- | ---: |
| Aprovada | 39 |
| Aprovada com ressalvas | 66 |
| Reprovada | 2 |
| Não executada nesta retomada | 50 |
| Dependente de integração externa | 10 |
| Temporariamente indisponível | 3 |
| Total | 170 |

A [matriz de fechamento](auditoria-prontidao-comercial/MATRIZ_BETA_26.csv) tem **170/170 classificações**.
Houve execução total ou parcial em **107/170 (62,9%)** nesta retomada, com contexto de HTTP, Chromium,
regressão automatizada ou leitura pública em cada linha. Aprovação integral foi **39/107 (36,4%)**.
Com ressalvas, a taxa foi **105/107 (98,1%)**. Somadas à baseline histórica, as execuções cobrem
**143/170 (84,1%)** ações distintas. **27** ainda estão sem execução registrada em ambas as rodadas.
Os limites de evidência, as ações de integração e as temporariamente indisponíveis permanecem explícitos.
A nota comercial de **6,3/10** da candidata e **5,9/10** da beta.25 publicada usa os pesos da seção K.

### Operação, PR e retomada

- **Estado comercial**. Demonstração assistida local aprovada. Divulgação institucional, piloto acompanhado, cadastro público, uso comercial autônomo e versão 1.0 seguem sem aceite. Os problemas P1 são SMTP do piloto, política pública incompatível com o registro de cifragem, PDF da beta.25, validação do ingress/APM e a aceitação operacional do escopo piloto. Sem P0 demonstrado e sem P3 novo confirmado.
- **Docker**. Aproximadamente **1,2 GB** recuperados no acumulado anterior. Imagens da produção, rollback, candidatas, volumes, n8n, backups, bancos e laboratórios foram preservados. Não houve limpeza adicional nesta retomada.
- **PR preparado**. Título proposto `fix(beta): fechar bloqueadores da candidata 0.8.0-beta.26`. Descrição proposta na seção G, acrescida da suspensão do PDF e da preservação da revisão indexada. Teste pelo navegador em ambiente fictício com envio de proposta, aceite, dois Pix e retomada operacional. O registro operacional e os resultados ficam neste documento. O bloco `Closes` depende do ticket real do Linear. O plugin está disponível, com conexão pendente. Nenhuma CI remota foi atribuída à candidata. Os PRs #63, #65 e #66 seguem intactos.
- **Publicação preparada**. Regularizar primeiro a informação pública da versão beta.25 em uso, com a tag existente, pré-release, README, site, changelog e checagem de links e conteúdo da política. O procedimento está em [PUBLICACAO.md](PUBLICACAO.md). As [notas da beta.26](release-notes/v0.8.0-beta.26.md) e o changelog permanecem locais até o corte autorizado.
- **Ponto exato para continuidade**. Worktree `eixo-auditoria-comercial`. Branch `audit/prontidao-comercial-eixo-20261226`. Candidata executável `4764f48d7e` e imagem da seção L. Bancada final `eixo-b26-4764-web` e `eixo-b26-4764-worker` no proxy de loopback 34982. Capturas e logs em `%TEMP%/eixo-b26-4764/` e `%TEMP%/eixo-b26-40a/`. Os quatro relatórios iniciais do RSpec completo são `rspec-shard-0.json` a `rspec-shard-3.json` na segunda pasta. A rechecagem está em `rspec-rechecked-4764.json`. Usar o ticket autorizado do Linear para o PR e a CI da revisão apresentada. Continuar a matriz pelas linhas sem execução e validar o relay, o ingress e a recuperação no ambiente piloto autorizado antes de convidar uma empresa.


## M. Retomada em 28/12/2026

O HEAD recuperado era `45d2c87fe5`. O build reportado como interrompido já estava concluído.
A imagem da seção L, `4764f48d7e`, voltou a iniciar na bancada original e respondeu beta.26,
Postgres e Redis em `ok`. Os quatro relatórios RSpec, a rechecagem de 17 exemplos, o log do build
e as jornadas de vendedor e Secretária foram recuperados. Os dois snapshots com alterações apenas
de fim de linha permanecem fora dos commits.

A consulta de 28/12 ao mantenedor encontrou uma correção publicada em 27/12. `pdf-reader`
**2.18.0** corrige o advisory alto `GHSA-ch63-h7wf-rxf2` (CVE-2026-159134) e os avisos
`GHSA-8pfq-4m37-x9h7` e `GHSA-gw54-prvv-3882`. A beta.25 usa 2.17.0 e permanece afetada.
A suspensão foi adequada quando aplicada. A revisão `0386bd33475cee9fabb006458a87e0784390eeaa`
fixa a dependência corrigida, restaura a importação de texto de PDF e mantém a seleção da última
revisão e a proteção contra repetir uma tarefa concluída. A reextração é manual para arquivos
já armazenados. O worker faz a detecção por conteúdo. A atividade automática de IA segue pausada.
[Advisory](https://github.com/yob/pdf-reader/security/advisories/GHSA-ch63-h7wf-rxf2) ·
[Changelog do leitor](https://raw.githubusercontent.com/yob/pdf-reader/v2.18.0/CHANGELOG).

A API pública informou beta.25, o site informou beta.21, e a API de releases retornou 404 para
a beta.25. A consulta pelo head do PR retornou lista vazia. O plugin Linear continua disponível
para instalação, sem conexão nesta sessão. O roteiro de regularização da seção L continua válido.

**Ponto de retomada.** Build oficial `eixo-b26-audit:0386bd3347` em execução. Log em
`%TEMP%/eixo-b26-official-0386bd3347.log`. Os ensaios da revisão e snapshots de teste ficam em
`%TEMP%/eixo-b26-0386/`. A bancada nova usa a rede interna `eixo-b26-40a`, a cópia Postgres
`eixo_b26_0386_restore`, a cópia de armazenamento `eixo-b26-0386-storage`, Redis dedicado
e loopback 34983. O teste RSpec usa outro Postgres e outro Redis. A limpeza por nomes grava o
inventário, a lista de remoções e os logs em `%TEMP%/eixo-b26-docker-cleanup-20261228/`.


### Segunda correção de dependência

A base Ruby Advisory DB `7737a8abc8ddce851098c502e4050683ef1fd113` encontrou três avisos para
Nokogiri 1.19.7 (`GHSA-6hw9-9f4r-6qjx`, `GHSA-gqcm-cgjr-rj43` e `GHSA-m2m9-x8hc-cr69`).
O portal e a importação do Intercom usam o parser HTML5. `c25f0292c1428df3ef0256171e184b4d63f3b1fe`
atualiza apenas as quatro variantes de plataforma de Nokogiri para 1.19.8. Ruby e pnpm retornaram
zero avisos nos locks resultantes, considerando a exceção JWT já registrada. A auditoria não
abrange o sistema operacional da imagem. O build oficial de `0386bd3347` foi interrompido em
favor do build com as duas correções. O pacote anterior completo, `4764f48d7e`, segue armazenado.
[Advisory HTML5](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-gqcm-cgjr-rj43).

**Ponto de retomada atualizado.** A revisão a empacotar e homologar é `c25f0292c1`.
Log do build em `%TEMP%/eixo-b26-official-c25f0292c1.log`, relatórios em `%TEMP%/eixo-b26-c25/`.
O dump fictício foi restaurado no contêiner Postgres dedicado `eixo-b26-0386-pg`. Rails e Sidekiq
usam a mesma rede interna, Redis dedicado e proxy 34983. A bateria Ruby tem snapshot LF e banco
de teste descartável em memória, separado da restauração e da produção. ESLint passou com
zero erros e 791 avisos em 3.021 arquivos do dashboard, cuja árvore é idêntica à da revisão do lock.

A limpeza retirou 27 contêineres de teste encerrados do escopo beta.26, com logs arquivados.
As camadas graváveis medidas somaram 9.007.357.952 bytes, cerca de 9,0 GB adicionais e
10,2 GB acumulados com a rodada histórica. Nenhum dos volumes do inventário inicial desapareceu.
A cifra segue desligada no registro operacional. A nota e o parecer da seção L continuam aplicáveis
como comparação comercial de evidências até o fechamento das reexecuções.

### Descrição atualizada para o PR

A beta.26 corrige a transição de propostas enviadas, a conciliação concorrente e o retorno da
aplicação após indisponibilidade de banco ou fila. Atualiza os leitores PDF e HTML e preserva
documentos e revisões anteriores da base de conhecimento. O roteiro de publicação passa a conferir
a versão em produção e as informações públicas antes do anúncio.

**Como verificar.** No laboratório fictício, enviar e aceitar uma proposta, registrar uma entrada
Pix simulada duas vezes em paralelo e conferir um único lançamento. Restaurar banco e anexo,
entrar como operador e retomar o atendimento. Importar um PDF benigno com texto e conferir a
revisão indexada. Convites e recuperação usam SMTP de captura.

**Closes**

Preencher com o ticket Linear confirmado e vincular este relatório. CI remota e homologação
do ambiente piloto continuam como critérios de aceite.


### Revisão candidata em homologação

O RSpec focado de `c25f0292c1` executou 580 exemplos. A única falha foi a asserção nova de
ingestão PDF, que chamou `ready?` em um modelo com estado armazenado em string. O commit
`5a9e35c453429c9cd1d870ee30fd4756e192ba85` corrige o teste para ler esse estado. A aplicação,
o schema e os locks são idênticos em relação a `c25f0292c1`. O build oficial com o SHA corrigido
é `eixo-b26-audit:5a9e35c453`, com log em `%TEMP%/eixo-b26-official-5a9e35c453.log`.
A bancada e os resultados da rechecagem continuam em `%TEMP%/eixo-b26-c25/`.

Vitest completo com Node 24.22.1 e o `TZ=UTC` do projeto passou 6.336/6.336. A tentativa com
Node 26 registrou 84 falhas e um erro fora de exemplo. A rodada com Node 24, sem `TZ=UTC`,
registrou 24 falhas em cenários de data e fuso. RuboCop do snapshot LF passou em 42 arquivos.
Uma execução inicial com CRLF tinha indicado oito ocorrências de final de linha.

A limpeza por nomes removeu mais 13 contêineres de teste encerrados após arquivar logs. A soma
desta sessão até esse ponto é 12.456.480.768 bytes de camadas graváveis. O inventário confirma
os 14 serviços ativos antes da limpeza e todos os volumes preexistentes.


## N. Homologação local de 28/12/2026

### Imagem e ambiente

| Campo | Resultado |
| --- | --- |
| Revisão executável | `5a9e35c453429c9cd1d870ee30fd4756e192ba85` |
| Imagem | `eixo-b26-audit:5a9e35c453`, Linux amd64 |
| Índice OCI | `sha256:dcbd3a433d1afec293d7d0801bf9965ebcc164bfc35d7d37abf532c5ebc61612` |
| Manifesto amd64 | `sha256:a35d8976da4d6edda1f65aad24adbc562819dedaf9b686ae90722b0f81a99aca` |
| Identidade em execução | O rótulo OCI, `/app/.git_sha` e o digest de Rails e Sidekiq correspondem à imagem. `/api` informou `0.8.0-beta.26`. |
| Assets | 272 entradas e 279 arquivos referenciados pelo Vite. Zero arquivos ou importações ausentes. Dashboard aberto pelo Chromium. |
| Dependências instaladas | `pdf-reader` 2.18.0, Nokogiri 1.19.8 e Puma 7.2.5. O build oficial concluiu com dez avisos preexistentes de sintaxe e avisos de tamanho de chunks do Vite. |

O Docker Desktop estava desligado. Após iniciá-lo, a fumaça foi executada na rede interna
`eixo-b26-40a`. Postgres e Redis da candidata usam os contêineres isolados `eixo-b26-0386-pg`
e `eixo-b26-0386-redis`. Rails e Sidekiq usaram `eixo-b26-0386-web` e `eixo-b26-0386-worker`,
com proxy `127.0.0.1:34983`. O restore usou dump e armazenamento fictícios. Não houve mudança de
imagem ou parâmetros na produção.

### Resultados verificados

- **RSpec completo.** O snapshot `c25f0292c1` executou **11.005 exemplos**, com **duas falhas e duas pendências**. A aplicação e os locks são idênticos aos de `5a9e35c453`. A asserção incorreta de estado do PDF foi corrigida e a bateria de conhecimento da revisão final passou **49/49**. A expectativa de um intervalo de uma hora oscilou para 3.602 s sob carga. O exemplo passou **3/3** quando repetido isoladamente no snapshot final. As duas pendências são do módulo Enterprise ausente nesta edição. O focado de 580 exemplos teve a mesma falha de asserção de PDF. Os relatórios integrais e as rechecagens ficam em `%TEMP%/eixo-b26-c25/`.
- **Frontend e publicação.** Vitest **6.336/6.336**, em 726 arquivos, usando Node 24.22.1 e UTC. ESLint do escopo completo de `pnpm eslint` cobriu **3.022 arquivos, zero erros e 791 avisos**. RuboCop **42 arquivos sem ocorrências** no snapshot de aplicação e rechecagem limpa do spec corrigido. Os nove testes de publicação passaram. Auditoria pnpm retornou zero avisos. Ruby Advisory DB `7737a8abc8ddce851098c502e4050683ef1fd113` retornou zero, considerando a exceção JWT de baixa gravidade `GHSA-gp6v-qjfx-hrxc`. A auditoria do sistema operacional da imagem segue pendente.
- **Casa Ipê na imagem exata.** Proposta de R$ 18.000,00, endereço inválido preservando Rascunho, envio confirmado mudando para Enviada, aceite e geração de PDF. A captura SMTP confirmou a transição após envio aceito. A recusa de conexão do relay fictício preservou Rascunho. Dois callbacks concorrentes retornaram HTTP 200 e produziram uma receita de R$ 5.000,00. O saldo de R$ 13.000,00 foi liquidado em receita única. Despesa de R$ 349,90, estorno concorrente de R$ 100,00, cancelamento e exportação CSV passaram. Zero ocorrências literais dos tokens fictícios nos logs Rails verificados. O ingress e APM de produção seguem pendentes.
- **Permissões e isolamento.** Dois tenants, leitura, conciliação de Pix já pago, exportação e escrita foram verificados na API. A revogação de privilégios passou na mesma sessão. O vendedor opera pagamentos vinculados ao negócio conforme a política de visibilidade. Marcar Pix manualmente como pago segue reservado ao administrador. O cenário Secretária confirmou callbacks idempotentes e o lançamento único fictício de R$ 250,50.
- **Restauração e retorno.** Migração, login, conversa, automação e download do anexo passaram na cópia restaurada. Com Redis parado, `/health` respondeu 200 e `/api` excedeu o limite de oito segundos da sonda. Após reiniciar Redis, Sidekiq leu os dois trabalhos persistidos e indexou PDF de texto e TXT. Com Postgres parado, liveness continuou 200 e readiness falhou. Após recuperação, banco e fila voltaram a `ok`, com o mesmo contêiner Rails e zero reinícios. O checksum do anexo e a leitura da credencial fictícia conferiram. Chromium voltou a autenticar e a abrir a conversa restaurada. Após aguardar o boot do contêiner de rollback, a beta.25 autenticou e leu conversa, anexo e financeiro sobre o banco migrado.
- **Acesso e SMTP.** Convite, confirmação de e-mail, recuperação, redefinição e alerta administrativo passaram com o relay de captura. A unificação do cadastro iguala a resposta e o trabalho de derivação de senha para endereço novo e existente. A equivalência temporal ponta a ponta segue sem comprovação. Cadastro público fechado. O piloto precisa do relay autorizado e de uma caixa de teste controlada, com remetente, host, porta, TLS e autenticação no web e no Sidekiq. Priorizar a cota de uma conta ou relay existente. Conferir SPF, DKIM e DMARC quando exigidos, possíveis configurações antigas no Super Admin e os destinos públicos de termos e privacidade. A entrega real continua pendente. [Configuração detalhada](auditoria-prontidao-comercial/ACESSO_E_SMTP_BETA_26.md).
- **PDF e cifra.** A importação de PDFs de texto está disponível na candidata com 2.18.0, após suspensão temporária na rodada inicial. Arquivos e revisões existentes foram preservados. O reprocessamento de arquivo indexado é explícito. PDF digitalizado ou protegido continua com recusa explicada na UI. A beta.25 publicada segue com o leitor 2.17.0 e o lock de Nokogiri 1.19.7. A gravação cifrada da hospedagem permanece desligada conforme o registro de operação. O conteúdo da política pública ainda precisa acompanhar a configuração efetiva.

### Armazenamento e CI

Foram removidos **47 contêineres encerrados de teste**, com logs e relatórios preservados. As
camadas graváveis liberadas somaram **15,412 GB**. O cache privado medido caiu de **8,263 GB a
zero**. O BuildKit removeu referências para 16,23 GB de cache ao todo, incluindo camadas
compartilhadas com imagens. A soma conservadora é de **23,7 GB** recuperados no Docker nesta
rodada e **aproximadamente 24,9 GB acumulados** com a limpeza histórica. O VHDX do Windows
permaneceu com 77,59 GB. A liberação reportada é do armazenamento interno do Docker.
O inventário preservou os volumes existentes, os serviços ativos, os ambientes experimentais e
as imagens da produção, do rollback e da candidata. [Inventário local de retomada](#m-retomada-em-28122026).

O PR está preparado e aguarda ticket do Linear. A consulta por PR desta branch retornou vazia.
Os PRs #63, #65 e #66 continuam abertos e em rascunho. CI de GitHub segue sem execução atribuível
à candidata. Os resultados locais têm a identificação da revisão e os relatórios listados acima.

### Playwright e matriz final

Os **34 cenários distintos do Playwright** passaram na imagem `5a9e35c453`. Os resultados estão
em `playwright-essential.json` e `playwright-group-*.json` no diretório da seção N. A primeira
execução pulou o vendedor por faltar a fixture no ambiente novo. A repetição em proxy compartilhado
recebeu a proteção de excesso de tentativas de login. Em proxies de loopback separados, com o mesmo
limite de login, passaram o vendedor, as listas, os controles, as visões salvas do CRM, login,
onboarding, criação de inbox e as telas da Secretária. Os proxies temporários foram removidos após
o ensaio. A bancada da candidata permanece disponível na porta 34983.

| Resultado | Ações |
| --- | ---: |
| Aprovada | 39 |
| Aprovada com ressalvas | 80 |
| Reprovada | 2 |
| Não executada nesta rodada | 37 |
| Dependente de integração externa | 10 |
| Temporariamente indisponível | 2 |
| Total | 170 |

- **Classificação** 170/170 (100%). **Execução total ou parcial nesta rodada** 121/170 (71,2%).
  **Aprovação integral** 39/121 (32,2%). **Aprovação com as ressalvas incluídas** 119/121 (98,3%).
  A união com a beta.25 cobre 157/170 (92,4%), incluindo as ações com execução parcial.
- Das **13 sem nenhuma execução registrada**, dez dependem de integração externa, uma é experimental
  indisponível. As duas restantes são a jornada integrada de transferência humana, pausa e
  consentimento no Salesbot e o ensaio de acessibilidade com zoom, tela física e leitor de tela.
  Os limites de escopo por ação estão na [matriz consolidada](auditoria-prontidao-comercial/MATRIZ_BETA_26.csv).
- Na massa com 10.000 contatos e 2.000 conversas, dois atendentes completaram seis leituras
  simultâneas em 1,8 s e registraram duas notas privadas concorrentes na mesma conversa.
  Outra conversa fictícia reteve as duas entradas consecutivas de insatisfação e uma nota privada
  do atendente. A amostra é da API e não fornece p95, capacidade de produção ou medição de clique.
- As duas reprovações são públicas. O site e o README ainda apontam à beta.21, e a Release
  beta.25 continua ausente na API do GitHub. A tag anotada `v0.8.0-beta.25` foi lida no remoto e
  aponta para `b0744f152f9f64fba565c04aed9ea53f6ad0f44c`. A página pública de boas práticas
  respondeu 404. [Procedimento de regularização](PUBLICACAO.md).

| Prioridade | Situação final |
| --- | --- |
| P0 | Zero demonstrados nos ensaios. |
| P1 | SMTP do piloto sem entrega homologada, política pública divergente do registro de cifra, avisos de PDF e Nokogiri na beta.25, redação Pix no ingress/APM e aceite operacional de recuperação no ambiente piloto. |
| P2 | Regularização pública da release e dos links, cobertura incompleta do funil em volume maior, limite de login por IP compartilhado, lacunas da matriz e instabilidade temporal observada no RSpec. |
| P3 | Zero novos confirmados. |

### Parecer e retomada

Usando os pesos da seção K, a melhora em segurança e privacidade de **5,5 para 6,0** na candidata
reflete os leitores corrigidos e a fronteira financeira verificada. O restante conserva os valores
daquela tabela. O total ponderado é **6,34/10**, exibido como **6,3/10**. A beta.25 publicada
conserva **5,9/10**. A amostra de carga é curta e a nota de desempenho permanece 6,0.

| Decisão | Beta.25 publicada | Beta.26 candidata local |
| --- | --- | --- |
| Divulgação institucional | Pendente de regularização da release, README, site, changelog e política. | Pendente de publicação autorizada e conferência da versão no ar. |
| Demonstrações | Sim, em laboratório fictício e com roteiro assistido. | Sim, com a imagem desta seção, dados fictícios, Pix simulados e IA pausada. |
| Piloto acompanhado | Pendente. | Pendente de relay autorizado, CI remota e aceite do ingress e do plano de recuperação do ambiente piloto. |
| Cadastro público | Fechado. | Fechado, com equivalência temporal e entrega SMTP real pendentes. |
| Uso comercial sem acompanhamento | Pendente. | Pendente. |
| Versão 1.0 | Pendente. | Pendente. |

**Retomada.** Branch `audit/prontidao-comercial-eixo-20261226`, worktree `eixo-auditoria-comercial`.
A imagem da seção N é o pacote de demonstração isolado. Commits posteriores a `5a9e35c453` nesta
branch atualizam documentação e matriz. Logs do build, estados de banco, Redis e Sidekiq,
incluindo o teste de rollback, estão em `%TEMP%/eixo-b26-c25/`. Reutilizar o ticket Linear
confirmado para abrir PR em rascunho e obter a CI do head apresentado. Regularizar a beta.25
publicada na etapa autorizada. Executar o mesmo roteiro após qualquer futuro corte ou rollback.

## O. Encerramento retomado em 28/12/2026

A revisão executável herdada `453ce805e9` já incorporava JWT 2.10.4 e retirava a exceção
GHSA-gp6v-qjfx-hrxc. A sessão recuperou 131 exemplos focados sem falhas naquela revisão.
A revisão executável final é `9463951439141463799269f5bc98ec8ebfce4859`. A tag local
`eixo-b26-audit:9463951439` é Linux amd64, índice OCI
`sha256:2e0fecb8e4772fe18ba3ee5db827b532649055dea0791c2c64dcd0a8d2214682` e manifesto
`sha256:69ad17e6fc8040cd08986765b14f3eacddd190b46aa127252260e60b6c6a2b13`. O build
incremental conserva dependências e assets homologados. A CI deve construir a receita
canônica do repositório. RuboCop dos seis Ruby alterados sem ocorrências. RSpec focado
no cadastro e identidade passou 109/109 com MFA configurada no laboratório. A segunda bateria
passou 114/114 em autenticação, sessões, confirmação, recuperação e base de conhecimento. A imagem
confirmou `0.8.0-beta.26`, saúde de banco e Redis, página de login, confirmação via
captura SMTP, login e recuperação de endereço existente via Sidekiq. Sem entrega externa.

Trivy da imagem final registrou zero altas ou críticas, zero em Alpine e Node.js e cinco
achados no inventário Ruby. RDoc 6.14.0 tem um médio (GHSA-r7hm-9qmr-qfh4), JSON 2.9.1
tem um baixo (CVE-2026-54696) e Psych 5.2.2 tem três sem severidade atribuída
(GHSA-cc8r-2g8f-7gh9, GHSA-g66p-mmhj-j648 e GHSA-jq8v-72r3-49jr).
A auditoria do bundle com Ruby Advisory DB `7737a8abc8ddce851098c502e4050683ef1fd113`
passou sem exceções. `pnpm audit --json` retornou zero avisos para o lockfile intacto.
Confirmados na imagem `jwt` 2.10.4, `pdf-reader` 2.18.0, Nokogiri 1.19.8 e Puma 7.2.5.

No Traefik 3.4.0 de laboratório com a imagem final, HTTPS retornou 200 para `/api`
e 404, 404 e 401 para os três caminhos Pix fictícios. HTTP retornou 301 para GET e 308
para POST. A rota de controle permaneceu nos logs e houve zero ocorrências dos marcadores
Pix nos logs de acesso/erro do Traefik e Rails. A leitura da VPS abrangeu os arquivos
correntes e a amostra de web/worker documentados no plano. A rota dedicada segue pendente
de aplicação autorizada. Retenção externa e eventual encaminhamento pelo Vector também
seguem pendentes de verificação com o operador dos destinos.

A matriz atual conserva as duas reprovações públicas e a nota 6,3/10. Dos 13 itens que
estavam sem execução acumulada, Salesbot e acessibilidade ganharam evidência parcial
na rodada imediatamente anterior. Continuam 11 sem execução, dez de integrações
externas e um experimento indisponível. Os 80 itens originais com ressalvas e os
dois que ganharam evidência foram classificados individualmente. Condições e comandos
de corte, Pix, SMTP, CI e rollback estão no [plano de encerramento](auditoria-prontidao-comercial/ENCERRAMENTO_BETA_26.md).

| Impacto da ressalva | Ações |
| --- | ---: |
| A. Divulgação e confiança pública | 2 |
| B. Operação do piloto, acesso, finanças e recuperação | 12 |
| C. Cobertura de jornadas, casos ou perfis com operação assistida | 30 |
| D. Validação complementar em navegador, interface ou massa de dados | 30 |
| E. Integrações opcionais, experimentos ou escala acima do piloto | 8 |

Evidências desta rodada em `%TEMP%/eixo-b26-final/`, `%TEMP%/eixo-b26-security-453/`
e `%TEMP%/eixo-b26-security-5a9/`. O próximo passo externo é confirmar o ticket Linear,
obter autorização de envio, abrir o PR em rascunho e acompanhar os checks do seu SHA.
