# Beta.20 — publicação controlada

A versão `0.8.0-beta.20` está em produção desde 22/12/2026, às 23h43
(horário de Brasília), em <https://app.eixocrm.cv>. O Agente de IA
continua pausado. Antes dela rodava a `0.8.0-beta.19` (`5bb0b02459`).

| Item | Valor |
|---|---|
| Revisão | `a59d8659674a39b0c5981e3d1885d6f6ab176472` |
| Tag | `v0.8.0-beta.20` (pré-release no GitHub) |
| Índice OCI | `sha256:b0d709fd3002ecca79982e6f984e3ad93e34d2d7937f6c367e00dba7e3861317` |
| Imagem amd64 (em produção) | `sha256:a0f9fa80bb02cf233ca29dbf322c589a3dea32d34182a7ad0360e67b0ed3b375` |
| Imagem arm64 | `sha256:9aa718b98a6772859fd5618e04aa65aa17f860500d5253d018e606084b34ddd3` |
| Workflow das imagens | Publish Docker image, execução 51225725311 |
| Rótulos da imagem | `org.opencontainers.image.revision` = revisão acima, `org.opencontainers.image.version` = `0.8.0-beta.20` |
| Migrações | nenhuma (277, a última é `20261221022034`) |
| Rollback | imagem `eixo-rollback:0.8.0-beta.19` na VPS e backup `beta20-20261222-233930` |

## Caminho até o `main`

1. **PR #58** (Fase 5), com o CI completo verde em `1782a2cfeb`:
   - RSpec 8/8;
   - Vitest e ESLint;
   - RuboCop e edição comunitária;
   - E2E da secretária;
   - build Docker amd64 e arm64;
   - `audit` e Lint PR.

   Merge com commit de merge em `9d1bf9db27`, sem squash. A árvore é
   idêntica à da branch. O CI do `main` passou: backend, frontend e E2E.
2. **Alerta novo depois do merge.** O Dependabot abriu o
   GHSA-6746-99mh-37fc (axios 1.20.0, alto). Ele só afeta o adaptador
   `fetch` com `AbortSignal` depois de poluição de protótipo, e o painel
   usa XHR. Mesmo assim, como a tag ainda não existia, o axios foi
   atualizado para 1.21.0, que tem as mesmas dependências. Foi o PR #59,
   com 17/17 checks verdes e merge em `a59d865967`. O CI do `main`
   passou de novo, e o alerta #192 foi fechado como corrigido.
3. **Tag e pré-release** em `a59d865967`. O workflow das imagens passou
   nos três jobs (amd64, arm64 e manifesto). A imagem não reaproveita
   nenhuma construção anterior às correções finais.

### Alertas no `main` no momento da publicação

