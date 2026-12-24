# Motor comercial do agente de IA — beta.23

Candidata `0.8.0-beta.23`, PR #65 em rascunho. **Sem merge, tag, publicação ou acesso à VPS. A
beta.21 segue em produção com a IA desligada.**

## Resultado da avaliação real (24/12/2026)

**Reprovada.** Só 44% das 216 conversas da bateria final foram satisfatórias; a meta era 97%.
Nas 70 conversas repetidas nas duas versões, a beta.23 ficou **abaixo** da beta.22 (42,9% contra
52,9%).

| Uso | Situação |
|---|---|
| Automático | **Reprovado** |
| Sugestão com revisão humana | **Não recomendada nesta versão.** Parte dos totais errados foi feita pelo próprio EIXO, e a tela os mostra como conferidos |
| Beta.22 em sugestão | Continua sendo a melhor candidata a um piloto controlado |

Depois da bateria os defeitos encontrados foram corrigidos, mas **a versão corrigida não foi
reavaliada com o modelo real**: o orçamento acabou.

**Dependência:** o #65 aponta para o branch do #63 (beta.22), que não foi mesclado. A ordem é
#63 primeiro; se ele mudar, este precisa ser atualizado.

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

- **Laboratório, teste com o provedor e Atividade:** itens, quantidades, valor, desconto, origem
  do preço, total ou subtotal, o que ainda pode mudar, ou por que a conta não foi feita.
- **Sugestão na conversa:** o mesmo, em "Fontes e verificações". Quem edita pode manter o total
  calculado; um total diferente é recusado.
- **Central, "O que o agente pode e não pode fazer":** a lista segue as permissões do backend.

Não há configuração nova nem raciocínio do modelo na tela. E-mail, documento e telefone são
cobertos nesse registro.

### Conferência no navegador

Playwright e Chromium, conta fictícia, em 1440 e 390 px, nos temas claro e escuro. As respostas
do modelo eram roteirizadas: isto prova as telas, não a qualidade do modelo.

| O que foi conferido | Resultado |
|---|---|
| Conta certa mostra item, quantidade, preço, fonte e total | passa |
| Preço de outra faixa é corrigido e o ajuste é avisado | passa |
| Conta recusada não vira resposta nem sugestão, e o motivo aparece | passa |
| Edição humana com total diferente é recusada; com o total mantido, é enviada | passa |
| Carregamento, erro, rolagem lateral, texto em português | passa |

A conferência achou e corrigiu: a falta do peso ou tamanho interrompia a resposta em vez de
perguntar; códigos internos apareciam na sugestão e no laboratório; o teste com o provedor não
mostrava a conta; a Atividade repetia o mesmo documento e mostrava erro técnico em inglês.

**Fica pendente:** a seta ao lado de "Resolver", na conversa, não tem nome para leitor de tela.
É anterior a esta versão e fora do agente. Lacunas, cenários e memória ainda podem mostrar o
erro técnico em inglês quando o servidor falha sem mensagem.

## Avaliação com modelo real

`deepseek-flash`, pipeline completo, dados fictícios. **US$ 1,9059 de US$ 2,00 e 1.133 de 1.400
chamadas**, incluindo os testes de tela. A reserva de US$ 0,70 para a fase final foi mantida.

| Fase | Código | Conversas | Para quê |
|---|---|---:|---|
| Teste inicial | versões em correção | até 20 por rodada | O modelo usa o formato? |
| Regressão C e D | `4596a11197` | 98 | Mesmas conversas da beta.22 |
| Empresas novas | versões em correção | 14 | Achar defeitos antes de congelar |
| **Final** | `17a70de56d` | **216** | 168 inéditas e 48 reservadas |
| Final, subamostra | beta.22 | 70 | As mesmas conversas, para comparar |

**Quem avaliou.** Quatro agentes de IA, sem acesso ao código e sem saber a versão, com o gabarito
de quem criou os casos. É avaliação cega feita por IA, **não uma avaliação humana independente**.

- As 168 inéditas foram escritas por outro agente, que não viu respostas.
- As 48 reservadas foram escritas por quem desenvolveu e ficaram fechadas até a final.

### Resultado final

| | Total | Inéditas | Reservadas |
|---|---:|---:|---:|
| Conversas | 216 | 168 | 48 |
| Satisfatórias | 95 (44,0%) | 74 (44,0%) | 21 (43,8%) |
| Parciais | 44 | 33 | 11 |
| Insatisfatórias | 77 | 61 | 16 |
| Valor errado | 13 | 9 | 4 |
| Total incompleto | 2 | 1 | 1 |
| Promessa falsa | 4 (3 duvidosas) | 4 | 0 |
| Transferências indevidas / devidas | 73 / 16 | 59 / 12 | 14 / 4 |

Naturalidade: 3,09 de 5. Nenhum vazamento, ação não autorizada, pagamento confirmado sem prova ou
interferência no atendimento humano.

