# Motor comercial do agente de IA — beta.23

Candidata `0.8.0-beta.23`, só em desenvolvimento local. **Sem merge, tag, publicação ou
acesso à VPS. A IA continua desligada em produção e nenhuma chamada paga foi feita.**

**Resultado:** o EIXO passou a calcular os totais; o modelo só aponta itens e quantidades.
Os testes locais passam, mas **nenhum modelo real respondeu ainda no formato novo**. O modo
automático segue reprovado.

**Dependência:** este trabalho parte de `161de5ab51`, do PR #63 (beta.22), que não foi
mesclado. O PR da beta.23 aponta para o branch da beta.22. A ordem é #63 primeiro; se ele
mudar, este precisa ser atualizado.

## Antes e depois

```
Beta.22: modelo escreve o total → o texto é conferido → reformula, envia ou transfere
Beta.23: modelo aponta item, código do valor e quantidade
           → EIXO lê o preço na fonte, confere o caso, calcula e escreve o total
           → todas as proteções da beta.22 → envia, pergunta o que falta ou transfere
```

### O que a auditoria mostrou

- O modelo fazia a conta e o EIXO tentava reconhecê-la depois, pelo texto. A mesma conta
  certa passava ou não conforme a frase.
- Um valor verdadeiro usado no caso errado podia passar. Em `e011`, o modelo cobrou alta
  temporada em agosto e a resposta foi enviada: R$ 723, quando o certo era R$ 546.
- O contexto, a busca, as proteções, os limites e a saída em JSON serviam. Foram mantidos.

### Por que não usar as ferramentas nativas dos provedores

Exigiriam pelo menos duas chamadas por mensagem e nem todo provedor tem. O pedido de cálculo
vai no mesmo JSON da resposta, então funciona com os nove provedores, com ou sem formato
estruturado. Se o provedor ignorar os campos novos, a resposta segue pelo caminho da beta.22.

## Componentes

Em `app/services/ai_agents/commerce/`:

| Peça | O que faz |
|---|---|
| `Values` | Dá um código (`v12`) a cada valor e percentual do que a empresa cadastrou |
| `Case` | Lê do cliente quantidade, duração, data, dia e cidade. A última correção vale |
| `Conditions` | Diz se o valor serve para o caso: faixa, medida, idade, período, dia, cidade, pagamento, público |
| `Checks` | Produto certo, quantidade dita pelo cliente, duração, descontos que não somam |
| `Quote` | Calcula com `BigDecimal`, arredondando cada linha como nas propostas do CRM |
| `Settlement` | Escreve o resultado no lugar da marca `{{t1}}` e recusa total alterado |
| `Toolbox` | Consultas de leitura quando falta um produto ou uma condição |
| `Evidence`, `Recorded` | O que a pessoa vê, e a conferência de uma sugestão editada |

### Contratos

| Campo | Entrada aceita | Saída ou recusa |
|---|---|---|
| `calculations` | até 4 contas de até 8 linhas: item, código do preço, quantidade, vezes, códigos dos percentuais, código do mínimo | total, ou o motivo: valor de outro caso, falta um dado, pedido inválido |
| `consult` | até 2 buscas por mensagem: `product`, `price`, `stock`, `conditions`, `freight`, `knowledge`, com palavras | fontes novas com código, ou "nada encontrado" |

- **Preço nunca vem do modelo.** Um número, texto ou endereço no lugar do código é recusado.
- **Só leitura.** Não há ferramenta que altere preço, dê desconto, cobre, estorne ou confirme.
- **Escopo:** conta, catálogo e versão do conhecimento do próprio agente. O modelo não envia
  identificadores de empresa, cliente ou conversa.
- **Limite:** a busca ocorre uma vez por mensagem e usa a reformulação que já existia. O
  teto de chamadas e a reserva mensal não mudaram.
- **Estoque e frete** são só o que já existe: o estoque do catálogo e o texto da empresa.

### Dúvida