- **Críticos:** nenhum.
- **Alto:** um, domutils 3.1.0 (#198). Ele chega só pelo
  `eslint-plugin-html`, usado no lint do próprio repositório, fora da
  imagem e sem processar dados de usuários. Detalhes em
  [EXCECOES_DE_SEGURANCA.md](EXCECOES_DE_SEGURANCA.md).
- **Médios e baixos:** 13.
  - Dependências de teste do Playwright: fast-uri, minimatch e
    brace-expansion.
  - Ferramentas de build: postcss-selector-parser e semver.
  - O domutils, citado acima.
- **`bundle-audit`:** aprovado. A única exceção é o GHSA-gp6v-qjfx-hrxc
  (jwt, severidade baixa), registrada e justificada em
  [EXCECOES_DE_SEGURANCA.md](EXCECOES_DE_SEGURANCA.md), com reavaliação
  até 21/01/2027.

## Pré-voo da VPS (22/12/2026, 23h12)

Somente leitura.

| Verificação | Resultado |
|---|---|
| Serviços `eixoapp_*` | 1/1, saudáveis, 0 reinícios, revisão `5bb0b02459` nos dois |
| Memória | 2,3 GB disponíveis; swap cheia (2 GB), mas sem troca ativa (si/so = 0) |
| Disco | 43% |
| CPU | carga 0,97 em 3 núcleos |
| Postgres | 25 MB, 277 migrações, 0 índices inválidos |
| Redis e filas | PONG; todas as filas em 0; retry 0, dead 0 |
| Agente de IA | 0 contas sem pausa, 0 agentes ativos |
| Rollback | imagens beta.16 a beta.18 e backups beta17 a beta19 presentes |

## Backup (23h39)

O script `tmp/beta20-vps-backup.sh`:

- salva o dump do Postgres, os anexos (`storage`), a configuração dos
  serviços, o `.env`, o `stack.conf` e a lista de migrações;
- restaura o dump num Postgres temporário, sem rede;
- compara as contagens de 13 tabelas com a produção: 1/3/3/25/0/0/0/0/6/0/0/0/0
  nos dois;
- confere o número de migrações;
- confere cada anexo local contra o arquivo;
- grava os checksums, conferidos com `sha256sum -c`.

Resultado: `BACKUP_VERIFICADO=/opt/eixo-app/backups/beta20-20261222-233930`,
com 804 KB.

## Corte (23h40 a 23h43)

O script `tmp/beta20-deploy.sh`, adaptado da beta.19, rodou com
`BACKUP`, `NEW_IMAGE` (o digest amd64) e `NEW_REVISION`. Ele:

1. confere os checksums do backup, a arquitetura, a versão 0.8.0-beta.19
   em produção, a imagem antiga nos dois serviços e a revisão antiga;
2. confere que o agente está pausado e que as filas estão vazias;
3. baixa a imagem nova e confere `linux/amd64` e a revisão gravada em
   `/app/.git_sha`;
4. checa as migrações pendentes com a imagem nova
   (`PENDING_MIGRATIONS=` vazio, `MIGRATIONS_NONE_OK`). Ele nunca roda
   `db:migrate`;
5. marca a imagem atual como `eixo-rollback:0.8.0-beta.19`;
6. atualiza o Rails, espera o healthcheck, atualiza o Sidekiq e confere
   a versão `0.8.0-beta.20` no `app.yml` dos dois;
7. confere que a configuração dos serviços (ambiente, redes, limites) é
   a mesma (`SERVICE_CONFIGURATION_PRESERVED`);
8. roda o smoke `tmp/beta20-smoke.rb` dentro de uma transação desfeita
   no fim;
9. compara as contagens de registros: antes e depois,
   1/3/3/25/0/0/0/0/6/0/0/0/0;
10. atualiza o `stack.conf` (`VERSAO=0.8.0-beta.20`,
    `VERSAO_ANTERIOR=0.8.0-beta.19`).

Resultado: `BETA20_DEPLOY_OK`. Não houve rollback.

### Smoke em produção

Linha de resultado:

```
BETA20_SMOKE_OK login conversation contact deal proposal pix finance companies catalog settings context history references custom_fields filter shared_views authorship bulk_edit stale_revision bulk_labels company_search deal_search calendar consultations isolation rollback
```

O smoke roda dentro do Rails, numa transação desfeita no fim. Ele cria
uma conta e registros fictícios e não deixa nada gravado; as contagens
de antes e depois provam isso. Não envia mensagens nem gera cobrança
real, e não chama serviços externos. O que ele cobre:

| Módulo pedido | Coberto por |
|---|---|
| Login | `login` (usuário fictício autenticado pela API) |
| Atendimento | `conversation` |
| Contatos | `contact`, `bulk_labels` |
| Empresas | `companies`, `company_search` |
| Negociações | `deal`, `history`, `bulk_edit`, `stale_revision` |
| Busca global | `deal_search`, `company_search`, `isolation` (negociação de outra conta nunca aparece) |
| Produtos | `catalog` |
| Agenda | `calendar` (o término antes do início é recusado com 422; o evento válido é criado) |
| Consultas | `consultations` |
| Propostas | `proposal`, `references` |
| Pix | `pix` (cobrança fictícia, sem banco) |
| Financeiro | `finance` |
| Visualizações | `filter`, `shared_views`, `authorship` |
| Campos personalizados | `custom_fields` |
| Ações em massa | `bulk_edit`, `bulk_labels` |
| Configurações | `settings`, `context` |
| Integridade | `rollback` e as contagens antes e depois |

## Verificações depois do corte

| Verificação | Resultado |
|---|---|
| HTTPS | `https://app.eixocrm.cv/api` 200, certificado válido; HTTP redireciona (308) para HTTPS |
| Versão pública | `{"version":"0.8.0-beta.20", "queue_services":"ok", "data_services":"ok"}` |
| Saúde | `/health` → `{"status":"woot"}` |
| Revisão | `a59d8659674a…` no Rails e no Sidekiq |
| Imagem | o digest amd64 acima nos dois serviços |
| Serviços | 1/1, saudáveis, 0 reinícios; Rails 428 MB e Sidekiq 449 MB de 1 GB |
| Memória | 2,5 GB disponíveis; swap cheia, sem troca ativa (si/so = 0) |
| Filas | todas em 0; retry 0, dead 0 |
| Agente de IA | continua pausado |
| Assets | manifesto do Vite presente, 383 arquivos |
| Outros stacks | n8n, Evolution, Supabase, Traefik e demais intocados |
| Login no Chromium | a 1440 e a 390 px, a tela "Entrar no EIXO" em pt-BR, sem erros de console e sem rolagem lateral; não houve entrada com senha real |

## O que não foi feito em produção

- Nenhum usuário, mensagem, cobrança ou lançamento real foi criado. O
  smoke desfaz tudo o que grava.
- O agente não foi reativado. A Meta não foi configurada.
- Nenhuma migração foi executada, nem revertida.
- Não houve teste de desempenho na VPS. Os números da Fase 5 são do
  laboratório.

## Como voltar à beta.19

Sem migrações, voltar é só trocar a imagem:

```sh
docker service update --image eixo-rollback:0.8.0-beta.19 eixoapp_eixo-rails
docker service update --image eixo-rollback:0.8.0-beta.19 eixoapp_eixo-sidekiq
```

Depois disso, voltar o `stack.conf` para `VERSAO=0.8.0-beta.19`. O
backup `beta20-20261222-233930` só é necessário se houver dano aos
dados.
