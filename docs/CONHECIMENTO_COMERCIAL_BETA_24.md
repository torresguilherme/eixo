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

