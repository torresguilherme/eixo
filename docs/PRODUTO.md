# Foco do produto

O EIXO atende pequenas empresas que vendem e atendem pelo WhatsApp. Para não
virar um produto diferente por cliente, ele se organiza em **um núcleo comum**,
que toda conta usa, e **pacotes por segmento**, ligados por conta (os módulos já
são ligados e desligados por conta no Super Admin).

## Núcleo comum (toda conta)

| Módulo | Para que serve |
| --- | --- |
| **Atendimento** | Caixa de entrada única (WhatsApp, Instagram, e-mail, chat do site), etiquetas, respostas prontas, automações. Herdado do Chatwoot. |
| **CRM / funil de vendas** | Funis e etapas, negociações ligadas a contato e conversa, tarefas com lembrete, metas, relatório de vendas, automações e webhooks por etapa. |
| **Propostas** | Modelos, envio por link público, aceite pelo cliente. |
| **Pix** | Cobrança com QR Code, baixa automática pelo webhook do provedor. |
| **Financeiro** | Contas, categorias, lançamentos; o Pix recebido entra sozinho. |

Fluxo que o núcleo precisa fazer sem atrito, de ponta a ponta (e que o teste E2E
da secretária cobre): **mensagem → contato → negociação → proposta → aceite →
Pix → lançamento no financeiro**.

### Revisão semanal do funil

Comece com poucas etapas e dê a cada uma um critério concreto de avanço, como
a resposta do cliente ou o aceite da proposta. Registre o valor da negociação
e crie uma tarefa com prazo para o próximo contato.

No quadro, combine a busca e o filtro por responsável com a revisão de
negociações abertas. É possível priorizar prazos vencidos, negócios sem próximo
passo ou negócios há pelo menos 14 dias na mesma etapa. Use o relatório de
vendas para comparar conversão e tempo médio. Ao abrir uma etapa pelo relatório,
o quadro mostra as negociações abertas atualmente naquela etapa. Revise quais
retomar, quais podem avançar e quais devem ser encerradas com um motivo
registrado. Se o funil passar do limite de 500 negociações carregadas, o
quadro indica que a revisão é parcial.

### Direção de design do CRM

- **Contexto preservado.** O quadro abre uma prévia da negociação. A lista
  também oferece esse atalho. O painel reúne valor, contato, responsável e
  próximo passo e permite percorrer as negociações visíveis.
- **Ações perto dos dados.** A tela inicial traz as tarefas vencidas ou que
  vencem hoje, com conclusão e reagendamento na própria fila. O painel da
  negociação reúne os atalhos para conversar, criar proposta e cobrar.
- **Estados comerciais claros.** A proposta, a cobrança Pix e o lançamento
  têm estados próprios. Um Pix registrado abre o lançamento exato, com o
  valor, a conta financeira e a data do pagamento. A visão inicial separa
  o valor em negociação dos Pix a receber e dos recebidos no mês.
- **Identidade do EIXO.** Superfícies discretas, bordas leves e texto com
  contraste. Use a cor da marca em ações principais e combine texto e cor
  para sinalizar estados. Em telas estreitas, mantenha as ações ao alcance do
  toque. O painel funciona por teclado e devolve o foco ao ser fechado.

