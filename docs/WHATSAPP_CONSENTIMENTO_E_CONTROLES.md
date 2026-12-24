# Consentimento e controles de envio

Valem para todo canal de WhatsApp, oficial ou não. São regras internas da empresa: não são limites do
WhatsApp e não garantem que um número não será bloqueado.

## Resposta ou comunicação iniciada

| | Quando |
|---|---|
| **Resposta** | O cliente escreveu nas últimas 24 horas |
| **Iniciada pela empresa** | Campanha, automação disparada por uma negociação ou contato sem mensagem recente |

As 24 horas são uma definição do EIXO e valem também para o QR Code. A janela de atendimento da Meta
continua sendo aplicada à parte nos canais oficiais.

Uma pessoa da equipe sempre pode responder a quem escreveu, mesmo com o canal pausado.

## Controles por canal

Em **Configurações → Caixas de entrada → canal → Conexão e envios** (só administradores):

![Controles de envio de um canal, com dados fictícios](media/login-whatsapp/controles-de-envio.jpg)

| Controle | Padrão | Efeito |
|---|---|---|
| Comunicações iniciadas por dia | Sem limite | Respostas não entram na conta |
| Novos contatos por dia | Sem limite | Conta a primeira conversa iniciada pela empresa com cada pessoa |
| Horário das comunicações iniciadas | Desligado | Fora dele, só respostas |
| Exigir consentimento registrado | Desligado | Automações e campanhas só falam com quem autorizou |
| Pausar após falhas seguidas | 5 falhas | Pausa os envios e avisa os administradores por e-mail |
| Pausar envios | — | Para campanhas, automações, agente de IA e conversas iniciadas |

A mesma aba mostra o estado da conexão, o último envio, a última mensagem recebida e as contagens do
dia. O EIXO não calcula risco de bloqueio, e quando o provedor não informa o estado, a tela diz isso.

## O que é contado

Todo envio por WhatsApp passa pelo mesmo registro: pessoas, campanhas, Salesbot, automações, agente de
IA, integrações e pesquisa de satisfação, com ou sem modelo aprovado. O dia segue o fuso do canal.

| Contagem | Significado |
|---|---|
| Tentativas de envio | Mensagens que passaram pelas regras. Tentar de novo não conta outra vez |
| Aceitas pelo provedor | O provedor recebeu o pedido. Ainda não prova a entrega |
| Entregues | O provedor confirmou a entrega. Avisos repetidos não contam de novo |
| Falharam | Recusadas na hora ou depois do aceite |
| Retidas pelas regras | Não saíram do EIXO, por limite, horário, pausa ou consentimento |
| Aguardando o provedor | Ainda sem resposta |
| Recebidas | Mensagens dos clientes |
| Respostas / Iniciadas pela empresa | Conforme a janela de 24 horas acima |
| Novos contatos | Primeira conversa iniciada pela empresa com a pessoa neste canal |

**Critério dos limites.** Só comunicações iniciadas pela empresa consomem os limites diários, e a vaga é
usada na tentativa, mesmo que ela falhe. A conferência é feita com trava por canal, para que envios
simultâneos não passem do limite. Mensagens retidas não consomem vaga.

## Quando o canal pausa sozinho

| Motivo da recusa | Exemplo | Conta para a pausa? |
|---|---|---|
| Rede ou provedor fora do ar | Sem resposta, erro 5xx | Sim |
| Credencial inválida | Token vencido ou sem permissão | Sim |
| Canal desconectado | Sessão encerrada | Sim |
| Limite do provedor | Muitas mensagens por minuto | Sim |
| Restrição da plataforma | Conta restrita ou bloqueada | Pausa na primeira vez |
| Destinatário indisponível | Número sem WhatsApp, janela de 24 horas fechada | Não |
| Mensagem inválida | Modelo ou parâmetro errado | Não |
| Motivo não informado | Código desconhecido | Uma vez por contato |

- Um envio aceito zera as falhas, a não ser que elas tenham vindo depois do aceite. Uma entrega
  confirmada sempre zera.
- A pausa fica no banco: vale para todos os processos e continua depois de reiniciar o servidor. Um lote
  de campanha em andamento para no próximo contato.
- Só um administrador retoma os envios. Se o SMTP não funcionar, a pausa vale do mesmo jeito e a aba
  mostra o motivo.
- O EIXO só repete um envio quando o pedido não chegou a sair. Se o provedor não respondeu, a mensagem fica
  como não enviada, para não chegar duas vezes.

Uma mensagem retida aparece na conversa como não enviada, com o motivo. Uma campanha retida espera e
tenta de novo a cada hora, por até 30 dias, sem repetir quem já recebeu.

## Consentimento

Fica na ficha do contato e no painel da conversa, em **Comunicações comerciais**.

| Estado | Campanhas e automações | Equipe |
|---|---|---|
| Sem registro | Enviam, a não ser que o canal exija consentimento | Pode iniciar |
| Autorizou receber | Enviam | Pode iniciar |
| Não quer receber | Não enviam | Pode iniciar um assunto de atendimento |
| Não contatar | Não enviam | Não inicia conversas |

Cada mudança guarda decisão, finalidade, origem, data, quem registrou e observação. O histórico não é
editado.

**Descadastro pelo cliente.** Quando a mensagem inteira é um pedido como "sair", "stop", "me tira dessa
lista" ou "não quero mais receber mensagens, por favor", o EIXO registra a recusa na hora. Frases com
outro assunto ficam com a equipe: "quero cancelar o pedido" não é um descadastro. Uma palavra solta, como
"parar", também não conta quando responde a uma pergunta que acabou de ser feita.

**Atendimento não é marketing.** Se a pessoa volta a escrever, ela é atendida normalmente, inclusive
por automações, sem que a autorização comercial volte. Só um novo registro de autorização a reativa.

As regras valem para campanhas, Salesbot, automações, agente de IA, integrações com token de acesso e
pesquisas de satisfação.

## Para quem integra

| Rota | Uso |
|---|---|
| `GET /api/v1/accounts/:id/inboxes/:inbox_id/outreach_policy` | Conexão, controles e contagens |
| `PATCH` na mesma rota, `POST …/pause` e `POST …/resume` | Alterar, pausar e retomar |
| `GET` e `PATCH /api/v1/accounts/:id/contacts/:contact_id/communication_preference` | Ver e registrar a preferência |

Mensagens enviadas com token de acesso contam como automáticas.

## Limites conhecidos

- Os códigos de erro foram conferidos na documentação da Meta e da Twilio em 24/12/2026. Um código novo
  aparece como motivo não informado.
- Meta, Twilio e 360dialog não informam ao EIXO se a sessão está ativa.
- O e-mail de alerta depende do SMTP configurado na instalação.
