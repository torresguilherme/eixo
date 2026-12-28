# Jornadas e empresas fictícias

## Casa Ipê Interiores

| Sequência | Ator, resultado e evidência |
| --- | --- |
| Mensagem de orçamento | Cliente fixture criou a mensagem inicial por preparação controlada. Atendente abriu Conversas → Não atribuídas → Cliente Fictício e atribuiu a si. Recepção por widget e WhatsApp real não testada. |
| Do contato à negociação | Na conversa, painel Contatos → Negociações → Criar. O contato veio vinculado. O vendedor encontrou a oportunidade pelo funil, inclusive entre fechadas, e alterou responsável e previsão. |
| Proposta | Proposta aberta pela negociação com contato e negócio preenchidos. Dois itens: 2 × R$ 8.490,50 + R$ 1.019,00 = R$ 18.000,00. O compositor foi preenchido pelo EIXO; o atendente enviou no canal fictício. |
| Cliente | Abriu o link em Chromium emulado a 390 px, viu Rascunho mesmo após o envio, clicou Aceitar. O aceite gravou atividade e moveu a negociação de Novo para Em negociação. |
| Entrada | Cobrança de R$ 5.000,00 na proposta aceita, descrição e valor sugeridos. Admin confirmou manualmente. Saldo da proposta R$ 13.000,00; receita única de R$ 5.000,00 no Financeiro. |
| Restante | A segunda cobrança sugeriu exatamente R$ 13.000,00. O admin baixou e o funil marcou ganho de R$ 18.000,00. Com despesa de R$ 349,90 o saldo realizado e previsto foi R$ 17.650,10. |
| Histórico | Negociação preservou proposta, duas cobranças, ganho e relação com a conversa. Atendente anotou pós-venda, resolveu e reabriu; recarga conservou nota e eventos. Nova mensagem após resolução pendente. |

A trilha interativa usou confirmação manual. Os cenários existentes de continuidade, vendedor e secretária adicionaram confirmação fictícia autorizada por callback na rede privada, repetição da primeira confirmação e verificação das relações. Nestes cenários testados o contexto comercial não exigiu redigitação dos identificadores de contato, proposta e negociação. As duas cobranças exigiram informar apenas o valor parcial e a confirmação, no caminho manual. A regressão tem dados, rotas e operações de preparo por API; é uma evidência complementar à navegação das personas.

### Testes financeiros independentes

| Operação | Esperado | Observado |
| --- | ---: | ---: |
| Despesa paga | saldo −R$ 349,90 | −R$ 349,90 |
| Receber entrada de R$ 5.000 | saldo R$ 4.650,10; faltam R$ 13.000 na proposta | R$ 4.650,10; R$ 13.000 |
| Receber restante | saldo R$ 17.650,10; uma venda ganha | R$ 17.650,10; uma venda ganha |
| Registro previsto R$ 200 com duplo clique | uma linha; previsto R$ 17.850,10 | uma linha; R$ 17.850,10 |
| Remoção do previsto após confirmação | previsto R$ 17.650,10 | R$ 17.650,10 |
| Estorno parcial R$ 100 da despesa | saldo R$ 17.750,10, com original preservado | R$ 17.750,10 e trilha preservada |

Formulário vazio protegido; edição de despesa paga exigiu motivo. CSV continha três registros da amostra anterior ao estorno, BOM UTF-8, delimitador ponto e vírgula e vírgula decimal. As cinco permissões deram acesso ao Financeiro. O perfil financeiro ficou sem a mudança de estado Pendente → Pago no Pix, disponível ao admin. O card A receber usa lançamentos previstos e permaneceu zerado após a entrada, embora a proposta ainda tivesse saldo de R$ 13.000. Falta validar se o produto pretende consolidar esses valores em A receber e qual a expectativa que a UI cria.

## Barbearia Horizonte

A proprietária simulada partiu do site, encontrou a aplicação por menção na política e entrou no laboratório por convite previamente provisionado. Em viewport móvel, alterou nome, convidou uma colaboradora, criou canal de site, cadastrou corte como serviço de R$ 75,00, adicionou contato e criou negociação de R$ 150,00. Permanência conferida após recarga. O convite ficou pendente. Configurar a conta teve alguns desvios: dropdown sobre ação de conclusão, formulário de criação com título de edição e clique extra até formulário de negociação. Confirmação, instalação do widget e primeiro atendimento recebido nesse widget seguem pendentes.

## Studio Movimento

Acesso administrativo e operacional ao próprio tenant foi observado, inclusive separação do menu financeiro sem permissões. A revisão visual encontrou listagem de eventos e consultas, tipo reunião/tarefa/lembrete, profissionais, situação e datas. Em segunda rodada, o Studio agendou evento de 45 minutos, remarcou, cancelou e conferiu após recarregar. A consulta foi criada em outra tela, vinculada a cliente e profissional fictícios, remarcada e cancelada. O serviço de R$ 320 persistiu e a busca localizou a descrição de quatro sessões. O pacote era um item avulso do catálogo. Matrícula, série recorrente, consumo, renovação e cobrança de pacote ficaram sem comprovação. [Roteiro e controles](STUDIO_MOVIMENTO.md).

## Norte Distribuidora

Vendedor cadastrou empresa fictícia e testou colunas e visão salva na Casa Ipê. Em Norte, o administrador percorreu módulos em desktop e celular, com telas de contatos, funil, propostas, financeiro, agenda, consultas e produtos. Ensaios de volume em contas sintéticas adicionais indicam degradação no funil. Proposta de múltiplos itens foi validada na Casa Ipê. A Norte não executou o dia de trabalho B2B com catálogo grande, histórico volumoso, vários vendedores e busca concorrente.

## Salesbot

Admin navegou CRM → Salesbot → Novo fluxo → modelo Qualificação rápida. Quatro passos: pergunta, mensagem, condição e encerramento. “Salvar e testar” persistiu o fluxo e abriu painel de simulação sem alterar registros comerciais. O teste com condição sem negociação selecionada identificou o primeiro passo, pergunta, e ficou aguardando resposta. Conexões manuais, dois ramos completos, fluxo grande, edição/exclusão, ativação e interrupção por humano/consentimento continuam sem verificação nesta rodada. Automação global tem entrada em Configurações. A homologação anterior de 60 blocos é histórica. [Captura](capturas/salesbot/salesbot-simular.png).

## Central do agente de IA

Admin encontrou Configurações → Agente de IA na imagem beta.25 e confirmou a lista inicial. Na segunda rodada, salvou um rascunho com identidade e conhecimento em texto, confirmou persistência após recarga e viu canal parado, agente desligado e pausa de emergência ativa. O Laboratório reproduziu uma resposta gravada fictícia e, em um novo turno, indicou que passaria a conversa à equipe. A conversa simulada encerrou a entrada após a transferência. Nenhum provedor foi chamado. A página inicial sugere atendimento no WhatsApp em tempo integral e deve explicitar a supervisão. A instância hospedada permanece pausada conforme registro. Arquivos, edição avançada, memória real, consumo por provedor e proteções em execução de fila seguem pendentes. A simulação demonstra UI e lógica aplicada à gravação, sem validar qualidade do modelo. O modo sugestão tem precedente histórico com revisão humana, sujeito a teste com a equipe. O automático segue reprovado para disponibilização. Os PRs de IA 22–24 ficam fora da imagem. [Rascunho](capturas/ia/ia-rascunho.png) e [transferência simulada](capturas/ia/ia-replay.png).
