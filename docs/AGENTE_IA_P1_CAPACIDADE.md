# Encerramento técnico do P1

Na rajada de 120 conversas por modo, os dois p95 ultrapassaram a meta de
15 segundos. O automático levou 19,84 s e o copiloto, 46,98 s.
Com entradas distribuídas a 4 turnos/s no total,
a rodada de 240 turnos terminou em 60,44 s, com p95 de 1,81 s e 2,07 s,
respectivamente. A [revisão do critério de desempenho para o piloto da beta.16](#limites-aprovados-para-o-piloto-da-beta16)
foi aprovada em 19/12/2026. A meta original e os resultados medidos ficam
como referência para evoluções futuras.

## Método

Rails em modo produção, Community Edition, PostgreSQL 16, cinco threads
Sidekiq em `medium`, simulação de 180 ms por chamada e um único tenant
fictício por fase. O contêiner de aplicação e o gerador de carga compartilham
uma cota de dois vCPUs e 4 GiB, os valores recomendados para o host no
guia de deploy. PostgreSQL e Redis executam em contêineres locais separados.
O arranjo permite comparar as rodadas sob a mesma cota de aplicação.
A capacidade do host completo da VPS continua sem medição.
[Perfil de VPS](DEPLOY_VPS.md)

A base reutilizada tem 10.001 trechos, mais de 60 mil execuções anteriores
e revisões publicadas. Cada fase inclui 80 leituras concorrentes de
conhecimento e atividade. Depois da geração, dois pedidos de aprovação
disputam o mesmo rascunho para verificar autoria única e o conflito esperado.
Os dados usam canal de API fictício, sem entrega externa. Nenhuma chamada
faturável foi executada nesta etapa.

A rajada enfileira todos os turnos automáticos antes dos de copiloto e
mede desde o enfileiramento de cada turno. A diferença entre as primeiras
e as últimas entradas ficou abaixo de 0,10 s.
A carga distribuída intercala os dois modos com intervalo fixo entre
chegadas. A vazão usa a janela entre a primeira entrada e o dreno. As
aprovações são observadas depois dessa janela. As latências incluem fila
e geração local. Os seis segundos de agrupamento de mensagens, a espera
no agendador do Sidekiq e a entrega ao canal ficam fora desse intervalo.
A primeira rajada, de cinco conversas por modo, inclui aquecimento do worker.

O temporizador de uma hora do contêiner encerrou a primeira execução
durante a fase distribuída de 120 por modo. Foram preservadas as fases
já gravadas. Depois de reiniciar o contêiner, foi concluída a fase
distribuída de 120 por modo a 4 entradas/s. O trecho interrompido ficou
fora das tabelas.

## Trabalho removido

A busca de conhecimento passou a consultar diretamente o vetor `tsv`
que o schema já mantém calculado, usando o índice GIN existente. Isso
evita recalcular o vetor do texto de cada trecho durante a busca. O
dicionário português, prefixos, normalização do ranking, filtros de
vigência e conflito, pinagem e fallback trigram continuam aplicados.

Em 12 consultas representativas, os IDs ordenados e os valores de ranking
foram iguais, incluindo consultas com prefixo de código e sem resultado.
A coluna existente é gerada pelo PostgreSQL com o dicionário `portuguese`
a partir de `search_text`. Os trechos já armazenados usam o mesmo vetor,
sem necessidade de reindexar ou rodar migração na beta.16. Em 144 leituras
alternadas por versão, a mediana da consulta passou de 54,72 para 9,69 ms
e o p95, de 122,46 para 44,71 ms. O plano
da consulta seletiva passou de 50,39 ms recalculando o vetor a 5,94 ms
usando `Bitmap Index Scan` no índice `index_ai_knowledge_chunks_on_tsv`.
O plano ainda faz leituras para os filtros de conta, revisão e conflito.
O tempo da consulta foi medido no Rails com buffers quentes.

Os testes de regressão verificam ranking por termos compartilhados,
prefixo de código, regeneração do vetor após alteração do texto e fallback
trigram com um termo que a busca textual não encontra. Após corrigir os
dados de três exemplos novos ou ajustados, o arquivo de recuperação passou
com 13 exemplos RSpec. Os outros 77 exemplos da rodada inicial passaram e
cobrem extração, ingestão, pinagem, vigência, versões, APIs de conhecimento
e sugestões e o job de resposta. As duas rodadas usaram Ruby 3.4.13 e
Community Edition. O RuboCop passou nos dois arquivos Ruby verificados.

## Rajadas

Latências em segundos no formato p50 / p95 / p99. Vazão soma os dois
modos. O pico da fila é a quantidade de jobs esperando em `medium`.

| Conversas por modo | Automático | Copiloto | Gerações/s | Pico de fila |
| ---: | ---: | ---: | ---: | ---: |
| 5 | 1,55 / 1,72 / 1,72 | 2,78 / 2,85 / 2,85 | 3,45 | 5 |
| 10 | 1,04 / 1,93 / 1,93 | 3,05 / 3,80 / 3,80 | 5,10 | 15 |
| 20 | 2,35 / 4,11 / 4,17 | 6,40 / 8,48 / 8,51 | 4,57 | 35 |
| 40 | 4,14 / 7,76 / 8,18 | 12,39 / 15,99 / 16,21 | 4,91 | 75 |
| 60 | 6,41 / 11,64 / 12,26 | 18,56 / 23,92 / 24,26 | 4,89 | 115 |
| 120 | 10,46 / 19,84 / 20,67 | 33,88 / 46,98 / 47,74 | 5,00 | 235 |

Houve fila assim que a rajada ultrapassou as cinco threads. O primeiro nível
medido em que o p95 de geração do copiloto passou de 15 s foi 40 por modo.
Na rajada de 120 por modo, o p95 foi 44,26 s no controle desta sessão e
46,98 s com o índice. O resultado também fica perto das rodadas anteriores,
que deram 48,03–48,93 s com cinco threads. A recuperação ficou
mais rápida. O p95 da geração completa continuou acima da meta e o
controle pareado teve p95 menor no copiloto.

## Custo por turno

Tempo de CPU, alocações e GC são diferenças de contadores do processo,
divididas pelos 240 jobs de cada rajada. Incluem trabalho concorrente do
worker no intervalo. Alocação é quantidade de objetos Ruby, e RSS é
memória residente ao fim da geração. Não se mediram bytes alocados por
turno nem CPU do PostgreSQL isolada dos outros clientes locais.

| Medida, 120 por modo | Controle | Vetor armazenado |
| --- | ---: | ---: |
| CPU do worker por turno | 200,1 ms | 213,7 ms |
| Objetos Ruby alocados por turno | 29.062 | 28.450 |
| Tempo de GC por turno | 3,71 ms | 3,29 ms |
| RSS final do worker | 425 MiB | 420 MiB |
| Maior espera por trava entre amostras | 2 sessões | 1 sessão |
| Aprovação, p95 | 718 ms | 778 ms |

As etapas abaixo são tempos de parede p95 em ms, com exceção da contagem
SQL. O contexto inclui recuperação, as transações incluem consultas e
gravações, e as esperas de trava podem aparecer dentro do tempo SQL. Os
percentis não devem ser somados. A contagem SQL exclui cache, consultas de
schema e eventos de fronteira de transação.

| Etapa | Automático controle | Automático índice | Copiloto controle | Copiloto índice |
| --- | ---: | ---: | ---: | ---: |
| Espera em `medium` | 20.851 | 19.134 | 43.008 | 46.001 |
| Corpo do job | 1.065 | 1.015 | 1.114 | 1.409 |
| Contexto | 174 | 67 | 129 | 66 |
| Recuperação de conhecimento | 150 | 45 | 113 | 50 |
| Guard | 3,8 | 3,6 | 3,5 | 4,5 |
| Transporte simulado | 188 | 189 | 189 | 189 |
| Consultas SQL por job | 84 | 84 | 107 | 107 |
| Tempo acumulado de SQL | 663 | 620 | 707 | 964 |
| Escritas SQL | 104 | 99 | 78 | 116 |
| Reserva de consumo | 166 | 192 | 154 | 185 |
| Liquidação de consumo | 164 | 162 | 124 | 201 |
| Transações da conversa | 386 | 382 | 465 | 706 |
| Seção de conhecimento no commit | 110 | 102 | 70 | 85 |

A espera na fila domina o p95. No corpo do job, a maior parcela mensurada
é o SQL distribuído entre os vários pontos de leitura e gravação. O
fluxo faz reserva e liquidação serializadas por conta. A CPU Ruby por
turno segue perto de 200 ms e a coleta de lixo responde por poucos
milissegundos por turno. O custo observado não aponta o Guard ou o GC como
prioridade de otimização.

## Carga distribuída

Taxa e vazão somam os dois modos. A última coluna registra a
fila na primeira amostra após a entrada do último turno.

| Conversas por modo | Entradas/s | Automático p50 / p95 / p99 (s) | Copiloto p50 / p95 / p99 (s) | Gerações/s | Pico de fila | Fila no fim da entrada |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 5 | 4 | 0,40 / 0,41 / 0,41 | 0,46 / 0,49 / 0,49 | 3,50 | 0 | 0 |
| 10 | 4 | 0,47 / 0,71 / 0,71 | 0,61 / 0,81 / 0,81 | 3,68 | 0 | 0 |
| 20 | 4 | 0,60 / 0,81 / 0,92 | 0,66 / 0,94 / 0,95 | 3,88 | 0 | 0 |
| 40 | 4 | 0,39 / 0,64 / 0,81 | 0,45 / 0,78 / 0,95 | 3,93 | 0 | 0 |
| 60 | 4 | 0,43 / 0,88 / 1,04 | 0,49 / 1,01 / 1,21 | 3,94 | 0 | 0 |
| 120 | 4 | 1,25 / 1,81 / 2,05 | 1,43 / 2,07 / 2,29 | 3,97 | 5 | 0 |

Na fase mais longa, a entrada durou 59,75 s. A fila teve pico de cinco
jobs, pico de dois a partir da metade e estava vazia na primeira amostra
após a última chegada. As 120 respostas automáticas e 120 sugestões
terminaram em 60,44 s. O p95 da aprovação foi de 956 ms, medido depois
da geração. Em cada fase concluída, houve uma aprovação e um conflito
esperado por sugestão, zero envios duplicados, zero deadlocks, zero erros
de job e nenhum job nas filas de retentativa ou descarte ao fim.

**Capacidade sustentável observada.** O worker acompanhou 4 entradas/s
por aproximadamente um minuto, com vazão de 3,97 gerações/s, sem acúmulo
persistente. Nas maiores rajadas, o dreno ficou na faixa de 4,89 a 5,00
gerações/s. Esse dreno com fila acumulada mede vazão de processamento.
A maior taxa distribuída concluída foi de 4 entradas/s. O ensaio cobre
um tenant e um provedor simulado. Permanecem sem medição a duração maior,
os tenants ativos em paralelo e a concorrência das outras filas e serviços
no host de produção.

## Limites aprovados para o piloto da beta.16

Em 19/12/2026, o responsável pelo aceite aprovou estes limites provisórios
como critério de desempenho para a exposição do piloto controlado.

- Operar com um tenant piloto, cinco threads e até **3 novos turnos/s no
  total** em tráfego contínuo, somando automático e copiloto. A taxa deixa
  25% de margem sobre as 4 entradas/s observadas no ensaio distribuído.
- Para chegadas concentradas, limitar a **10 turnos por modo na mesma
  rajada**, 20 no total, e aguardar a drenagem da fila entre rajadas. Nesse
  degrau, os p95 foram de 1,93 s e 3,80 s de enfileiramento a geração. O
  degrau de 20 por modo já levou o copiloto a 8,48 s, antes de incluir a
  espera de agrupamento e do agendador.
- Acompanhar profundidade e tempo de espera em `medium`, p95 por modo desde
  a mensagem até a resposta ou sugestão, latência e erros do provedor,
  retentativas e descartes. Se a fila continuar crescendo sob entrada
  estável ou persistir depois de cessar a rajada, reduzir a entrada e
  aguardar o dreno antes de ampliar a exposição.

Os limites refletem os ensaios locais. A capacidade da VPS e a latência
ponta a ponta em produção seguem sem comprovação. A publicação do piloto
foi autorizada em 19/12/2026, sujeita às verificações de segurança e
recuperação. As avaliações humanas permanecem pendentes.

## Evidência local

Em `tmp/p1-final-evidence`, `close-base`, `close-optimized` e `close-paced`
identificam o controle em rajada, a matriz com o vetor armazenado e a fase
distribuída de 120 por modo. Cada prefixo tem o relatório `.json`, o rastro
`-trace.jsonl` e o `-summary.json` derivado. `close-search.json` guarda a
comparação do ranking, os tempos e ambos os planos com buffers. Os scripts
locais `tmp/p1_close_load.rb`, `tmp/p1_close_profile.rb`,
`tmp/p1_close_summary.cjs`, `tmp/p1_close_tables.cjs` e
`tmp/p1_close_search_probe.rb` registram como esses dados foram produzidos.

## Aceite humano

O responsável entrega o mesmo [formulário offline](AGENTE_IA_P1_FORMULARIO_CEGO.html)
separadamente a dois revisores. Cada pessoa abre o arquivo no navegador,
marca as respostas, baixa seu parecer e o devolve. O formulário contém os
seis pares da [avaliação cega](AGENTE_IA_P1_REVISAO_CEGA.md), na mesma ordem,
e mantém a chave em arquivo separado. Chromium verificou as 36 marcações,
a validação do motivo, a exportação local e a largura de 390 px.

O responsável abre a chave local `tmp/p1-final-evidence/accept-blind-key.json`
só após receber as duas respostas. O critério continua sendo aprovação
independente dos dois revisores nos mesmos cinco de seis casos da versão
candidata. O [roteiro do copiloto](AGENTE_IA_P1_ROTEIRO_COPILOTO.md) cobre
geração, edição, aprovação, descarte, estados, conflito, teclado e a
confirmação do que foi ouvido com o Narrador. A árvore acessível exibiu
um único alerta de conflito e o Chromium confirmou o retorno do foco e
o próximo Tab. O registro do
Narrador capturou uma iniciação de fala e uma chamada SAPI. O parecer de
uso e a confirmação humana das palavras ouvidas permanecem abertos.
