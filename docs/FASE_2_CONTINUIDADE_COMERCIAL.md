# Fase 2 — Continuidade comercial

**Concluída e publicada em 19/12/2026**, na versão `0.8.0-beta.17`,
revisão `cf9bf31f1c7876510cc0f3f6405f6cf360d7fcb4`. O
[registro da publicação](BETA_17_PUBLICACAO_CONTROLADA.md) reúne os digests,
o backup restaurado em ambiente isolado, o smoke transacional e a
verificação da VPS. O Agente de IA permanece pausado.

A branch comercial `feat/continuidade-comercial-f2` parte da `main`
`0aff18c36e`. O commit `9e44f6a1c5` incorpora a árvore integrada com a
beta.16 `03cac11831` e preserva o histórico comercial `4d5febea5b`,
`a8117b67fa` e `bbbfb4ade0`. A versão instalada está registrada no
[fechamento da beta.16](BETA_16_PUBLICACAO_CONTROLADA.md).
O [plano anterior](AGENTE_IA_P1.md#continuidade-comercial) relaciona os
serviços de origem e as decisões de produto.

## F2.1 — Fundação

O schema da beta.15 foi carregado em PostgreSQL local descartável. As
sete migrações da beta.16 rodaram nesse banco. A integração foi feita em
commit comum na branch comercial, sem alterar a tag nem as branches de
origem. As duas notas locais da publicação foram copiadas para o worktree.

## F2.2 — Conversa e ficha

A seção de negociações da conversa consome `commercial_context`. A seleção
controla os registros apresentados e as ações. A seção mantém criação e
movimentação de negociação e usa texto, listas e divisores do sistema de
design. Na ficha atual, a aba Comercial reutiliza o mesmo painel e a aba
de histórico usa a timeline unificada quando CRM está habilitado.
Sem CRM, a ficha usa o histórico de conversas original.

A leitura segue as flags e permissões do servidor. As buscas cancelam a
requisição anterior ao trocar conta, conversa, contato ou seleção. O
Action Cable notifica pelo evento `commercial.updated`, com atualização
agrupada no painel aberto e sem polling. Os links da conversa usam uma
leitura agrupada de referências em vez de uma requisição por bolha.

## F2.3 — Proposta, Pix e financeiro

A seção da conversa reutiliza o formulário Pix e prepara a mensagem na
caixa de resposta. O envio depende da ação do operador. A criação de
proposta abre o formulário com o ID da negociação em foco. A proposta
aceita usa a própria associação ao gerar cobrança, reutilizando cobrança
pagável e limitando novos Pix ao saldo da proposta em BRL.

O webhook confirma apenas uma cobrança pendente sob bloqueio de linha.
O recebimento continua vinculado à cobrança original. O resumo consulta
totais do banco em vez de somar apenas os últimos registros da prévia.
O Pix em BRL e os lançamentos manuais na moeda de referência são somados
sem duplicar um lançamento gerado pelo próprio Pix. Um sinal não fecha
a venda. O fechamento automático considera o valor integral em BRL.
A proposta aceita avança o funil e o pagamento tem estado próprio.

## F2.4 — Histórico e próxima ação

O contexto usa os códigos já calculados no servidor para abrir o registro
ou a seção correspondente. A regularização de Pix sem lançamento usa a
permissão administrativa. O histórico usa o cursor existente e mostra a
confirmação do pagamento e o registro financeiro como eventos distintos.
A ficha inclui a conversa mais recente de cada atendimento, com o limite
aplicado antes de carregar autores e demais associações da página.

## F2.5 — Homologação

O cenário de regressão combinado de API e navegação fica em
[`commercial-continuity.spec.ts`](../tests/playwright/tests/e2e/ui/commercial-continuity.spec.ts).
Ele requer `F2_LOCAL_URL` em loopback e `F2_FIXTURE` da base fictícia.
O [fixture Rails](../tests/playwright/fixtures/commercial_local.rb) registra
`F2_FIXTURE` após preparar a conta, o operador e o atendimento. O ambiente
de desenvolvimento usa Docker na rede interna
`eixo-f2-local`, com `eixo_f2_spec` para RSpec e `eixo_f2_visual` para
o navegador. O cenário prepara negociações, propostas, mensagens e Pix
por API, confirma dois pagamentos simulados e repete o primeiro webhook.
A coleta de telas cobre as duas aparências e as seis larguras do roteiro.

O [cenário do vendedor](../tests/playwright/tests/e2e/ui/commercial-seller.spec.ts)
usa `F2_SELLER_FIXTURE`, emitido pelo
[fixture da vendedora](../tests/playwright/fixtures/commercial_seller.rb).
O fixture cria o atendimento de teste e a pessoa com papel de agente. O
Chromium cria e move as negociações, cria a proposta, usa a página pública
para aceitar, cria os Pix e envia as três mensagens depois de inspecionar
a caixa de resposta. O teste simula a confirmação via webhook local, usa
um usuário administrativo apenas para ler os caminhos de webhook e abre
os lançamentos pela ficha como agente.

Em base fictícia, o plano da seleção da última mensagem por conversa usou
os índices existentes de contato e mensagem por conversa e conta. Com
500 conversas e 6.000 mensagens, a consulta devolveu 31 linhas em 12,9 ms.
A página de 30 eventos do recorte de conversas foi montada em 160 ms,
com cursor para a próxima página. A amostra é local e foi revertida.

### Componentes reaproveitados

- `ContactPanel`, `ConversationDeals`, `ContactsDetailsLayout` e
  `ContactManageView` hospedam o contexto e o histórico do vendedor.
- A caixa `ReplyBox`, o armazenamento de rascunhos e a lista de mensagens
  preservam o fluxo de revisar e enviar. A ação usa a conversa de origem
  quando ainda está vinculada à negociação. A partir dos módulos abertos
  diretamente, usa a conversa mais recentemente vinculada da negociação.
- O vínculo aceita `conversation_display_id` no dashboard e mantém
  `conversation_id` para os clientes que usam o identificador interno.
  A criação, a listagem e a remoção respeitam o acesso à caixa de entrada.
  A atualização por Action Cable preserva a negociação em foco, inclusive
  quando um pagamento faz outra negociação aberta subir na ordem inicial.
- `ProposalForm`, `PixChargeFormDialog` e as telas de detalhe de proposta,
  Pix e lançamento exibem e editam os registros pelas rotas existentes.

### Decisões financeiras verificadas no código

- Uma cobrança vinculada usa bloqueio da negociação e, quando aplicável,
  da proposta. O saldo disponível reserva o total de Pix confirmados e
  pagáveis em uma única leitura, e desconta receitas manuais na moeda
  de referência. A edição que muda a disponibilidade passa pela mesma
  reserva.
- O recebimento Pix é lançado em BRL, inclusive quando o vínculo legado
  aponta para uma proposta em outra moeda. Quando falta conta ativa em BRL,
  o pagamento fica disponível para regularização. Lançamentos existentes
  são reaproveitados. Alterações em valor, estado e vínculos da cobrança
  que já tem registro financeiro retornam erro de validação. O lançamento
  vinculado preserva o valor, o estado e a moeda do Pix. Contas financeiras
  sem moeda explícita continuam tratando entradas manuais como BRL. A data
  contábil de novos recebimentos usa o fuso de relatórios configurado na
  conta. Os registros anteriores são preservados.
- O fechamento automático avalia apenas negociações abertas e o total
  confirmado em BRL. O histórico registra confirmação e lançamento
  financeiro como eventos diferentes.

A IA ficou em manutenção durante a homologação e permaneceu pausada na beta.17.

### Candidata local `0.8.0-beta.17`

O bundle de produção foi gerado a partir da branch comercial em Docker,
com a rede desativada durante a compilação. O dashboard foi servido em
loopback e o Rails, o PostgreSQL e o Redis usaram a rede interna de teste.
A fila local processou os eventos de atualização. As mensagens foram
enviadas pela interface em uma caixa API fictícia.

O roteiro validou uma negociação de R$ 1.800,00. O sinal de R$ 600,00
deixou R$ 1.200,00 a receber e manteve a negociação aberta. A confirmação
do saldo encerrou a venda como ganha, com R$ 1.800,00 recebidos, saldo
zero e dois lançamentos. A vendedora preservou o texto digitado ao
preparar a proposta e abriu os dois recebimentos pelo histórico.

As evidências locais estão em `tmp/f2-evidencias/index.html`. Há matrizes
de conversa, ficha, proposta, Pix e Financeiro nas seis larguras, em tema
claro e escuro. A galeria também inclui o rascunho, os dois pagamentos,
o carregamento, o erro recuperável e a navegação por teclado. No histórico
de teste longo, duas páginas trouxeram 30 eventos cada, com 60 chaves
distintas.

| Verificação | Resultado local |
| --- | --- |
| RSpec comercial, financeiro, permissões, webhooks e Agente de IA | 274 exemplos, 0 falhas |
| Vitest do dashboard, caixa de resposta, Pix e Agente de IA | 187 testes em 17 arquivos |
| Chromium, roteiro da vendedora e regressão combinada | 2 cenários aprovados no bundle candidato |
| RuboCop | 14 arquivos, 0 infrações |
| ESLint | 0 erros, com avisos de tradução dinâmica e de estilo de teste |

Na matriz, a ficha fez uma leitura do histórico por abertura. A troca
de breakpoint remontou o painel visível e fez uma leitura adicional.
A conversa fez uma leitura inicial de contexto e duas de referências
agrupadas. A seleção manual de outra negociação fez uma nova leitura de
contexto. Depois da abertura, a observação de três segundos em repouso
registrou zero requisições comerciais adicionais. Na amostra do Rails,
a página de histórico usou 31 consultas,
com mediana de 310 ms. As referências tiveram mediana de 189 ms e o
contexto comercial, 472 ms. Esses números são de uma base fictícia com
execução concorrente local.

A tabela de itens da proposta usa rolagem horizontal nas telas estreitas.
O bundle ainda emite o aviso de tamanho de blocos do Vite. A amostra
local mede o laboratório CE, com confirmações por webhook simulado.
A validação de Enterprise e a capacidade de produção ficam fora desta
amostra. A publicação controlada está registrada no fechamento da beta.17.
