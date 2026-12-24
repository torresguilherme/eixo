# Conhecimento comercial confirmado (0.8.0-beta.24)

Candidata, sem merge, tag ou publicação. A produção continua na beta.21, com a IA desligada.

## 1. Decisão sobre a base (registrada antes da implementação)

**A beta.24 parte da beta.22 (`161de5ab51`), e não da beta.23.**

| Evidência | beta.22 | beta.23 |
|---|---|---|
| Respostas satisfatórias, mesmas conversas | 52,9% | 42,9% |
| Situação | rascunho, PR #63 | reprovada, PR #65 |

Os erros próprios da beta.23 vieram de um só lugar: código que lia frases livres dos documentos e
decidia sozinho o que era preço, taxa, limite ou condição (limite de R$ 800 cobrado como taxa, frete
cobrado quando era grátis, alta temporada no mês errado). Corrigir frase por frase só aumentaria o
conjunto de expressões, sem dar garantia para a empresa seguinte.

| Peça da beta.23 | Decisão | Motivo |
|---|---|---|
| Leitura de condições, taxas, faixas, calendário e "correções" em texto livre | **Descartada** | Causa da regressão |
| Regras de completude deduzidas do texto | **Substituída** pelas condições publicadas | Só a empresa sabe o que é obrigatório |
| Pedido de cálculo no mesmo JSON, com `{{t1}}` no texto | Reaproveitada, com contrato novo | Funciona com qualquer provedor e não gera chamada extra |
| Conta mostrada no Laboratório, na Atividade e na Sugestão | Reaproveitada | Transparência validada no navegador |
| Mudanças nas proteções para aceitar as contas | **Descartadas** | A conta agora é escrita pelo EIXO; a proteção da beta.22 fica como estava |

## 2. Como funciona

| Quem | Faz |
|---|---|
| Modelo | Entende o cliente e conversa. Diz **o que** calcular: produto, quantidade, cidade, data |
| EIXO | Busca o preço no catálogo, escolhe as condições publicadas, calcula e escreve os valores |
| Empresa | Confirma e publica as condições. Nada lido de um texto vale antes disso |

Uma só fonte: o preço continua no catálogo; as condições ficam em **Catálogo > Condições
comerciais** (`commercial_rules` e suas versões). O simulador e o agente chamam o mesmo
`CommercialRules::Engine`. As propostas usam o mesmo catálogo, mas **ainda não aplicam as
condições** (ver limitações).

O modelo não tem campo para informar preço, taxa ou desconto. Quantidade, cidade, data e respostas
só entram se o cliente as escreveu. O valor que o modelo soma por conta própria não é enviado.

## 3. Condições suportadas

Preço especial (inclusive por faixa), pacote, desconto, acréscimo, taxa, entrega, mínimo e
parcelamento. Dependem de: quantidade, duração, subtotal, pagamento, cidade, época do ano, dia da
semana, entrega ou retirada e uma pergunta de sim ou não ao cliente.

"Acima de" e "a partir de" são comparações diferentes. Se o texto não diz qual é, a pessoa escolhe.

**Ordem do cálculo:** preço, acréscimos, descontos, subtotal, taxas, entrega, mínimo e parcelas.

| Situação | O que o EIXO faz |
|---|---|
| Regra do produto, da categoria e geral | Vale a mais específica |
| Mesma especificidade | Vale a que tem mais condições ou validade |
| Ainda empatadas, com valores diferentes | Conflito: não publica; se surgir no pedido, a equipe confirma |
| Vários descontos | A empresa diz se somam, se vale o maior ou se a equipe decide. Nunca um sobre o outro |
| Taxa obrigatória | Entra sempre que a situação vale |
| Taxa opcional | Só quando o cliente pede |
| Entrega grátis | Compara com o subtotal já com desconto |
| Vencida, desativada ou produto desativado | Não entra |
| Encontrada e ainda não revisada | Não soma, e o valor passa a ser "subtotal" |

## 4. Confirmação e publicação

Sugerida ou rascunho → confirmada → publicada → desativada. Cada versão guarda autor, data, origem e
página. Mudar uma condição em uso cria outra versão; a antiga vale até a nova ser publicada.

- Sugestões vêm de textos, FAQ, PDF, DOCX, XLSX e CSV, por leitura local, sem modelo e sem custo.
  A leitura só aponta trechos com valores: não tenta interpretar qualquer documento.
- Trocar um documento fecha as sugestões que saíram dele e avisa nas condições em uso que o texto mudou.
- Antes do envio, o agente confere se preço e condições continuam os mesmos. Se mudaram, não envia.
- Só administradores editam, confirmam e publicam; os agentes consultam e simulam.

![Revisão com o texto original](imagens/beta-24/revisao.png)
![Contradição impede a publicação](imagens/beta-24/conflito.png)
![Condições em uso](imagens/beta-24/em-uso.png)
![Simulador no celular e no tema escuro](imagens/beta-24/simulador-celular-e-escuro.png)
![Sugestão com a conta aberta](imagens/beta-24/sugestao.png)

## 5. O que o agente responde

| Caso | Resposta |
|---|---|
| Tudo conhecido | Itens, taxas, entrega e total |
| Falta algo do cliente | Uma pergunta objetiva |
| Falta algo da empresa | "Subtotal", as taxas já conhecidas e o que a equipe confirma |
| Conflito | A equipe confirma o valor |
| Pergunta sem conta | Responde como na beta.22, com os textos da empresa |

