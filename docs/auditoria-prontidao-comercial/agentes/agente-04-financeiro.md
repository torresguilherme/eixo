# Financeiro — Renata Alves, Casa Ipê Interiores

Persona fictícia que fecha o caixa em planilha e conhece lançamentos brasileiros. Atuou como Agente Financeiro. Inicialmente via Pix sem a visão financeira. Administrador concedeu as cinco permissões pela interface; a área apareceu após recarga. Cobranças foram exclusivamente fictícias em laboratório beta.25 (build b0744f1). O administrador precisou simular manualmente os dois pagamentos Pix.

1. **Consegui realizar minhas tarefas?** Parcialmente. Validei receita, despesa, saldo real e previsto, a receber, exclusão confirmada de lançamento previsto, tentativa vazia recusada, clique duplo, estorno parcial e exportação. Não pude confirmar a situação de uma cobrança Pix como Agente Financeiro apesar das cinco permissões. O administrador pôde confirmar na ficha.
2. **O produto foi intuitivo?** Os cartões explicitam a fórmula de saldo, a moeda estava em pt-BR e o recebimento leva à ficha no Financeiro. O teclado em máscara monetária exige centavos. Para substituir valor pré-preenchido funcionou selecionar, Backspace e digitar; selecionar e digitar sem Backspace acrescentou dígitos. O limite da proposta recusou a quantia incorreta.
3. **Quais dificuldades encontrei?** A permissão Confirmar pagamentos diz “Marcar como pago ou recebido e lançar um Pix que já caiu”, mas o seletor de situação da própria cobrança não apareceu para Financeiro. Na proposta, após a entrada, restavam R$ 13.000,00. O cartão A receber do Financeiro informava R$ 0,00; ainda não existia a segunda cobrança pendente, e o denominador do cartão deve ser documentado antes de inferir divergência.
4. **Quais funcionalidades foram mais úteis?** Cobrança gerada a partir da proposta, baixa integrada, fechamento automático da negociação, histórico de lançamento, motivo obrigatório para alterar valor confirmado e CSV com BOM, delimitador ponto e vírgula e decimais brasileiros.
5. **Quais problemas impediram meu trabalho?** A dependência do administrador para alterar a situação Pix impede delegar essa etapa do procedimento visível. Ficaram pendentes webhook/retentativa, concorrência entre sessões, categorias, fornecedores, integração bancária, conciliação e operações por perfis com concessão parcial.
6. **Eu confiaria no produto para minha atividade?** A aritmética da amostra fechou. Para operar sem supervisão faltam garantia de conciliação, regras claras de permissão e validação de eventos externos/concorrência. Nenhum dado bancário verdadeiro participou.
7. **Eu recomendaria a uma empresa semelhante?** Como piloto assistido com instruções claras sobre quem confirma Pix, depois de validação de integração e critérios de segurança e operação. Ainda não recomendaria como único controle de caixa a terceiros sem acompanhamento.
8. **O que precisa mudar?** Atribuir a permissão efetiva a quem confirma Pix ou explicitar que se refere aos lançamentos do Financeiro. Validar webhook, conciliação e reentrega com serviço simulado, além de separar saldo da negociação de contas a receber na ajuda e nos rótulos.

## Cálculo independente

| Evento | Esperado | Observado |
|---|---:|---:|
| Proposta: 2 × 8.490,50 + 1.019,00 | R$ 18.000,00 | R$ 18.000,00 |
| Despesa paga | −R$ 349,90 | −R$ 349,90 |
| Entrada Pix: 5.000,00 − 349,90 | R$ 4.650,10 | R$ 4.650,10 |
| Saldo da proposta após entrada | R$ 13.000,00 | R$ 13.000,00 |
| Segunda confirmação: 18.000,00 − 349,90 | R$ 17.650,10 | R$ 17.650,10 |
| Receita futura R$ 200 após duplo clique | 1 lançamento; R$ 17.850,10 previsto | 1 lançamento; R$ 17.850,10 previsto |
| Exclusão prevista confirmada | R$ 17.650,10 previsto | R$ 17.650,10 previsto |
| Estorno parcial de despesa, com motivo | R$ 17.750,10 realizado | R$ 17.750,10 realizado |

Evidências aptas: permissoes-financeiro-antes.png, financeiro-invalidos-vazios.png, financeiro-despesa-confirmada.png, financeiro-entrada-parcial.png, pix-duas-parcelas-lista.png, financeiro-pix-liquidado.png, financeiro-pix-liquidado.csv, financeiro-lancamento-duplo-clique.png, financeiro-correcao-pago-motivo.png, financeiro-estorno-historico.png, financeiro-estorno-saldo.png e proposta-dois-itens-total.png. Não inclua pix-restante-preeenchido.png, que exibe a chave fictícia do recebedor. Não salvei captura de QR ou da configuração que mostra o segredo de webhook.
