# Beta.17 — publicação controlada

## Publicação concluída em 19/12/2026

Rails e Sidekiq estão na versão `0.8.0-beta.17`, revisão
`cf9bf31f1c7876510cc0f3f6405f6cf360d7fcb4`. O
[workflow 50563887011](https://github.com/torresguilherme/eixo/actions/runs/50563887011)
concluiu os dois builds e o manifesto às 22:49 BRT. A
[pré-release](https://github.com/torresguilherme/eixo/releases/tag/v0.8.0-beta.17)
foi publicada às 22:49 BRT e o corte na VPS terminou às 22:52 BRT.

| Artefato | Digest |
| --- | --- |
| Índice OCI | `sha256:285038ae5d5edb0e3ded0db048574e9dae6b00adb57c5e403a036acc554b3557` |
| `linux/amd64`, em execução | `sha256:57daeff24783085935f4d9db0529644dd118af740cad68016a4bfbff026de18f` |
| `linux/arm64`, no GHCR | `sha256:a8f4df9d040245aa41fea4496eae4eecb58a1018767349860a804d807f7a9dc8` |

- O corte usou `tmp/beta17-deploy.sh` e `tmp/beta17-smoke.rb`. O
  smoke autenticou uma operadora fictícia e verificou atendimento, contatos,
  negociações, propostas, Pix, Financeiro, contexto, histórico, referências
  de mensagens e bloqueio entre contas. A transação foi revertida, com filas
  de teste em memória. Por HTTPS, saúde, login e JavaScript compilado
  responderam. A configuração dos serviços e o schema foram preservados.
- As contagens antes e depois do corte coincidiram. Havia 1 conta, 3
  contatos, 3 conversas, 25 mensagens, 6 blobs e zero negociações,
  propostas, cobranças Pix e lançamentos financeiros. A conferência após
  o corte confirmou as mesmas contagens, 275 migrações e zero índices
  inválidos.
- Os hashes do dump e dos anexos foram reconferidos no backup
  `/opt/eixo-app/backups/beta17-20261219-221454`. A amostra por timestamps
  retornou zero alterações posteriores nas tabelas consultadas de contas,
  contatos, conversas, mensagens, negociações, propostas, Pix, financeiro
  e IA, e zero blobs criados após o início do backup.
- Às 23:03 BRT, Rails, PostgreSQL e Redis estavam saudáveis. Sidekiq estava
  registrado no Redis com concorrência 5 e zero jobs ocupados. As dez
  filas cadastradas estavam vazias, sem retentativas ou descartes. Só o
  heartbeat do Sidekiq estava agendado. A conta de IA estava pausada, com
  zero agentes disponíveis e zero reservas em aberto.
- A VPS tinha 3 CPUs, carga de 0,99/1,31/1,34, 2.459 MiB de RAM
  disponível e 170 GiB livres. Os quatro contêineres estavam sem OOM ou
  reinícios. A amostra de logs não encontrou os marcadores consultados
  de erro. A imagem anterior está presente como
  `eixo-rollback:0.8.0-beta.16`.
- A swap continua com 2.040 de 2.047 MiB ocupados, sem leitura ou escrita
  durante a amostra. O build mantém avisos do Dockerfile e dos Actions.
  A validação de produção cobriu CE em amd64 e operações simuladas. A
  imagem arm64 foi conferida no registro.

O worktree comercial conserva `tmp/beta17-deploy.log`,
`tmp/beta17-postcheck.log` e `tmp/beta17-digests.json`.

## Candidata e preparação

- Tag `v0.8.0-beta.17`, revisão `cf9bf31f1c7876510cc0f3f6405f6cf360d7fcb4`.
  O merge `c9affb9a7c` ligou a tag da beta.16 ao histórico comercial,
  com a mesma árvore homologada. A revisão de publicação atualiza
  o changelog e a versão anunciada pelo Rails.
- A árvore da beta.17 contém a Fase 2 e os recursos da beta.16. A comparação
  entre as tags mostrou os mesmos arquivos de migração, dependências
  travadas, jobs, listeners e configuração da fila.
- As evidências funcionais da [Fase 2](FASE_2_CONTINUIDADE_COMERCIAL.md)
  foram reaproveitadas. O smoke adicional passou no laboratório com
  autenticação, CRM, Pix, Financeiro, contexto, histórico, referências
  nas mensagens e isolamento. O fixture foi revertido e os jobs de teste
  ficaram em memória.
- A VPS de arquitetura amd64 estava na beta.16. Rails, Sidekiq,
  PostgreSQL 16.16 e Redis responderam. O servidor tinha 3 CPUs, cerca de
  2,3 GiB de memória disponível e 171 GiB livres. A swap estava quase
  cheia, com atividade nula na amostra de `vmstat`. O Redis respondeu
  com o último snapshot RDB em estado `ok`.
- A fila estava sem jobs prontos, retentativas ou descartes. Os dois jobs
  agendados eram `SidekiqAlive::Worker` e `Internal::CheckNewVersionsJob`.
  A conta de IA estava pausada, com zero agentes disponíveis e zero
  reservas em aberto.
- O backup `/opt/eixo-app/backups/beta17-20261219-221454` contém banco,
  anexos e configuração em arquivos protegidos. O dump foi restaurado em
  um PostgreSQL isolado. Essa restauração retornou 1 conta, 3 contatos,
  25 mensagens e 275 migrações. A lista do arquivo continha os blobs locais
  do banco restaurado. Os hashes do dump e dos anexos foram conferidos.
- O alerta [GHSA-p4f5-76q4-ffq7](https://github.com/advisories/GHSA-p4f5-76q4-ffq7)
  do Vite refere-se ao servidor de desenvolvimento exposto. A VPS usa
  Rails em produção e serve os assets compilados. A verificação dos
  processos do contêiner mostrou apenas Ruby. Os alertas de ferramentas
  de desenvolvimento permanecem registrados no Dependabot.

## Retorno operacional

O digest anterior é
`ghcr.io/torresguilherme/eixo@sha256:35c6e4599b6610d602f2109feeba59bb290dffbea798f96f3ea9a426d3644e1c`.
Em caso de falha, voltar Rails e Sidekiq a esse digest, conferir a convergência
e manter a pausa da conta de IA. Preservar volumes, filas e schema no retorno.
Revalidar login, atendimento, disponibilidade da fila e ausência de reservas
de IA, conforme o [procedimento da beta.16](BETA_16_PUBLICACAO_CONTROLADA.md#interrupção-e-retorno).
O backup serve para recuperação de dados em incidente confirmado, com
restauração primeiro em ambiente separado e revisão dos registros posteriores.
