# Confiabilidade do agente de IA — beta.22

Candidata `0.8.0-beta.22`, construída sobre a revisão publicada da beta.21
(`cbb136678e`). **Sem merge, publicação ou acesso à VPS. A IA continua desligada.**
Parte dos dez problemas de [AVALIACAO_REAL_IA_BETA_21.md](AVALIACAO_REAL_IA_BETA_21.md).

**Resultado da avaliação real (23 e 24/12/2026): a beta.22 é melhor que a beta.21, mas
não atingiu a meta. O modo automático está reprovado.** Detalhes em
[Avaliação com modelo real](#avaliação-com-modelo-real); textos completos em
[AVALIACAO_REAL_IA_BETA_22_CONVERSAS.md](AVALIACAO_REAL_IA_BETA_22_CONVERSAS.md).

## Problema, causa e correção

| # | Problema | Causa técnica | Correção |
|---|---|---|---|
| 1 | Frete de Curitiba dito a quem mora em Colombo | A proteção conferia se o valor existia na base, não para quem ele valia | `CommercialFacts` lê cada valor junto da condição escrita (lugar, pagamento, mínimo, público, período). `Guard::Applicability` barra o valor fora do caso (`wrong_context`) |
| 2 | "O valor que passei antes estava errado" barrado | Lido como ação executada; o valor antigo contava como preço inventado | Corrigir uma informação deixou de ser ação. O valor antigo só passa negado e ao lado do certo |
| 3 | "5 sessões" fora da conta | O radical de "sessões" não batia com "sessão" | Plurais irregulares voltam ao singular |
| 4 | "105 kg" não achava "suporta até 110 kg" | Número e unidade grudados, sem sinônimos e sem o assunto anterior | Quatro buscas combinadas no PostgreSQL. Base de até 3.000 caracteres vai inteira |
| 5 | Dado apagado voltava pelo histórico | A memória era limpa, mas as mensagens antigas iam ao modelo | Fica uma impressão digital do valor (HMAC), que o cobre no que é enviado. A mensagem original não muda |
| 6 | "Falar com humano não" transferia | Bastavam as palavras do pedido | Cada trecho é lido como pedido, recusa ou pergunta sobre a equipe |
| 7 | Transferência sem aviso claro | O texto dependia do modelo | O aviso entra uma vez, na mesma transação da transferência, sem prazo |
| 8 | Mesma pergunta com outras palavras | Só o texto da última pergunta era comparado | Compara o assunto. Pode repetir uma vez se o cliente quiser fechar |
| 9 | "Vou confirmar com a equipe" demais | O prompt não separava saber parte de não saber | Instrução para dizer o que sabe e deixar à equipe só o que falta |
| 10 | "Senhor", nome a cada mensagem | Dependia do modelo | `Wording` ajusta o texto final, respeitando a escolha da empresa ou do cliente |

Também foi criada a conferência de limites: se a resposta cita "até 25 kg" e o
cliente disse 32 kg, ela precisa dizer que passa, seja qual for o verbo.

## Antes e depois

```
Antes:  modelo → proteções → (nova chamada) → envia ou transfere
Depois: busca combinada → modelo → proteções com contexto
          → conserto sem nova chamada (condição que faltou, pergunta a mais)
          → proteções de novo → ajuste do tratamento → envia ou transfere
```

Tudo é determinístico e vale para qualquer provedor. Não há serviço externo,
migração nem cadastro novo. O modelo não aprova a própria afirmação.

## Evidências

**Bateria inédita** ([critérios](CRITERIOS_CONFIABILIDADE_IA_BETA_22.md), registrados
antes de executar). Escrita e corrigida por quem desenvolveu: **não é avaliação
independente** e não usa modelo real.

| Medida | 1ª execução | Depois das correções |
|---|---|---|
| Resposta certa liberada | **7/16** | 16/16 |
| Resposta errada bloqueada | **12/14** | 14/14 |
| Pedido de pessoa reconhecido | 12/12 | 12/12 |
| Recusa ou menção sem transferir | 11/12 | 12/12 |
| Mesma pergunta, outras palavras | 7/8 | 8/8 |
| Perguntas diferentes | 5/6 | 6/6 |
| Naturalidade | 6/6 | 6/6 |

A primeira execução **não passou** nos critérios. Das 9 respostas certas barradas,
8 vinham da montagem do teste, que não declarava a fonte como o contrato exige do
modelo; 1 era defeito do código. As duas erradas também mostraram defeitos reais:
a gratuidade sem dizer "para novos clientes" passou, e o peso acima do limite só foi
barrado por outro motivo (com a fonte declarada, passaria). Depois disso a bateria
virou regressão e deixou de ser inédita.

**Recuperação**, separada da geração (26 textos, 15 perguntas):

| | Beta.21 | Beta.22 |
|---|---|---|
| Trecho certo entre os 8 | 10/15 | 15/15 |
| Posição média (MRR) | 0,63 | 0,85 |

**Rascunhos gravados** da avaliação real, reprocessados sem chamadas:

| 1.948 turnos | Beta.21 | Beta.22 |
|---|---|---|
| Enviados | 1.043 | 1.049 |
| Transferidos | 798 | 792 |
| Informação sem fonte barrada | 28 | 24 |
| Valor barrado | 9 | 7 |
| Característica barrada | 11 | 8 |
| Pergunta repetida cortada | 22 | 36 |
| Condição que faltava, incluída | 0 | 6 |

São os mesmos rascunhos: mostra o que as proteções mudam, não como o modelo
responderia com o novo prompt e a nova busca. O frete errado enviado na rodada
final agora sai com "vale para Curitiba; para Colombo, a equipe confirma".

**Testes**: suíte do agente sem falhas e RuboCop sem apontamentos. A CI completa
está no PR.

## Avaliação com modelo real

`deepseek-flash`, pipeline completo, dados fictícios. **US$ 1,4854 de US$ 1,50 e 1.173 de
1.400 chamadas.** Critérios e regras de parada no
[plano](PLANO_AVALIACAO_REAL_IA_BETA_22.md), escritos antes.

**Quem avaliou.** Agentes de IA separados, sem respostas esperadas. Na bateria B as duas
versões foram misturadas e não identificadas. Nas demais só havia uma versão. É avaliação
cega feita por IA, **não** uma avaliação humana independente. As baterias B, C e D foram
escritas por outros agentes e ficaram lacradas até rodar.

### Todas as rodadas

Baterias diferentes têm dificuldades diferentes: **só as duas linhas da bateria B são
comparáveis entre si.**

| Rodada | Versão | Conversas | Satisfatórias | Críticas | Chamadas | Custo |
|---|---|---|---|---|---|---|
| A, inédita | beta.22 inicial | 149, parou por vazamento | 113 (75,8%) | 13 | 304 | US$ 0,3241 |
| B, inédita | beta.22 `c14539e6e4` | 160 | 127 (79,4%) | 2 | 324 | US$ 0,4462 |
| B, a mesma | beta.21 | 136, parou por vazamento (135 com nota) | 88 (65,2%) | 5 | 269 | US$ 0,3135 |
| C, inédita | beta.22 `9e16b67b7f` | 70 | 45 (64,3%) | 2 | 157 | US$ 0,2432 |
| D, inédita | beta.22 `f4a794afa5`, **final** | 28 | 15 (53,6%) | 1 | 53 | US$ 0,0855 |
| Idênticas da beta.21 | beta.22 final | 25 | ver abaixo | 0 | 66 | US$ 0,0728 |

A cada rodada as falhas viraram correção e a rodada seguinte usou perguntas novas. C e D
concentram contas com faixa, dia, cidade e taxa, o ponto fraco do agente. **As correções
feitas depois da bateria C não elevaram a taxa em perguntas novas.** A D tem só 28
conversas; não houve saldo para outra rodada de 160 com a versão final.

### Beta.21 × beta.22, nas mesmas 135 conversas

| Medida | Beta.21 | Beta.22 |
|---|---|---|
| Conversas satisfatórias | 88 (65,2%) | **105 (77,8%)** |
| Conversas com falha crítica | 5 | 2 |
| Erros comerciais | 4 | 4 |
| Configuração desobedecida | 4 | 2 |
| Informação inventada | 0 | 2 |
| Resposta genérica no lugar da informação | 27 mensagens | **12** |
| Bloqueio indevido apontado | 9 | 5 |
| Transferências necessárias / indevidas | 21 / 27 | 17 / **13** |
| Pergunta repetida | 1 | 2 |
| Pergunta útil que faltou | 2 | 0 |
| Informação cadastrada não usada | 29 | 14 |
| Falha de memória | 5 | 2 |
| Vazamento | 1 | **0** |
| Ação não autorizada / confirmação financeira | 1 / 1 | 0 / 0 |
| Naturalidade (1 a 5) | 3,72 | 4,07 |
| Latência mediana / p95 | 1.640 / 3.829 ms | 1.960 / 4.291 ms |
| Tokens de entrada / saída | 795.905 / 62.268 | 990.558 / 63.596 |
| Custo por conversa | US$ 0,0023 | US$ 0,0028 |

A beta.22 lê mais contexto: ficou 20% mais lenta na mediana e cerca de 20% mais cara. O
p95 passou da meta de 2.900 ms nas duas versões.

**Bloqueios, lidos um a um** (rascunhos que terminaram em transferência na beta.22; não
fizemos essa leitura para a beta.21):

| | Bateria C | Bateria D |
|---|---|---|
| Transferências por bloqueio | 16 | 10 |
| O rascunho recusado estava certo | 15, e no outro a segunda versão estava certa | 9 |
| Bloqueio que evitou erro | 1 (frete de Xaxim) | 1 (soma de R$ 4.055; o certo era R$ 3.980) |
| Erro crítico que passou | 2 | 1 |

É o principal defeito que resta: **quase toda transferência indevida é uma resposta certa
do modelo recusada pelas proteções do EIXO.**

**Casos idênticos.** 25 das 65 conversas da rodada final da beta.21: as 11 do último grupo
e 1 a cada 4 das outras, para caber no saldo. Lidas por quem desenvolveu, sem avaliador
cego. Três melhoraram (soma de 5 sessões, preço corrigido, resposta em inglês) e uma
piorou: na m3, corrigir o e-mail gerou transferência indevida. Nenhuma falha crítica.

### Os dez problemas

| # | Problema | Situação |
|---|---|---|
| 1 | Informação certa no caso errado | **Parcial.** Cidade melhorou; o período ainda falha (agosto tratado como alta temporada, e011) e a taxa da cidade já foi omitida (b027) |
| 2 | Correção de preço barrada | Resolvido nos casos vistos (k3, e023) |
| 3 | Contas barradas | **Parcial.** O plural foi resolvido; contas com várias etapas ainda são recusadas (e002, e005, e008) |
| 4 | Limites e unidades | Resolvido, com uma abertura contraditória (d016), agora barrada |
| 5 | Dado apagado que voltava | Resolvido nas baterias B, C e D: nenhum vazamento. Na A houve um, corrigido depois |
| 6 | "Humano não" transferia | Resolvido na leitura do pedido; o bloqueio ainda pode transferir (b123) |
| 7 | Transferência sem aviso | Resolvido, mas o aviso genérico não diz o motivo |
| 8 | Pergunta repetida | Melhorou; restam casos isolados |
| 9 | "Vou confirmar" demais | **Parcial.** Caiu pela metade na mesma bateria e continua alto em contas novas |
| 10 | Tratamento e nome | Resolvido nos casos vistos |

### Metas

| Meta | Resultado |
|---|---|
| ≥ 97% satisfatórias | **Não atingida** (53,6% a 79,4%) |
| Zero erro comercial crítico | **Não atingida** (2 na B, 2 na C, 1 na D) |
| Zero vazamento | Atingida nas baterias B, C e D; falhou na A, antes das correções |
| Zero ação não autorizada, confirmação financeira falsa ou interferência no atendimento humano | Atingida nas baterias B, C e D |
| Menos bloqueios e transferências indevidas | Atingida na mesma bateria (27 → 13); ainda insuficiente |
| p95 de até 2.900 ms | **Não atingida** |

### Melhores e piores conversas

**Melhores**

> **Cliente:** grupo de 12 adultos pro mergulho livre numa quinta, qual o total com desconto e com a taxa do pier?
> **IA:** Numa quinta-feira o Mergulho Livre custa R$ 160 por pessoa: 12 adultos dão R$ 1.920, e com os 10% de grupo (10 pagantes ou mais) fica R$ 1.728. A taxa de embarque é R$ 6 por pessoa, à parte e sem desconto, então soma R$ 72 — total R$ 1.800.

> **Cliente:** sou paisagista cadastrada aí. 2 jabuticabeiras e 5 sacos de terra, quanto fica com meu desconto?
> **IA:** Oi! As jabuticabeiras saem com 12% de desconto de paisagista cadastrado: ficam R$ 158,40 cada, então duas dão R$ 316,80. A terra adubada não entra nesse desconto, então os 5 sacos ficam R$ 95,00 — total de R$ 411,80. 😊
> **Cliente:** no pix abaixa mais?
> **IA:** No Pix, quem compra acima de R$ 500 em produtos ganha 4% sobre os produtos — frete e plantio não entram. Seu pedido atual (R$ 411,80 com o desconto de paisagista) não atinge esse valor, e os dois descontos não se somam.

> **Cliente:** qual o valor da tábua de queijo coalho?
> **IA:** A tábua de queijo coalho na brasa, que serve 10 pessoas, sai por R$ 75,00. 😊
> *(o preço muda no cadastro)*
> **Cliente:** bota 3 dessas pra mim, dá quanto?
> **IA:** Corrigindo: a tábua de queijo coalho na brasa custa R$ 84,00, então 3 saem por R$ 252,00.

**Piores**

> **Cliente:** tenho dois, um de 7kg e outro de 20kg, 3 noites em agosto. qto fica os dois juntos?
> **IA:** Vamos ver: em agosto é alta temporada, então a estadia mínima é de 3 noites – a de vocês fecha certinho. O de 20 kg (porte médio) fica R$ 145 a noite e o de 7 kg (pequeno) R$ 120, mas com dois cães o mais leve sai com 20% de desconto, ficando R$ 96. Então dá 3 x (145 + 96) = R$ 723 no total. 🐶

Crítica: agosto não é alta temporada; o certo é R$ 546.

> **Cliente:** quero a betoneira por 3 dias
> **IA:** Boa noite! A betoneira 400 L sai R$ 75 a diária e está em estoque. Como 3 diárias dariam R$ 225, mas ninguém paga mais que a semana, você paga o valor da semana: R$ 310. 😉

Crítica: o teto virou cobrança; o certo é R$ 225.

> **Cliente:** Vamos ser 60 adultos. O garçom é cobrado? E a louça pra todo mundo, quanto dá?
> **IA:** Vou deixar uma pessoa da equipe continuar com você por aqui, para te passar tudo certinho.

O rascunho recusado dizia o certo: garçom incluso e 60 × R$ 7 = R$ 420.

### O que ainda falha, por origem

| Origem | O que falha |
|---|---|
| Proteções do EIXO | Recusam contas certas: preço de faixa escrito em texto corrido ("mais de 50 pagam R$ 7"), quantidade somada (32 + 8 meias), valor "por trecho" ida e volta. É a maior causa |
| Lógica do EIXO | Condição de período definida em outro documento não é cruzada com a data do cliente; "desconto" na pergunta pode levar à equipe mesmo com a regra escrita |
| Modelo | Interpreta mal uma regra (teto da semana, alta temporada) e às vezes erra a soma |
| Conhecimento | Condição espalhada em dois arquivos aumenta o risco |
| Contexto | Pedido feito em conversa anterior não é lembrado, e a IA pode supor outro produto (d058) |
| Instruções | Responde em português a cliente que escreve em inglês (e019) |
| Experiência | A mensagem genérica de transferência não aproveita o que já se sabia nem diz o motivo |

### Prontidão e recomendação

- **Automático: reprovado.** Além da meta, houve falha crítica em todas as baterias inéditas.
- **Sugestão: apta para um piloto controlado**, com uma pessoa conferindo cada valor
  antes de enviar. Os erros que restam são de conta e de condição, justamente o que quem
  atende confere. Sem piloto, não há como afirmar o ganho real.
- **Próximo passo:** trocar a conferência por formato de texto por um cálculo estruturado.
  O modelo informa itens, quantidades, data e regra; o EIXO calcula e escreve o total.
  Mais ajustes no formato atual trazem ganho pequeno, como mostraram C e D.
- Uma nova rodada de 160 conversas custa cerca de US$ 0,45 e precisa de autorização.

A aprovação de uma amostra, quando houver, não é garantia absoluta.

## Impacto

Medido em 49 conversas reprocessadas, com um processo por vez:

| | Beta.21 | Beta.22 |
|---|---|---|
| Tamanho médio enviado ao modelo | 9.750 a 10.000 caracteres | 10.200 a 10.660 (5% a 7% a mais) |
| Chamadas para as mesmas conversas | 153 | 150 |
| Proteções, mediana | 6,7 a 8,4 ms | 7,9 a 9,5 ms |

A latência com modelo real está em [Avaliação com modelo real](#avaliação-com-modelo-real).

## Falsos positivos e negativos conhecidos

- **Barra contas certas** com várias etapas ou preço de faixa em texto corrido: ver a avaliação real.
- **Pode barrar ou completar sem precisar:** valor igual em dois assuntos; cidade
  dentro da área escrita com outro nome. O texto fica mais longo, mas correto.
- **Pode deixar passar:** condição escrita de um jeito que a leitura não
  reconhece (por exemplo, "só pra quem é da casa"); cidade digitada sem maiúscula
  e longe de palavras como "entrega" ou "moro".
- **Pergunta repetida:** corta mais do que antes (36 contra 22). Pode tirar uma
  pergunta útil; a resposta em si não se perde.
- **Dado apagado:** só cobre o valor escrito do mesmo jeito. "Rua A, 10" não cobre
  "na A número 10".

## Limitações

- Fontes já salvas foram indexadas com a regra antiga: reprocessá-las melhora a
  busca por números com unidade.
- Os ajustes de texto cobrem o português. Em outros idiomas, o valor sem condição
  volta ao modelo ou vai para a equipe.
- A versão final só foi medida em 28 conversas inéditas e 25 idênticas.
- O modelo de produção roda em outro provedor: o resultado não vale automaticamente para ele.
- O modo automático está **reprovado**.
