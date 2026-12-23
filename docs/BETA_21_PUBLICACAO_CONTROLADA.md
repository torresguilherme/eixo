# Beta.21 — plano de publicação controlada

**Não publicada.** Merge, tag, release, deploy e qualquer acesso à VPS dependem
de autorização. Produção segue na `0.8.0-beta.20`.

O roteiro da beta.20 **não serve**: ele para se houver migração pendente. Esta
versão tem cinco.

## Migrações

| Versão | O que faz | Dados antigos |
|---|---|---|
| `20261223034443` | Contadores do Salesbot | Começam em 0 |
| `20261223120000` | Histórico do Financeiro (tabela nova) | — |
| `20261223152310` | Integridade do Financeiro e do Pix | Colunas vazias |
| `20261223200000` | Última entrega dos webhooks | Colunas vazias |
| `20261223210000` | Permissões financeiras dos agentes | Lista vazia: **sem acesso** |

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

## Ordem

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
