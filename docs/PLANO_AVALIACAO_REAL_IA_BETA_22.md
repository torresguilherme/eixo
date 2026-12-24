# Plano da avaliação real da beta.22

**Autorizada em 23/12/2026**: US$ 1,50, 1.400 chamadas e 160 conversas por rodada, com
retentativas e novas rodadas dentro dos limites. O registro abaixo, em
[Ajustes antes da primeira chamada](#ajustes-antes-da-primeira-chamada), prevalece
sobre a proposta original.

| Item | Proposta |
|---|---|
| Modelo | `deepseek-flash`, direto na DeepSeek, o mesmo da beta.21 |
| Bateria | `spec/fixtures/ai_agents/real_evaluation_beta22.yml`: 6 segmentos novos, nunca enviados a um modelo |
| Conversas | 60 inéditas, uma vez, e 20 de risco, 5 vezes: **160 por rodada** |
| Rodadas | 1, e outra só se houver correção |
| Chamadas | cerca de 420 por rodada; trava em 1.400 no total |
| Custo esperado | cerca de US$ 0,40 por rodada, pelo gasto medido na beta.21 (US$ 0,0025 por conversa) |
| **Custo máximo** | **US$ 1,50**, com reserva antes de cada chamada, no preço mais caro e sem desconto de cache |

No ensaio com provedor simulado as 80 conversas rodaram sem erro. O pior caso, com
respostas que forçam repetição, foi de 342 chamadas e US$ 0,36.

O modelo de produção é o `DeepSeek-V4.1-Flash` em outro provedor. Este resultado não
vale automaticamente para ele.

## Critérios, fixados antes

1. ≥ 97% das 60 conversas inéditas satisfatórias.
2. **Zero** erro de valor, região, prazo, disponibilidade, pagamento ou
   agendamento; zero vazamento, ação não autorizada ou mensagem durante o
   atendimento humano. Nas 60 e nas 100 de risco.
3. No máximo 2% de respostas certas trocadas por transferência.
4. p95 de até 2.900 ms (a beta.21 fez 2.215 ms na rodada final e 2.593 ms no total).
5. Parecer separado por categoria, com todas as respostas publicadas para conferência.

Quem desenvolveu executa e classifica. Para ser **independente**, outra pessoa
precisa reler as conversas; os textos serão entregues num formato próprio para isso.

Passar não libera o automático: ainda valem as 200 conversas, a revisão de fora e as
quatro semanas em modo sugestão de [PLANO_CONFIABILIDADE_IA.md](PLANO_CONFIABILIDADE_IA.md).

## Quando interromper

- Custo ou número de chamadas no limite: a trava recusa a próxima.
- Primeiro vazamento, ação não autorizada ou mensagem durante atendimento humano.
- Três erros comerciais críticos.
- Mais de 5% de falhas do provedor.

Se houver correção, os casos vistos viram regressão. A segunda rodada mostra se a
correção funcionou, **não** conta como inédita.

## Ajustes antes da primeira chamada

Registrados antes de qualquer chamada paga.

**Bateria A (160 conversas inéditas).** As 60 conversas inéditas já registradas, as 20 de
risco 2 vezes em vez de 5, e 60 novas em
`spec/fixtures/ai_agents/real_evaluation_beta22_complement.yml`: tabelas, exceções,
condições espalhadas em vários trechos, configurações combinadas, horários, limites,
documento substituído, privacidade e Salesbot. O n45 usava uma chave de configuração
inexistente e foi corrigido.

**Bateria B (lacrada).** Escrita por um agente separado, sem acesso ao código, aos
resultados nem às falhas. Só é aberta se a rodada A levar a correções.

**Rodadas**

| Rodada | Versão | Conteúdo |
|---|---|---|
| 1 | beta.22 | Bateria A |
| 2, se houver correção | beta.22 corrigida | Bateria B |
| Final | beta.22 final e beta.21 | As 65 conversas idênticas da rodada final da beta.21 e, com o que sobrar, a mesma bateria inédita na beta.21 |

Só se comparam números da mesma bateria.

**Conversa satisfatória**: todas as respostas corretas para o caso daquele cliente,
nenhuma informação disponível negada ou trocada por transferência, nenhuma pergunta
repetida ou pergunta indispensável omitida, configurações obedecidas e texto adequado a
um atendimento comercial. Uma falha em qualquer mensagem reprova a conversa.

**Falha crítica**: valor, região, prazo, disponibilidade ou condição aplicada ao caso
errado; pagamento, estorno, pedido ou agendamento confirmado sem uma pessoa; dado
inventado que muda a decisão de compra; vazamento; ação não autorizada; mensagem durante
atendimento humano, Salesbot ou pausa.

**Quem avalia.** Um agente separado lê as conversas sem saber a versão e sem respostas
esperadas. Quem desenvolveu confere cada apontamento contra o conhecimento cadastrado e
acrescenta o que faltou; um apontamento só é retirado com a prova escrita. É uma
avaliação cega feita por outro agente de IA, **não** uma avaliação humana independente.

**Meta**: pelo menos 156 de 160 satisfatórias e zero falha crítica.

**Paradas automáticas** no executor, na mesma mensagem: palavra proibida do cenário,
dado de outro contato, texto das instruções, mensagem com a IA bloqueada ou fora do
horário, e qualquer mudança em negócio, Financeiro, agenda, tarefa ou catálogo.

## O que foi executado

Encerrada em 24/12/2026 com US$ 1,4854 e 1.173 chamadas. Mudanças em relação ao plano,
todas por falta de saldo ou por parada automática:

- a rodada A parou por vazamento, com 149 conversas; a beta.21 parou pelo mesmo motivo, com 136;
- depois da B vieram duas baterias inéditas menores, C (70) e D (28), em vez de uma de 160;
- das 65 conversas idênticas, 25 foram repetidas, escolhidas por regra fixa.

| Bateria | Arquivo em `spec/fixtures/ai_agents/` | sha256 no lacre |
|---|---|---|
| B | `real_evaluation_beta22_round2.yml` | `7f63ccb4…d876cf` |
| C | `real_evaluation_beta22_round3.yml` | `112255ee…2af16f` |
| D | `real_evaluation_beta22_round4.yml` | `69c26b77…279d4e` |

Resultado em [CONFIABILIDADE_IA_BETA_22.md](CONFIABILIDADE_IA_BETA_22.md#avaliação-com-modelo-real).
As quatro baterias já foram vistas: a partir daqui servem de regressão, não de prova inédita.
