# Fase 2 — Continuidade comercial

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

O cenário Playwright fica em
[`commercial-continuity.spec.ts`](../tests/playwright/tests/e2e/ui/commercial-continuity.spec.ts).
Ele requer `F2_LOCAL_URL` em loopback e `F2_FIXTURE` da base fictícia.
O [fixture Rails](../tests/playwright/fixtures/commercial_local.rb) registra
`F2_FIXTURE` após preparar a conta, o operador e o atendimento. O ambiente
de desenvolvimento usa Docker na rede interna
`eixo-f2-local`, com `eixo_f2_spec` para RSpec e `eixo_f2_visual` para
o navegador. O cenário usa duas cobranças simuladas e replay do webhook.
A coleta de telas cobre as duas aparências e as seis larguras do roteiro.

Em base fictícia, o plano da seleção da última mensagem por conversa usou
os índices existentes de contato e mensagem por conversa e conta. Com
500 conversas e 6.000 mensagens, a consulta devolveu 31 linhas em 12,9 ms.
A página de 30 eventos do recorte de conversas foi montada em 160 ms,
com cursor para a próxima página. A amostra é local e foi revertida.

Antes de uma beta futura, repetir o roteiro com permissões e dados
representativos da operação e revisar os estados visuais pendentes.
A IA segue em manutenção.
