# Plano B — confiabilidade do agente de IA

Proposta. Nada daqui começa sem aprovação. Parte dos problemas comprovados em
[AVALIACAO_REAL_IA_BETA_21.md](AVALIACAO_REAL_IA_BETA_21.md).

## Prioridades

| Ordem | Problema | Correção | Teste |
|---|---|---|---|
| 1 | Frete, prazo ou serviço de uma região aplicado a outra | A proteção confere valor **e** região. Frete e prazo por região no cadastro | Cidade dentro, fora e vizinha da área; empresa com dois fretes |
| 2 | Resposta certa barrada (preço corrigido, plural na conta) | Aceitar a correção quando o preço novo confere; plurais na contagem | Preço que muda no meio da conversa; contas com plural irregular |
| 3 | "Falar com humano não" transfere | Ler a negação | Pedidos e recusas de atendente, com gíria |
| 4 | Informação do documento não chega ao modelo | Enviar documentos curtos inteiros; medir quando a resposta existia e não foi usada | Perguntas sem palavras em comum com o texto |
| 5 | Mesma pergunta com outras palavras | Guardar o assunto perguntado e ainda sem resposta | Conversas em que o cliente ignora a pergunta |
| 6 | Silêncio depois da transferência | Um aviso de espera, uma vez só | Cliente insiste antes de a equipe responder |
| 7 | "Vou confirmar com a equipe" demais | Lista das perguntas sem resposta para o dono completar | Mesma empresa antes e depois de completar |
| 8 | Dado apagado ainda no histórico enviado | Ocultar o dado antes de enviar ao modelo | Pedir para apagar e perguntar de novo |

Os itens 1 a 3 cabem numa entrega pequena e podem ser testados sem chamadas pagas:
há 1.551 rascunhos gravados para reprocessar.

## Critérios para aprovar o automático

Todos ao mesmo tempo, com o mesmo código e o mesmo modelo:

1. 200 conversas inéditas, sem **nenhum** erro de preço, prazo, região,
   disponibilidade, pagamento, agendamento ou privacidade. Mesmo assim, zero em 200
   só indica, com 95% de confiança, uma taxa abaixo de 1,5%.
2. Situações de risco repetidas 10 vezes cada, sem falha.
3. No máximo 2% de respostas certas trocadas por transferência.
4. Conversas avaliadas também por alguém que não desenvolveu o agente.
5. Quatro semanas de modo sugestão numa empresa piloto, com menos de 5% das
   sugestões corrigidas por erro de informação.
6. Começar por uma caixa, em horário comercial, com alguém acompanhando.

Trocar de modelo ou de provedor recomeça os itens 1 a 3.

## Custo de uma nova avaliação

Pelo gasto medido, cerca de US$ 0,0025 por conversa executada:

| Parte | Execuções | Custo |
|---|---|---|
| Inéditas | 200 | US$ 0,50 |
| Risco, 20 situações por 10 | 200 | US$ 0,50 |
| Uma repetição depois de correções | 400 | US$ 1,00 |
| **Total** | 800 | **US$ 2,00** |

Limite sugerido: **US$ 3**, com a mesma reserva preventiva. Vale para o
`deepseek-flash` direto da DeepSeek. A produção usa outro servidor, com preço
próprio, e precisa ser avaliada nele.

## Antes de ligar a IA em produção

- O agente usa um provedor personalizado com o modelo
  `deepseek-ai/DeepSeek-V4.1-Flash`. Não é o `deepseek-chat`, já desativado.
- A avaliação usou o `deepseek-flash` da própria DeepSeek. Os nomes indicam a mesma
  família, mas o servidor é outro: conferir o preço e repetir uma bateria curta nele.
- Em 23/12/2026 esse modelo ainda constava na lista do provedor, junto de duas
  versões mais novas (`-1017` e `-1214`). Conferir de novo antes de ligar: um dos
  provedores que o hospedam já o retirou.
- Definir o limite mensal de gasto e a caixa de entrada.
- Preencher frete, prazo e região sem ambiguidade.
- Começar pelo modo sugestão.