## 6. Esforço para a empresa

Três empresas fictícias, no navegador. Cliques e campos foram contados por um roteiro automático;
**não são medida de pessoas reais**.

| Empresa | Condições | Cliques | Campos |
|---|---|---|---|
| Barbearia, preço fixo | 0 | 0 | 0 |
| Estúdio, pacote e matrícula | 2 | 7 | 4 |
| Louças, entrega, desconto e taxa | 3 | 11 | 10 |

A barbearia usou o agente com cálculo sem configurar nada.

## 7. Comparação local, sem chamadas pagas

**Cobertura do cálculo.** As oito empresas da avaliação da beta.23 (fora da bateria reservada)
tiveram suas 53 condições cadastradas. Com o pedido já em campos, 110 de 113 casos chegam ao
resultado esperado. Os outros 3 não têm como ser cadastrados.

> Isso mostra que o motor calcula certo **quando o pedido é entendido certo**. Não mede um modelo
> real. As condições foram cadastradas por quem escreveu o motor, conhecendo as perguntas.

Nos mesmos 35 casos com total, as respostas reais gravadas disseram o total certo sem transferir
em 13 (beta.22) e 11 (beta.23). Não há número equivalente da beta.24 sem um modelo real.

**Reprocessamento das respostas da beta.22** (191 falas): 132 iguais, 58 mudaram por conterem uma
conta feita pelo modelo e 1 mudou por um defeito, já corrigido. As 58 não são comparáveis: a
gravação antiga não tem o pedido estruturado que a beta.24 usa.

| Tipo de falha | Onde a beta.24 trata |
|---|---|
| Entender o pedido | Depende do modelo. É o que falta medir |
| Escolher a condição, calcular, completar | Motor, com testes determinísticos |
| Comunicar | Valores escritos pelo EIXO; o resto é do modelo |
| Conhecimento e configuração | Revisão da empresa |

## 8. Testes

| | Assunto | Onde |
|---|---|---|
| A | Representação | `terms_spec`, `sentence_spec` |
| B | Extração | `suggestions_spec` |
| C | Confirmação humana | `desk_spec`, `RuleReview.spec` |
| D, E, F, G | Seleção, precedência, cálculo, completude | `engine_spec`, `engine_companies_spec` |
| H | Versões | `desk_spec`, `reviewed_text_spec` |
| I | Permissões e isolamento | `commercial_rules_controller_spec` |
| J | Concorrência | `book_concurrency_spec` |
| K | Integração com o agente | `conversation_responder_calculation_spec` |

Também cobertos: parâmetros manipulados, instrução maliciosa em documento, alteração durante a
geração. No Chromium: cadastro, revisão, edição, recusa, confirmação, conflito, publicação,
desativação, simulação, permissões, Laboratório, Atividade, Sugestões, teclado, foco, nomes para leitor
de tela, falha de conexão, 1440 e 390 px, claro e escuro. Não foi usado um leitor de tela real.

Defeitos encontrados nesta verificação e corrigidos:

- Trocar um documento escondia do agente a tabela nova.
- O subtotal não citava uma taxa já conhecida.
- Texto digitado na Central não gerava sugestões.
- Uma sugestão incompleta não podia ser recusada.
- Uma tabela de turmas, sem preços, virava sugestão de cobrança.
- Pendências da beta.23: nome da seta ao lado de "Resolver" e erros em inglês.

## 9. Limitações

- Não dá para cadastrar: desconto só no item mais barato (segundo cão, segundo filho) nem cobrar só
  taxas, sem produto. Sinal e caução também ficaram de fora. A equipe responde.
- Preço por tamanho ou porte precisa virar produto ou variante no catálogo.
- Empresa com regras no texto e ainda não revisadas recebe subtotais, não totais. É proposital.
- As propostas não aplicam as condições sozinhas.
- A conta do agente é apresentada em linhas, mais seca que a frase livre da beta.22.
- O modo automático continua reprovado até uma avaliação real.

## 10. Avaliação futura (não autorizada)

**Hipótese:** se o modelo só identifica o pedido, e não calcula, os erros de valor caem a zero e as
transferências indevidas diminuem, inclusive em modelos baratos. A hipótese cai se um modelo errar
produto, quantidade, cidade ou data em mais de 5% dos pedidos.

| Item | Proposta |
|---|---|
| Etapa 1 | Só a leitura do pedido: 110 casos de `companies.yml`, contra os campos esperados |
| Etapa 2 | Conversas inéditas, só se a etapa 1 passar |
| Modelos | `deepseek-flash` (já usado) e pelo menos um de outro provedor, mesma arquitetura e bateria |
| Critérios | 0 valor errado; ≥ 95% dos pedidos lidos certos; ≤ 2% de transferências indevidas; naturalidade ≥ beta.22 |
| Parada | Primeiro valor errado enviado, vazamento ou limite de custo |
| Custo | A beta.23 gastou cerca de US$ 0,67 em 216 conversas. O outro modelo precisa de cotação antes |

O EIXO já se conecta a OpenRouter, OpenAI, Anthropic, Google Gemini, Groq, DeepSeek, Mistral, xAI e
serviços compatíveis. **Todos exigem autorização**; só a DeepSeek já tem chave de teste. A bateria
reservada da beta.23 segue intocada e serve à etapa 2.