O padrão de prévia usa como referência a
[navegação de registros do Attio](https://attio.com/help/reference/managing-your-data/records/create-and-view-records).

## Pacotes por segmento

| Segmento | Liga | Por quê |
| --- | --- | --- |
| **Clínicas e consultórios** | Agenda (Google Agenda), Consultas | Marcar, lembrar e confirmar consultas pelo WhatsApp; o paciente vira contato e a consulta pode virar negociação. |
| **Lojas e e-commerce** | Catálogo e estoque, Rastreamento de campanhas | Produtos e variações para orçamento e proposta; saber de qual anúncio ou link veio cada venda. |
| **Serviços (agências, escritórios, assistência técnica)** | Núcleo + Agenda | Propostas e cobrança são o centro; a agenda organiza visitas e reuniões. |

Regras:

- **Uma funcionalidade nova entra no núcleo** só se servir a todos os segmentos.
  Senão, vai para o pacote do segmento e fica desligada nas outras contas.
- **O menu mostra só o que está ligado.** Conta de loja não vê "Consultas";
  clínica não vê "Estoque".
- **Os modelos iniciais variam por segmento** (etapas do funil, respostas
  prontas, automações). O "nicho" escolhido no cadastro deve trazer o pacote
  certo já configurado.

## O que priorizar

1. **Confiabilidade do núcleo:** CI verde, backup diário
   (`docs/DEPLOY_VPS.md`), teste E2E rodando a cada PR.
2. **Primeiro uso guiado por segmento:** cadastro → nicho → funil, respostas e
   automações prontos. *Feito em parte:* o ramo escolhido no onboarding
   (`Onboarding::SegmentSetupService`) cria o funil do segmento, respostas
   prontas e esconde os módulos que o segmento não usa (religáveis no Super
   Admin). Ramo "Outro" não muda nada. Ao criar um fluxo no Salesbot, o
   administrador pode revisar o modelo sugerido para o segmento e ativá-lo
   quando estiver pronto. Clínicas recebem um modelo de triagem, lojas um de
   preparação de pedidos e serviços e vendas um de retorno de proposta. O
   retorno cria uma tarefa quando a proposta de uma negociação aberta passa
   24 horas como enviada, dentro da validade e sem aceite ou recusa.
3. **Jornada comercial:** acompanhar propostas, Pix e lançamentos dentro da
   negociação. Em Financeiro, administradores podem regularizar recebimentos
   Pix que ficaram sem lançamento, inclusive os pagos antes de configurar a
   conta financeira.
4. **Celular:** testar no navegador o fluxo da conversa até a mudança de etapa,
   a conclusão de tarefas e a cópia do link Pix. A negociação permite acessar
   as abas em telas estreitas e a conversa oferece um atalho para as tarefas.

## Comparação com o Kommo (dezembro de 2026)

O Kommo é a referência de "CRM para WhatsApp". O que ele tem e o EIXO ainda não:

| Kommo | EIXO hoje | Próximo passo |
| --- | --- | --- |
| **Salesbot**: robô sem código, editor visual com gatilhos, ações e modelos prontos; saúda o lead e faz perguntas de qualificação | Editor visual, simulação e modelos disponíveis desde a 0.8.0-beta.1 | Validar os modelos por segmento em pilotos |
| **App para celular** (iOS e Android): responder, ver leads, criar tarefas e notas, mudar etapa | Navegador do celular | Telas de CRM responsivas, depois PWA |
| **IA**: agentes de IA, copiloto, reconhecimento de emoção | Captain/Copilot herdado do Chatwoot (edição enterprise) | Avaliar o que da IA faz sentido no núcleo |
| **Planos por usuário** (Base, Advanced, Pro, Enterprise; Salesbot e automação de funil a partir do Advanced) | Auto-hospedado, sem custo por usuário | Usar isso como argumento de venda |

O que o EIXO tem e o Kommo não traz pronto para o mercado brasileiro: **Pix com
baixa automática**, **financeiro**, **propostas com aceite**, **agenda de
consultas** e **dados no próprio servidor** do cliente.

Fontes: [Kommo – visão geral](https://kommo.com/about/),
[Salesbot](https://support.kommo.com/docs/salesbot.md),
[criar um Salesbot](https://support.kommo.com/docs/create-a-salesbot-in-kommo.md),
[app para celular](https://support.kommo.com/docs/app-overview),
[FAQ do app](https://support.kommo.com/docs/kommo-mobile-app-faq),
[planos](https://support.kommo.com/docs/kommo-subscription-plans-overview),
[preços](https://www.kommo.com/blog/kommo-pricing/),
[novidades](https://www.kommo.com/blog/kommo-update/). Preços e planos mudam;
confira na página oficial antes de usar em material de venda.