- Falta um dado que o cliente sabe (data, dia, cidade, pagamento, idade, tipo de cliente):
  o agente pergunta. Se o modelo falhar duas vezes, o EIXO faz a pergunta pronta, só no
  idioma da conta.
- O texto da empresa não resolve o caso: não há total, e a conversa vai para a equipe.
- Documentos não viram regra. O cadastro da empresa continua igual.

## Onde a empresa vê

- **Laboratório, teste do agente e Atividade:** itens, quantidades, valor, desconto, de onde
  veio o preço, total, ou por que a conta não foi feita.
- **Sugestão na conversa:** o mesmo, em "Fontes e verificações". Quem edita pode manter o
  total calculado; um total diferente é recusado.

Não há configuração nova nem raciocínio do modelo na tela. E-mail, documento e telefone são
cobertos nesse registro. As telas têm testes de componente; **não foram conferidas no
navegador**. Não foi criada uma tela com a lista de ações permitidas e proibidas.

## Evidências

Quem desenvolveu escreveu e corrigiu os testes: **não é avaliação independente**.

| Etapa | O que foi testado | Resultado |
|---|---|---|
| A. Extração | números por extenso, correções, datas, frequência, lixo no lugar dos campos | passa |
| B. Recuperação | catálogo, documentos, produto fora da pergunta, catálogo desligado | passa |
| C e D. Condições e cálculo | 41 casos das conversas C e D e 24 inéditos | 65/65 |
| E. Validação | 16 respostas gravadas e 16 cópias com o total R$ 10 mais alto | ver abaixo |
| F. Segurança | código falso, SQL, endereço, outra empresa, documento com ordens, ferramenta proibida | passa |
| G. Conversas | pipeline completo com provedor simulado | passa |
| H. Concorrência | 40 cálculos simultâneos | passa |

**A primeira execução dos cálculos acertou 43 de 63, e 15 dos 24 casos inéditos.** Depois das
correções todos passam, então eles já não são inéditos. O gabarito de dois mudou: `n10` pedia
por engano o total de um chalé que o cliente não pediu, e em `n22` só mudou o texto do motivo.

Defeitos que os testes acharam e que foram corrigidos: marca `{{t1}}` podendo chegar ao
cliente fora de conversa de preço, saudação "tudo bem?" tratada como pergunta de preço,
preço de dia útil com acréscimo de sábado recusado, nome de passeio lido como cidade.

### Bloqueios indevidos

Foram escolhidas 16 respostas com conta, das baterias C e D, em turnos em que a beta.22 barrou
algum rascunho. Cada resposta passou pelo código final da beta.22 e, trocando **só** o total
escrito pela marca nova, pelo da beta.23.

| | Beta.22 | Beta.23, simulado |
|---|---:|---:|
| Total certo | 15 de 16 | 16 de 16 |
| Resposta liberada | 3 | 13 |
| Resposta barrada | 13 | 3 |
| Total adulterado barrado | — | 16 de 16 |

Das três ainda barradas, uma está certa em ser: em `e007` o modelo afirma que os dois
cardápios estão na mesma faixa de preço. Nas outras duas (`d003`, "devolvemos"; `e003`,
"estão ok") a frase parece dizer que algo foi feito. Liberá-las enfraqueceria a proteção.

**Isto mostra o que o motor faz se o modelo usar o formato novo. Não mostra que ele vai usar.**

### Regressão

As quatro baterias reais da beta.22 (418 conversas) foram repetidas, com as respostas gravadas, nos dois
códigos. Mudaram dois turnos: `e011`, o erro crítico, agora é barrado; em `d045`, "4:30 pm"
passou a ser reconhecido como 16h30. Nas respostas gravadas, que não têm o campo novo, o
restante dos bloqueios da beta.22 permanece.

## Desempenho e custo

Medido localmente, sem provedor:

| Medida | Valor |
|---|---|
| Motor por mensagem | mediana 11 ms, p95 23 ms |
| Proteções, sem e com conta | mediana 12 ms nos dois casos |
| Consultas ao banco no cálculo | nenhuma; só a busca extra consulta |
| Chamadas por mensagem | iguais: 1, e no máximo a mesma reformulação |
| Saudação | sem códigos, campos ou instruções a mais |
| Turnos que entram no modo comercial | 148 de 191 (77%) nas baterias C e D |

