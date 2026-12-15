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
   Admin). Ramo "Outro" não muda nada. Faltam as automações por segmento.
3. **Salesbot (chatbot de vendas):** é o maior diferencial do Kommo (ver
   abaixo). Já existe trabalho em andamento na branch
   `feat/consolidar-crm-pipeline`; o próximo passo é revisar e trazer para a
   `main`.
4. **Celular:** hoje o EIXO roda no navegador do celular. Antes de um app
   nativo, deixar as telas de CRM e tarefas boas no celular (e, se fizer
   sentido, um PWA com notificações).

## Comparação com o Kommo (dezembro de 2026)

O Kommo é a referência de "CRM para WhatsApp". O que ele tem e o EIXO ainda não:

| Kommo | EIXO hoje | Próximo passo |
| --- | --- | --- |
| **Salesbot**: robô sem código, editor visual com gatilhos, ações e modelos prontos; saúda o lead e faz perguntas de qualificação | Automações por evento (conversa e etapa do funil), sem fluxo de conversa | Trazer o Salesbot da branch `feat/consolidar-crm-pipeline` |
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
