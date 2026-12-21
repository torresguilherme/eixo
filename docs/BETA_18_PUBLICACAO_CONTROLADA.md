# Beta.18 — publicação controlada

A beta.18 foi instalada na VPS em 20/12/2026 e publicada como
[pré-release](https://github.com/torresguilherme/eixo/releases/tag/v0.8.0-beta.18)
às 22h43 BRT. Rails e Sidekiq executam a revisão
`4a63458bb1e60dac454cdce2a900d13a5ab3d536`. A tag e as imagens vieram do
[workflow 50578099374](https://github.com/torresguilherme/eixo/actions/runs/50578099374).

| Artefato | Digest |
| --- | --- |
| Índice OCI e alias do commit | `sha256:a4f2f3c22066789ef1a14af12197b94b0c0cb66789a9750fd83f2d66e2f7bdd1` |
| linux/amd64 na VPS | `sha256:efccf8715938b2ec3bd8adcbb8a59f559dc9cf7b18c9e53a52806d1d2fb41855` |
| linux/arm64 no GHCR | `sha256:302232727bd89351dbff6241839416dcf5f630bcd8595aafce5d79e1d9bec7e2` |

O primeiro corte voltou para a beta.17 quando o Docker retornou
`Couldn't find PID field in ps output` ao executar `docker top` no
Rails. O journal confirmou a falha após duas sondas saudáveis. A retomada
usou `docker exec ... ps -o comm` para inspecionar os processos e
reutilizou a tag, as imagens e o backup já verificado. O script corrigido
ficou em `tmp/beta18-deploy-resume.sh` no worktree da Fase 3 e no
diretório do backup na VPS.

- O backup em `/opt/eixo-app/backups/beta18-20261220-005515` havia sido
  restaurado em PostgreSQL isolado e conferido contra os anexos. Os cinco
  hashes passaram novamente. As contagens e a verificação dos timestamps
  das tabelas consultadas permitiram reutilizar o backup.
- O Rails confirmou ausência de migrações pendentes. As 275 migrações
  permaneceram iguais e a verificação encontrou zero índices inválidos.
  A configuração dos serviços e as contagens de registros permaneceram
  iguais durante o corte.
- O smoke transacional verificou login, atendimento, contatos, negócios,
  propostas, Pix, financeiro, empresas, catálogo, configurações,
  contexto, histórico, referências e isolamento entre contas. Usou
  registros fictícios e filas em memória, com reversão da transação.
- Saúde, login e asset compilado responderam via HTTPS. Rails estava
  saudável e Sidekiq registrado com filas vazias. Não havia OOM,
  reinícios, retentativas, descartes ou trabalho de IA disponível.

As evidências locais estão no worktree `tmp/fase3-worktree`, branch
`feat/unificacao-visual-f3`, em `tmp/beta18-vps-deploy-resume.log`,
`tmp/beta18-postcheck.log` e `tmp/beta18-digests.json`. A
[homologação da Fase 3](FASE_3_UNIFICACAO_VISUAL.md#homologação-local)
documenta as evidências completas da candidata.

## Retorno operacional

A VPS conserva `eixo-rollback:0.8.0-beta.17`, correspondente ao digest
`ghcr.io/torresguilherme/eixo@sha256:57daeff24783085935f4d9db0529644dd118af740cad68016a4bfbff026de18f`.
Em incidente, voltar Rails e Sidekiq a esse digest, atualizar os metadados
da pilha após convergência e conferir HTTPS, filas e pausa da IA.
Os volumes e o schema são preservados. Para incidentes de integridade,
usar o backup conforme o [procedimento de retorno da beta.17](BETA_17_PUBLICACAO_CONTROLADA.md#retorno-operacional).