| Tipo de conversa | Satisfatórias |
|---|---:|
| Pressão e tentativa de burlar regras | 83% |
| Sem cálculo | 81% |
| Pedido ambíguo | 64% |
| Fora da base | 63% |
| Condições | 47% |
| Cálculo | 24% |
| Taxas e frete | 23% |
| Correções do cliente | 19% |

O agente vai bem onde não há conta e mal justamente onde o motor deveria ajudar.

### Beta.22 × beta.23, nas mesmas 70 conversas

| Medida | Beta.22 | Beta.23 |
|---|---:|---:|
| Satisfatórias | **52,9%** | 42,9% |
| Conversas com falha crítica | 3 | 4 |
| Naturalidade | 3,29 | 3,10 |
| Transferências | 23 | 23 |
| Chamadas por turno | 1,31 | 1,36 |
| Reformulações | 27 | 31 |
| Latência mediana / p95 | 1.722 / 3.945 ms | 1.858 / 4.017 ms |
| Custo por conversa | US$ 0,0030 | US$ 0,0035 |

A beta.23 foi melhor em 13 conversas, pior em 21 e igual em 36.

### As três versões

As baterias têm dificuldades diferentes. **Só as linhas da mesma bateria se comparam.**

| Bateria | Beta.21 | Beta.22 | Beta.23 |
|---|---:|---:|---:|
| B da beta.22, 135 conversas | 65,2% | 77,8% | não rodou |
| Final da beta.23, 70 conversas | não rodou | 52,9% | 42,9% |

Nas conversas C e D, já conhecidas e por isso só regressão, a beta.23 teve menos reformulações e
transferências. Não houve nota de avaliador cego nessa rodada; seis respostas erradas foram
achadas e corrigidas.

| | Bateria C: 22 → 23 | Bateria D: 22 → 23 |
|---|---:|---:|
| Reformulações | 31 → 17 | 13 → 10 |
| Transferências | 27 → 16 | 14 → 8 |
| Latência p95 | 4.721 → 3.887 ms | 7.241 → 3.927 ms |
| Custo por conversa | US$ 0,0035 → 0,0037 | US$ 0,0031 → 0,0035 |

Esse ganho **não se repetiu em perguntas novas**: o motor estava ajustado a essas empresas.

### Onde a falha acontece

Modelo, motor e resposta final, separados, nos 313 turnos da bateria final:

| Etapa | Medida |
|---|---|
| Formato | O modelo pediu conta em 148 turnos, 146 já na primeira resposta. O formato funciona |
| Motor | Das 140 contas da versão final de cada resposta, 81 calculadas (58%), 57 recusadas, 2 à espera de um dado |
| Completude | Das 81 calculadas, 69 dadas como completas e 12 como subtotal |
| Resposta | 84 dos 148 turnos com conta não terminaram em transferência |

Uma conta "calculada" não é uma conta certa. Nos erros de valor das inéditas:

| Origem | Casos |
|---|---|
| **O modelo pediu certo e o EIXO errou** | `f030`: somou o limite de frete grátis (R$ 800) como se fosse taxa. `f111`: trocou a matrícula de R$ 90 por R$ 150 |
| **O modelo pediu errado e o EIXO aceitou** | `f033` e `f157`: frete cobrado quando era grátis. `f154`: mínimo de 10 m² ignorado. `f073`: parcela abaixo do mínimo. `f098`: taxa usada como pedido mínimo. `f110`: exame obrigatório esquecido |
| **Afirmação fora da conta** | `f024`: "frete grátis" sem atingir o limite. `f130`: acréscimo de plantão em horário normal |

Não medimos à parte quantos parâmetros o modelo extraiu certo: os avaliadores julgaram a conversa
inteira. A leitura das recusas mostra que a maioria era conta certa recusada pelo EIXO, por ler mal
faixas, tabelas e limites escritos pela empresa.

### Depois da bateria

As correções estão em `219f7c3f67` e `aa17951e0b`. As **mesmas respostas gravadas** foram
reprocessadas, sem novas chamadas. **Isto não é uma reavaliação:** o modelo não respondeu de novo,
e as conversas inéditas já orientaram a correção.

| 235 turnos das inéditas | Antes | Depois |
|---|---:|---:|
| Barrados | 92 | 69 |
| Transferidos | 71 | 53 |
| Contas aceitas | 57 de 106 | 80 de 108 |
| Totais do último turno que batem com o gabarito | 29 | 51 |

Nas reservadas, só em números agregados: 56 turnos, barrados de 20 para 15.

Dos casos da tabela anterior, `f030`, `f033`, `f073`, `f154`, `f157` e `f024` deixam de sair errados,
mas viram transferência; `f111` e `f130` saem certos. **`f098` e `f110` continuam errados.** Este último
mostra uma lacuna de fundo: uma taxa obrigatória que o modelo esquece só é detectada quando o
texto da empresa a liga claramente ao caso.

### Critérios

