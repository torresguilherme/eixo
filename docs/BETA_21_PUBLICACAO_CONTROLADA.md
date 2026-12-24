# Beta.21 — publicação controlada

A versão `0.8.0-beta.21` está em produção desde 23/12/2026, às 21h18 (horário de
Brasília), em <https://app.eixocrm.cv>. A IA continua pausada. Antes rodava a
`0.8.0-beta.20` (`a59d865967`).

| Item | Valor |
|---|---|
| Revisão | `cbb136678e57c1e16a1c17523d456b62b28ade2d` (merge do PR #62) |
| Tag | `v0.8.0-beta.21`, pré-release no GitHub |
| Índice OCI | `sha256:96aa0e0a180ddb37c6dc9593a369b22a7878ecde22a1000151b2084dd66d7ad3` |
| Imagem amd64 (em produção) | `sha256:b7fb2fe231d72831b435f0df8267ff22ea6788b3cde674fc40fcf60d3d8bb8e1` |
| Imagem arm64 | `sha256:cf397dd556479671454d023bb4aed0fc61332daf17d00ab23f2047b464c75dff` |
| Workflow das imagens | Publish Docker image, execução 51464428734 |
| Migrações | cinco novas; 282 no total, a última é `20261223211208` |
| Rollback | imagem `eixo-rollback:0.8.0-beta.20`, **mantendo o banco atualizado** |
| Backup | `/opt/eixo-app/backups/beta21-20261223-203317` |

## Como foi

1. **CI**: 17/17 checks verdes no PR (`6541f65158`) e, depois do merge, backend,
   frontend e E2E verdes no `main`. A árvore do merge é idêntica à da branch.
2. **Backup** com restauração num Postgres isolado: contagens e valores iguais, e
   os 6 anexos conferidos por checksum.
3. **Ensaio na cópia**: cinco migrações em 18 s, valores iguais, smoke da beta.21 e
   da **beta.20 sobre o banco atualizado**, ambos aprovados.
4. **Corte**: Sidekiq drenado, migrações uma única vez com a beta.20 no ar, web e
   depois worker trocados, smoke em transação desfeita, contagens e valores iguais.
5. **Conferência à parte**: revisão certa nos dois serviços, 0 reinícios, 0 erros
   nos logs, filas, retry e dead em 0, 0 índices inválidos. Só os dois serviços do
   EIXO mudaram entre os 43 da VPS; n8n intacto.

Duas tentativas pararam antes de tocar em qualquer coisa:

- o primeiro ensaio falhou porque o roteiro passava `DATABASE_URL` vazia, que o
  Rails recusa nas duas versões. O roteiro foi corrigido;
- o primeiro corte parou na trava de swap: uma das cinco leituras mostrou 16 KB/s.
  A trava ficou como estava, e o corte rodou depois de uma janela com zero.

## Saúde depois do corte

| Verificação | Resultado |
|---|---|
| Memória | 2,4 GB disponíveis; swap cheia (2 GB), sem troca ativa |
| Rails / Sidekiq | 440 MB / 462 MB, de 1 GB cada |
| Disco | 44% |
| Carga | 1,58 em 1 min, 1,11 em 15 min |

A swap cheia é anterior a esta versão e continua sendo o ponto fraco da máquina.

## Inteligência artificial

Conta pausada, nenhuma execução nas últimas 24 horas. O modelo configurado é
`deepseek-ai/DeepSeek-V4.1-Flash`, num provedor personalizado. Não é o
`deepseek-chat`, que foi desativado. Nada foi alterado. Para conferir se o modelo
ainda existe, foi feita uma consulta gratuita à lista de modelos do provedor, de
dentro do sistema e sem exibir a chave. A caixa de entrada ligada ao agente está no
modo automático: **antes de tirar a pausa, mudar para sugestão**.

## Vulnerabilidades restantes

- **`bundle-audit`**: só a exceção registrada do jwt (baixa, revisão até
  21/01/2027).
- **Dependabot**: 8 alertas, 6 médios e 2 baixos (fast-uri, minimatch e
  brace-expansion), todos em `tests/playwright`. São ferramentas de teste e não vão
  para a imagem: `/app/tests` não existe nela. Os outros 6 fecharam com o merge.

## Migrações

| Versão | O que faz | Dados antigos |
|---|---|---|
| `20261223034443` | Contadores do Salesbot | Começam em 0 |
| `20261223120417` | Histórico do Financeiro (tabela nova) | — |
| `20261223152310` | Integridade do Financeiro e do Pix | Colunas vazias |
| `20261223200936` | Última entrega dos webhooks | Colunas vazias |
| `20261223211208` | Permissões financeiras dos agentes | Lista vazia: **sem acesso** |

Só acrescentam. Cada uma roda numa transação: ou entra inteira ou não entra.

## O que muda para quem já usa

- **Vendedores perdem o acesso ao Financeiro** até um administrador conceder,
  em Configurações → Agentes → Editar. Administradores não mudam. Avise antes.
- Vendedores veem cobranças Pix só das próprias negociações, ou das que
  criaram.
- Campos de valor preenchem pelos centavos
  ([VALORES_EM_DINHEIRO.md](VALORES_EM_DINHEIRO.md)).
- Planilhas em português saem com `;`.
- Quem salvou o modelo `deepseek-chat` precisa escolher outro.

## Roteiro usado

1. **Pré-voo** (só leitura): serviços 1/1, filas vazias, disco, memória, agente
   de IA pausado, imagem da beta.20 marcada como `eixo-rollback:0.8.0-beta.20`.
2. **Backup verificado**, com restauração num Postgres isolado, como na
   beta.20.
3. **Ensaio na cópia restaurada**: rodar as migrações com a imagem nova contra
   a cópia, nunca contra a produção, e comparar contagens e somas do
   Financeiro.
4. **Migrar** com um contêiner avulso da imagem nova, com a beta.20 ainda no
   ar:

   ```sh
   PGOPTIONS="-c lock_timeout=5000" bundle exec rails db:migrate
   ```

   Conferir que as cinco constam em `schema_migrations`.
5. **Trocar a imagem** do Rails, esperar a saúde, depois a do Sidekiq. Fazer
   isso logo após a migração.
6. **Conferir**: versão e revisão nos dois, contagens iguais, smoke em
   transação desfeita, filas em 0, agente de IA pausado.

A imagem nova não pode subir antes da migração: ela lê colunas que ainda não
existem.

## Se algo falhar

| Momento | O que fazer |
|---|---|
| Migração para no meio | A beta.20 continua atendendo. Nada fica pela metade. Corrigir a causa e rodar `db:migrate` de novo |
| Imagem nova não fica saudável | Voltar a imagem da beta.20. **Manter o banco como está** |
| Problema depois do corte | O mesmo: voltar só a imagem |
| Dano aos dados | Parar e chamar o responsável. Restaurar o backup perde o que entrou depois dele |

**Não rodar `db:rollback`.** Com histórico gravado, a migração do Financeiro se
recusa a desfazer. Voltar à beta.20 devolve aos vendedores a leitura do
Financeiro, porque ela não conhece as permissões.

## O que foi provado no laboratório

| Teste | Resultado |
|---|---|
| Dados criados pela beta.20, depois as cinco migrações | Assinatura dos lançamentos e cobranças idêntica |
| Agente antigo depois da atualização | Sem permissão financeira; administrador sem mudança |
| Código da beta.20 no banco novo | Lê, cria, altera e exclui; o histórico fica |
| Outra sessão prendendo `pix_charges` | Para na 3ª migração; 2 aplicadas, nenhuma coluna pela metade; a beta.20 segue gravando |
| Outra sessão prendendo `account_users` | Para na 5ª; 4 aplicadas; a beta.20 segue gravando |
| Nova tentativa | Conclui; 5 aplicadas, nenhum índice inválido |
| `db:rollback` com histórico | Recusado; o histórico continua lá |

A 3ª migração rodava fora de transação e, interrompida, não podia ser repetida.
Foi corrigida antes de qualquer publicação.