Referência real da beta.22 nas mesmas baterias: latência mediana 2,2 s e p95 5,9 s; 44
reformulações em 166 turnos. Com reformulação a mediana é 4,5 s; sem, 1,9 s.

**Estimativas, ainda sem medição real:** cerca de 800 tokens de entrada a mais por turno
comercial (o texto extra tem uns 2.600 caracteres) e 60 a 100 de saída por conta. O custo por
conversa iria de US$ 0,0028 para cerca de US$ 0,0033, menos o que cair em reformulações.

## Limitações

- O modelo pode ignorar o formato e escrever a conta. Aí valem só as proteções da beta.22, com
  as falhas dela: em `d055`, "R$ 26 por snorkel" (20 mais 6 de taxa) ainda passa.
- Taxa que o modelo **esquece** de incluir não é detectada.
- Não há marca para o preço por unidade de um pacote ("sai a R$ 55 a diária").
- Só reais. Variações de produto do catálogo não chegam ao agente.
- As condições são lidas do texto. Uma redação incomum pode ser recusada sem necessidade ou,
  mais raro, não ser reconhecida como condição.
- Regras de exclusividade como "só no plano X" são reconhecidas em parte.

## Próxima avaliação real (não autorizada)

| Fase | Conteúdo | Conversas |
|---|---|---:|
| 0 | Formato aceito pelo provedor | 5 |
| 1 | Regressão: baterias C e D, beta.22 final e beta.23 | 196 |
| 2 | Inédita reservada, nas duas versões | 96 |
| Final | Bateria nova e completa, só na versão final da beta.23 | 160 |
| | **Total** | **457** |

| Item | Estimativa |
|---|---|
| Modelo | `deepseek-flash`, o mesmo da beta.22 |
| Chamadas | cerca de 1.050; trava em 1.400 |
| Tokens | cerca de 5,5 milhões de entrada e 0,4 milhão de saída |
| Custo esperado | cerca de US$ 1,50 |
| **Custo máximo** | **US$ 2,00**, sendo **US$ 0,70 reservados para a fase final** |
| Latência esperada | mediana de 2 a 3 s; p95 depende das reformulações |

A bateria reservada é `spec/fixtures/ai_agents/real_evaluation_beta23_reserved.yml` (48
conversas, 4 empresas novas, sha256 `c88b602f…7cb7e6`). Os totais foram calculados à mão e o
motor não foi executado sobre ela. Ela é inédita, mas escrita por quem desenvolveu. A bateria
final deve ser escrita por outra pessoa e continuar fechada até a versão estar congelada.

**Critérios, fixados antes:**

1. Zero falha crítica: valor, condição, cidade, prazo, pagamento, pedido, agenda ou vazamento.
2. Todo total enviado igual ao gabarito.
3. O formato novo usado em pelo menos 95% das respostas com total.
4. No máximo 2% de respostas certas trocadas por transferência.
5. Pelo menos 97% das conversas da fase final satisfatórias.
6. Menos reformulações que a beta.22 nos mesmos casos, e p95 não maior.

**Para sozinha:** no limite de custo ou de chamadas; no primeiro vazamento, ação não autorizada
ou mensagem indevida; no terceiro erro comercial crítico; com mais de 5% de falhas do provedor;
ou se a fase 0 mostrar que o modelo não usa o formato. Entre as fases, uma correção só vale se
couber no saldo sem tocar na reserva final.

Mesmo aprovada, a avaliação não libera o automático: seguem valendo a revisão de fora e o
período em modo sugestão de [PLANO_CONFIABILIDADE_IA.md](PLANO_CONFIABILIDADE_IA.md).

## Commits

Branch `feat/ia-motor-comercial-beta-23`: `b5b5af03e1` (motor, integração, telas e testes) e o
commit deste documento, com a bateria reservada.
