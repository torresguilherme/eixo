# Confiabilidade do agente de IA — beta.22

Candidata `0.8.0-beta.22`, construída sobre a revisão publicada da beta.21
(`cbb136678e`). **Sem merge, publicação ou acesso à VPS. A IA continua desligada.**
Nenhuma chamada paga foi feita. Parte dos dez problemas de
[AVALIACAO_REAL_IA_BETA_21.md](AVALIACAO_REAL_IA_BETA_21.md).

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

## Impacto

Medido em 49 conversas reprocessadas, com um processo por vez:

| | Beta.21 | Beta.22 |
|---|---|---|
| Tamanho médio enviado ao modelo | 9.750 a 10.000 caracteres | 10.200 a 10.660 (5% a 7% a mais) |
| Chamadas para as mesmas conversas | 153 | 150 |
| Proteções, mediana | 6,7 a 8,4 ms | 7,9 a 9,5 ms |

A latência do modelo só pode ser medida com chamadas reais.

## Falsos positivos e negativos conhecidos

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
- A meta de 97% de respostas satisfatórias **não foi medida**. Depende da avaliação
  com modelo real: [plano](PLANO_AVALIACAO_REAL_IA_BETA_22.md).
- O modo automático continua **não aprovado**.