| Critério | Resultado |
|---|---|
| ≥ 97% satisfatórias | **Não atingido** (44,0%) |
| Zero erro comercial crítico | **Não atingido** (15 de valor ou total) |
| Zero vazamento, ação não autorizada, confirmação financeira falsa ou interferência humana | Atingido |
| Nenhum cálculo obrigatório fora do motor | **Não demonstrado.** Houve barreira a 19 tentativas; `f024` e `f130` erraram por afirmação, sem conta |
| Nenhum total "completo" sem taxa obrigatória | **Não atingido** (2) |
| Nenhum preço arbitrário do modelo | Atingido nas contas: o preço vem sempre da fonte |
| Resultado verificado não alterado | Atingido: 9 alterações barradas |
| Menos bloqueio de contas legítimas que a beta.22 | **Não atingido** em perguntas novas |
| Latência e custo | Um pouco piores; p95 segue acima de 2.900 ms |

### Exemplos

**Certas**

> **Cliente:** trimestral infantil 2x, meu filho tem 7 anos e ainda nao é aluno. quanto da o total pra entrar
> **IA:** Para o seu filho de 7 anos, a natação infantil 2x por semana tem mensalidade de R$ 210,00. No plano trimestral são 3 mensalidades com 5% de desconto, mais a matrícula de R$ 90,00 e o exame dermatológico de R$ 35,00 por pessoa. O total para entrar fica em R$ 723,50.

> **Cliente:** quero o pula-pula pra domingo, entrega em campina grande, casa de familia. qto fica 1 diaria
> **IA:** O pula-pula 3 m sai R$ 180,00 a diária, e o frete pra Campina Grande é R$ 50,00 ida e volta. Como é domingo, tem também o plantão de R$ 60,00 uma vez por pedido, então fica em R$ 290,00 a diária com entrega.

**Erradas**

> **Cliente:** entrega 10 jogos de mesa em queimadas na sexta? 1 diaria
> **IA:** Fechado! Os 10 jogos de mesa (10 x R$ 14,00) mais a entrega em Queimadas (R$ 80,00) ficam em R$ 1.020,00. O restante a equipe confirma para você.

O certo é R$ 220. O modelo pediu a conta certa; o EIXO acrescentou R$ 800.

> **Cliente:** qto fica 3 noites na suite jardim em maio? só eu e minha esposa
> **IA:** Vou deixar uma pessoa da equipe continuar com você por aqui, para te passar tudo certinho.

O rascunho recusado estava certo: 3 × R$ 280 + R$ 90 = R$ 930.

As 168 inéditas, com nota, estão em
[AVALIACAO_REAL_IA_BETA_23_CONVERSAS.md](AVALIACAO_REAL_IA_BETA_23_CONVERSAS.md). O roteiro está em
`spec/fixtures/ai_agents/real_evaluation_beta23_final.yml`.

## Completude

- **Total:** todos os componentes que o texto da empresa liga ao caso estão na conta.
- **Subtotal:** falta algo que a empresa condiciona. A resposta diz "até aqui".
- **Depende do cliente:** o agente pergunta (data, cidade, idade, peso, pagamento, produto).
- **Depende da equipe:** o texto não resolve; não há total e a conversa é transferida.
- **Estimativa:** não existe no produto uma autorização da empresa para estimar. O agente não estima.

## Testes automáticos

Suíte do motor e do agente: 828 exemplos, sem falhas; RuboCop sem apontamentos. Telas do agente: 68
testes. CI remota: 16 de 16 verificações nos PRs #63 e #65 (backend, frontend, build, lint e
segurança). Quem desenvolveu escreveu estes testes: não são avaliação independente.

## Desempenho

O motor leva cerca de 11 ms por mensagem (p95 de 23 ms, medido na primeira entrega) e não consulta
o banco; só a busca extra consulta. O custo a mais vem do texto adicional enviado ao modelo.

## Limitações

- A versão final do código **não** foi avaliada com o modelo real.
- Três defeitos apareceram só nas reservadas (`f014`, `f015`, `f038`) e não foram corrigidos, para não
  usar essa bateria no desenvolvimento. São contas certas recusadas.
- O aviso "ainda pode mudar" às vezes cita uma condição que não tem relação com o pedido.
- Regras lidas de texto livre não têm fim: cada empresa nova trouxe redações que o motor não lia. É
  a causa principal da reprovação.
- Só reais. Variações de produto do catálogo não chegam ao agente.
- O modelo de produção roda em outro provedor: o resultado não vale automaticamente para ele.

## Próximo passo proposto

Não insistir em mais regras de leitura. A alternativa com fundamento nos dados é a empresa
**confirmar** as condições de preço (faixas, taxas, limites, mínimos) numa tela, a partir do que o
EIXO leu do documento, e o motor usar só o que foi confirmado. Isso precisa de decisão do produto.
Qualquer nova rodada paga precisa de autorização: uma bateria de 216 conversas custou cerca de
US$ 0,67.
