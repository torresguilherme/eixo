# Valores em dinheiro

Como o EIXO recebe, guarda e devolve valores. Vale a partir da
`0.8.0-beta.21`.

## Na tela

O campo preenche **pelos centavos**, como uma maquininha de cartão.

| A pessoa | O campo mostra |
|---|---|
| digita `600` | R$ 6,00 |
| digita `150000` | R$ 1.500,00 |
| cola `1500` | R$ 1.500,00 |
| cola `1500,5` ou `1.500,50` ou `R$ 1.500,50` | R$ 1.500,50 |

Quem estava acostumado a digitar `1500` vê R$ 15,00. Por isso, com o cursor no
campo e o valor abaixo de 100, aparece ao lado do rótulo "Digite 150000 para
R$ 1.500,00". A orientação some quando o valor cresce.

## Na API

A unidade é a **moeda**, não o centavo: `600` significa R$ 600,00.

| Enviado | Resultado |
|---|---|
| `600` ou `"600"` | 600,00 |
| `1500.5` ou `"1500.50"` | 1.500,50 |
| `"1.500,00"`, `"1,500.00"`, `"1500,5"`, `"R$ 10"` | **Recusado** (422), com a explicação; nada é gravado |
| `"1500.555"` (texto) | **Recusado** |
| `1500.555` (número) | Arredondado para 1.500,56 |

Mande sempre texto com ponto e duas casas: `"1500.50"`.

As respostas trazem número (`"amount": 1500.5`). O webhook da negociação traz
texto com ponto (`"value": "5000.5"`), como na beta.20.

## Importação e exportação

- A importação por planilha é de contatos e não tem coluna de dinheiro.
- As planilhas exportadas em português usam `;` e vírgula decimal. O CSV do
  Financeiro mantém o ponto decimal.

## Registros antigos

Nenhum valor gravado muda na atualização: a assinatura dos lançamentos e das
cobranças é idêntica antes e depois das migrações.
