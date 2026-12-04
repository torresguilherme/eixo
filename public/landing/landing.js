// EIXO landing page: language switching (PT/EN/ES) and progressive
// enhancements (scroll reveals, sticky header, tab/calculator feedback).
// Without JavaScript the Portuguese content is fully visible and usable.
(function () {
  'use strict';

  var IDIOMAS = {
    pt: {
      'meta.title': 'EIXO · atendimento, vendas e IA num só lugar',
      'meta.desc': 'O EIXO reúne atendimento omnicanal, CRM, Pix, financeiro e inteligência artificial em uma só plataforma de código aberto. Todas as conexões passam por aqui.',
      'skip': 'Ir para o conteúdo',
      'nav.label': 'Seções',
      'nav.sistema': 'O sistema',
      'nav.recursos': 'Recursos',
      'nav.seguranca': 'Segurança',
      'nav.duvidas': 'Dúvidas',
      'lang.label': 'Idioma',
      'topo.github': 'Ver no GitHub',
      'topo.githubCurto': 'GitHub',
      'hero.1.t': 'Todas as <span class="ex-grifo">conexões</span> num só lugar.',
      'hero.1.d': 'Site, WhatsApp, e-mail e outros canais numa única caixa de entrada. O atendente vê o histórico completo do cliente antes de responder, sem trocar de aba.',
      'hero.2.t': 'Pare de perder vendas <span class="ex-grifo">por esquecimento.</span>',
      'hero.2.d': 'No EIXO, cada orçamento vira uma oportunidade com etapa, valor, responsável e prazo. Você abre o funil e vê num relance o que está andando, o que travou e quanto dinheiro há em cada etapa.',
      'hero.3.t': 'Todo orçamento com <span class="ex-grifo">dono, prazo e próximo passo.</span>',
      'hero.3.d': 'Monte a proposta dentro da negociação e envie por link ou e-mail. O cliente aprova ou recusa ali mesmo, sem login, e a resposta aparece na oportunidade. Aprovada, o Pix já fica pronto para cobrar.',
      'hero.4.t': 'Saiba hoje quais clientes <span class="ex-grifo">precisam de atenção.</span>',
      'hero.4.d': 'A lista mostra o que vence hoje e o que já está atrasado, por vendedor. A agenda junta os compromissos da equipe, os relatórios mostram atendimento e satisfação em tempo real, e o financeiro diz o que entrou.',
      'hero.github': 'Ver no GitHub',
      'hero.verSistema': 'Ver o sistema por dentro',
      'hero.g1': 'Código aberto (MIT)',
      'hero.g2': 'Instale na sua VPS',
      'hero.g3': 'No computador e no celular',
      'hero.d1': 'Mostrar o destaque 1 de 4: Todas as conexões num só lugar.',
      'hero.d2': 'Mostrar o destaque 2 de 4: Pare de perder venda por esquecimento.',
      'hero.d3': 'Mostrar o destaque 3 de 4: Todo orçamento com dono, prazo e próximo passo.',
      'hero.d4': 'Mostrar o destaque 4 de 4: Saiba hoje quais clientes precisam de atenção.',
      'hero.pausar': 'Pausar a troca automática dos destaques',
      'hero.pausarTexto': 'Pausar',
      'hero.retomar': 'Retomar',
      'win.inbox': 'EIXO · caixa de entrada',
      'win.pipeline': 'EIXO · pipeline de vendas',
      'win.negocio': 'EIXO · negociação',
      'win.relatorios': 'EIXO · relatórios',
      'win.proposta': 'EIXO · proposta',
      'win.cliente': 'EIXO · ficha do cliente',
      'win.agenda': 'EIXO · agenda',
      'alt.inbox': 'Caixa de entrada unificada do EIXO, com conversas de WhatsApp e e-mail e o painel do contato',
      'alt.phonePainel': 'Painel do EIXO no celular, com valores, tarefas e relatórios',
      'alt.pipeline': 'Pipeline de vendas do EIXO com colunas por etapa, valores e responsáveis',
      'alt.phoneNegocio': 'Oportunidade no celular, com os avisos e o andamento no funil',
      'alt.negocio': 'Tela de uma negociação no EIXO: avisos no topo e o andamento por etapa, com prazo e responsável',
      'alt.proposta': 'Proposta comercial do EIXO com itens, total e os botões aprovar e recusar',
      'alt.relatorios': 'Painel de relatórios do EIXO com conversas, tempo de resposta, satisfação e gráficos',
      'alt.agenda': 'Agenda do EIXO com os compromissos da equipe coloridos por prioridade',
      'alt.inboxTab': 'Caixa de entrada do EIXO com conversas por canal e o painel do contato',
      'alt.pipelineTab': 'Quadro do funil de vendas do EIXO com colunas por etapa, valores e prazos',
      'alt.contato': 'Ficha do cliente no EIXO com contatos, endereço, tarefas e e-mails',
      'alt.agendaTab': 'Calendário do mês com os compromissos da equipe coloridos por prioridade',
      'alt.figura': 'Tela de uma negociação no EIXO: avisos de atenção no topo e o andamento por etapa do funil, com prazo e responsável',
      'alt.phonePainel2': 'Início no celular: valores, tarefas em aberto e relatórios',
      'aviso.1': '<b>Todas as conexões</b>Site, WhatsApp, e-mail e outros canais chegam na mesma caixa de entrada.',
      'aviso.2': '<b>Funil sob controle</b>Cada negociação com etapa, valor, responsável e prazo.',
      'aviso.3': '<b>Proposta aprovada</b>O cliente aprovou pelo link e o Pix já fica pronto para cobrar.',
      'aviso.4': '<b>Para hoje e atrasados</b>Filtros de um clique para começar o dia pelo que importa.',
      'faixa.rotulo': 'Desenvolvido por',
      'faixa.role': 'Desenvolvedor · LinkedIn',
      'faixa.texto': 'Projeto de código aberto sob a licença MIT, construído sobre o Chatwoot.',
      'dores.h': 'Onde a venda escapa na sua empresa?',
      'dores.sub': 'São situações comuns no dia a dia, e cada uma custa um atendimento ou uma venda.',
      'dores.q1': 'Conversa no WhatsApp, e-mail no Gmail, contato no celular. Ninguém sabe onde cada cliente parou.',
      'dores.a1': 'Site, WhatsApp, e-mail e outros canais caem numa única caixa de entrada. O atendente vê o histórico completo antes de responder, e nada fica perdido em aparelhos diferentes.',
      'dores.q2': 'O interessado pediu preço e sumiu, porque ninguém acompanhou o próximo passo.',
      'dores.a2': 'Cada oportunidade tem etapa, valor, responsável e prazo num quadro kanban. Passou do prazo, fica marcada como atrasada e o responsável é avisado. O que precisa de ação aparece no topo.',
      'dores.q3': 'A proposta foi por e-mail, em PDF, e até hoje ninguém sabe se o cliente leu.',
      'dores.a3': 'A proposta vai por link. O cliente aprova ou recusa ali mesmo, sem login, e a resposta aparece na negociação. Quem vende acompanha cada passo sem precisar cobrar por telefone.',
      'dores.q4': 'O histórico do cliente está na cabeça do vendedor. Quando ele sai, a carteira vai junto.',
      'dores.a4': 'Contatos, empresas, etiquetas e cada interação ficam salvos no sistema da empresa, não no celular de quem vende. Quem assume a carteira continua de onde o outro parou.',
      'dores.comO': 'Com o',
      'fig.cap': 'Cada negociação diz o que precisa de atenção agora.',
      'fig.sub': 'Tela do EIXO: prazo, etapa, proposta e quem ainda não viu a última movimentação.',
      'calc.h': 'Quanto vale o que fica sem retorno na sua empresa?',
      'calc.sub': 'Faça a conta com os números de um mês normal.',
      'calc.l1': 'Atendimentos ou orçamentos por mês',
      'calc.l2': 'Valor médio de uma venda',
      'calc.l3': 'Quantos ficam sem resposta',
      'calc.rotulo': 'Por mês, em oportunidades que ficaram sem retorno',
      'calc.nota': 'Nem todo contato retomado vira venda. A conta mostra só o que fica sem acompanhamento. No EIXO, cada um deles teria um responsável e um próximo passo.',
      'calc.github': 'Ver o projeto no GitHub',
      'calc.ano': 'Em um ano',
      'calc.esquecidos': 'Clientes esquecidos',
      'calc.pormes': 'por mês',
      'sis.h': 'O sistema no dia a dia da equipe',
      'sis.tabs': 'Escolha a tela',
      'tab.atendimento': 'Atendimento',
      'tab.funil': 'Funil de vendas',
      'tab.proposta': 'Proposta',
      'tab.cliente': 'Ficha do cliente',
      'tab.agenda': 'Agenda',
      'p.atendimento.h': 'Responda em segundos',
      'p.atendimento.d': 'Conversas de WhatsApp, site, e-mail e outros canais numa só caixa de entrada. O histórico do cliente fica ao lado da mensagem, e a resposta sai sem trocar de aba.',
      'p.atendimento.l1': 'Uma caixa de entrada para todos os canais',
      'p.atendimento.l2': 'Notas privadas e @menções para o time',
      'p.atendimento.l3': 'Respostas prontas e distribuição automática',
      'p.funil.h': 'O funil inteiro numa tela',
      'p.funil.d': 'Cada coluna é uma etapa, com o total em reais e o número de negociações. O cartão mostra o cliente, o responsável, o valor e o prazo da próxima ação.',
      'p.funil.l1': 'Arraste o cartão para mudar de etapa',
      'p.funil.l2': 'Negociação atrasada aparece em destaque',
      'p.funil.l3': 'Um funil para cada tipo de venda',
      'p.proposta.h': 'Proposta que o cliente responde',
      'p.proposta.d': 'Monte a proposta dentro da negociação, com itens, condições e validade. O cliente recebe um link, aprova ou recusa, e a resposta aparece na oportunidade.',
      'p.proposta.l1': 'Sem PDF perdido no e-mail',
      'p.proposta.l2': 'Validade com data',
      'p.proposta.l3': 'O logo da sua empresa no topo',
      'p.cliente.h': 'O histórico do cliente fica na empresa',
      'p.cliente.d': 'Contatos, endereço, tarefas, e-mails trocados e o que o cliente aceita receber. Quem atende hoje sabe o que foi combinado ontem.',
      'p.cliente.l1': 'Contatos e empresas com histórico',
      'p.cliente.l2': 'Etiquetas e atributos personalizados',
      'p.cliente.l3': 'Consentimento da LGPD guardado',
      'p.agenda.h': 'A agenda da equipe com os prazos do funil',
      'p.agenda.d': 'Compromissos e prazos de cada negociação aparecem no calendário, com a cor da prioridade. Dá para sincronizar com o Google Agenda.',
      'p.agenda.l1': 'Mês, semana, dia e lista',
      'p.agenda.l2': 'Cores por prioridade',
      'p.agenda.l3': 'Sincroniza com o Google Agenda',
      'celular.h': 'Quem atende na rua também usa',
      'celular.sub': 'No celular, o EIXO abre no navegador, sem instalar nada. Na visita, o atendente vê o histórico, responde o cliente e atualiza a oportunidade na hora.',
      'celular.l1': 'Conversas e avisos do dia',
      'celular.l2': 'Telefone, e-mail e outros canais a um toque',
      'celular.l3': 'Oportunidades e valores no bolso',
      'rec.h': 'Atendimento, CRM, Pix e IA com o mesmo cadastro de clientes',
      'rec.a1.selo': 'Canais unificados',
      'rec.a1.h': 'Atendimento omnicanal',
      'rec.a1.d': 'Chat ao vivo no site, e-mail, WhatsApp e outros canais numa só caixa de entrada, com atribuição automática, horário de atendimento e respostas prontas.',
      'rec.a2.selo': 'Funil e propostas',
      'rec.a2.h': 'CRM e vendas',
      'rec.a2.d': 'Funil kanban por etapa, contatos e empresas com histórico, etiquetas e atributos personalizados, propostas com link e campanhas para se antecipar ao cliente.',
      'rec.a3.selo': 'Automação e IA',
      'rec.a3.h': 'Inteligência e produtividade',
      'rec.a3.d': 'Agente de IA para responder o repetitivo, automações e fluxos para padronizar o atendimento, central de ajuda integrada e relatórios em tempo real.',
      'rec.a4.selo': 'Pix e financeiro',
      'rec.a4.h': 'Do orçamento ao recebimento',
      'rec.a4.d': 'A proposta aprovada gera um Pix com QR Code pronto para enviar. Quando o pagamento é confirmado, a receita entra no financeiro e o lançamento aparece sozinho, sem digitar de novo.',
      'rec.mod.h': 'Também vem integrado',
      'rec.m1': '<b>Catálogo e estoque.</b> Produtos, categorias, variações e controle de estoque.',
      'rec.m2': '<b>Rastreamento.</b> A jornada do visitante até a venda, com relatórios de origem.',
      'rec.m3': '<b>Consultas.</b> Agendamento por profissional, com o histórico do cliente.',
      'rec.m4': '<b>Proposta por e-mail.</b> Envio com PDF anexo e link de aceite.',
      'rec.m5': '<b>Envio pela conversa.</b> Proposta e cobrança Pix direto do compositor de mensagens.',
      'rec.m6': '<b>Lembretes de agenda.</b> Avisos por e-mail para os contatos antes do compromisso.',
      'fluxo.h': 'Da conversa ao recebimento, sem sair do EIXO',
      'fluxo.sub': 'O diferencial não é um canal isolado: é a integração entre os módulos. Cada etapa alimenta a próxima, sem copiar e colar.',
      'fluxo.s1.h': 'Atenda',
      'fluxo.s1.d': 'Todas as conversas numa caixa de entrada, com o histórico do cliente ao lado da mensagem.',
      'fluxo.s2.h': 'Negocie',
      'fluxo.s2.d': 'Cada orçamento vira uma oportunidade no funil, com etapa, valor, responsável e prazo.',
      'fluxo.s3.h': 'Proponha',
      'fluxo.s3.d': 'Monte a proposta na negociação e envie por link ou por e-mail, com PDF. O cliente aprova sem login.',
      'fluxo.s4.h': 'Cobre',
      'fluxo.s4.d': 'A proposta aprovada gera um Pix com BR Code e QR Code, com validade e confirmação por webhook.',
      'fluxo.s5.h': 'Receba',
      'fluxo.s5.d': 'O pagamento confirmado vira lançamento no financeiro, com contas, categorias e totais por moeda.',
      'seg.quemR': 'Quem está por trás',
      'seg.role': 'Desenvolvedor · LinkedIn',
      'seg.h': 'O EIXO é um projeto aberto de Guilherme Torres',
      'seg.p': 'O EIXO é construído sobre o Chatwoot e distribuído sob a licença MIT. O código, os relatos de problemas e o histórico de cada versão ficam no GitHub, e o convite é para usar, estudar e contribuir.',
      'seg.linkedin': 'Ver no LinkedIn',
      'seg.github': 'Ver no GitHub',
      'seg.dadosH': 'Cuidado com o que é da sua empresa',
      'seg.c1.h': 'Cada um vê só o que é seu',
      'seg.c1.d': 'Perfis de administrador, supervisor e operador, separados por setor e por time.',
      'seg.c2.h': 'Tudo fica registrado',
      'seg.c2.d': 'Acessos, ações importantes e a linha do tempo de cada conversa e negociação.',
      'seg.c3.h': 'LGPD no dia a dia',
      'seg.c3.d': 'Consentimento guardado e controles de acesso para tratar dados com responsabilidade.',
      'seg.c4.h': 'Os dados são seus',
      'seg.c4.d': 'Roda na sua VPS: os dados ficam no seu servidor. Importe de planilha e exporte quando quiser.',
      'faq.h': 'Antes de colocar o EIXO no ar',
      'faq.q1': 'Como coloco o EIXO no ar?',
      'faq.a1': 'O EIXO é auto-hospedado: você precisa de uma <b>VPS ou de um servidor próprio</b>, instala a aplicação seguindo o guia do repositório e depois acessa tudo pelo navegador. Não é um serviço pronto na nuvem de outra empresa.',
      'faq.q2': 'Quanto custa usar o EIXO?',
      'faq.a2': 'O código é aberto e gratuito, sob a licença MIT, sem custo de licença. O único custo é a <b>VPS ou o servidor</b> onde o EIXO vai rodar.',
      'faq.q3': 'Qual VPS eu preciso?',
      'faq.a3': 'Para uma equipe pequena ou média, uma VPS de entrada, com cerca de 2 vCPU, 4 GB de memória e 40 GB de disco, dá conta do recado. Você começa com essa configuração e aumenta conforme o volume de conversas e usuários crescer.',
      'faq.q4': 'Preciso saber programar para instalar?',
      'faq.a4': 'Para usar o sistema, não. A instalação segue um passo a passo documentado no repositório, com Docker, e uma pessoa com o básico de servidor consegue subir o EIXO em poucos minutos. Depois disso, o dia a dia é todo pelo navegador.',
      'faq.q5': 'Consigo trazer meus contatos de uma planilha?',
      'faq.a5': 'Sim. Contatos e outros dados podem ser importados de planilha, e você exporta quando quiser. Os dados ficam no seu servidor, sob o seu controle.',
      'faq.q6': 'Quais canais o EIXO atende?',
      'faq.a6': 'Site, e-mail, WhatsApp e outros canais, todos numa única caixa de entrada.',
      'faq.q7': 'Cada atendente vê as conversas dos outros?',
      'faq.a7': 'Você decide. Há perfis de administrador, supervisor e operador, e cada um enxerga o que faz sentido para o seu papel, time e setor.',
      'faq.q8': 'Onde encontro o código e a documentação?',
      'faq.a8': 'No GitHub, em <a href="https://github.com/torresguilherme/eixo" target="_blank" rel="noopener">github.com/torresguilherme/eixo</a>. Lá estão o código, o guia de instalação e o histórico do projeto.',
      'faq.q9': 'O EIXO cobra por Pix?',
      'faq.a9': 'Sim. A proposta aprovada gera um Pix com BR Code (copia-e-cola) e QR Code, com validade e confirmação por webhook. Quando o pagamento é confirmado, entra no financeiro automaticamente. Hoje o Pix funciona sem provedor: a baixa também pode ser marcada à mão.',
      'faq.q10': 'O financeiro vem incluído?',
      'faq.a10': 'Sim. Contas, categorias e lançamentos, com os totais separados por moeda.',
      'faq.q11': 'Tem catálogo e controle de estoque?',
      'faq.a11': 'Sim. Cadastro de produtos, categorias e variações, com controle de estoque e componentes.',
      'faq.q12': 'Consigo enviar a proposta por e-mail?',
      'faq.a12': 'Sim. A proposta sai por e-mail com o PDF anexo e o link de aceite, e o cliente aprova ou recusa sem precisar de login.',
      'final.h': 'Coloque o EIXO no ar na sua VPS.',
      'final.p': 'O EIXO é auto-hospedado: clone o repositório, suba em uma VPS ou em um servidor próprio seguindo o guia de instalação e traga as conexões da sua empresa para um só eixo. Código aberto, licença MIT.',
      'final.github': 'Ver no GitHub',
      'final.falar': 'Falar com o autor',
      'rodape.desc': 'Atendimento, CRM, Pix, financeiro e IA num só lugar. Todas as conexões passam por aqui.',
      'rodape.label': 'Rodapé',
      'rodape.licenca': 'Licença MIT',
      'rodape.copy': '© 2026 EIXO. Todos os direitos reservados.',
      'rodape.dev': 'Desenvolvido por <a href="https://www.linkedin.com/in/torresguilherme1/" target="_blank" rel="noopener">Guilherme Torres</a> · Baseado no Chatwoot · Licença MIT'
    },

    en: {
      'meta.title': 'EIXO · service, sales and AI in one place',
      'meta.desc': 'EIXO brings omnichannel service, CRM, Pix, finance and artificial intelligence together in a single open-source platform. Every connection runs through here.',
      'skip': 'Skip to content',
      'nav.label': 'Sections',
      'nav.sistema': 'The system',
      'nav.recursos': 'Features',
      'nav.seguranca': 'Security',
      'nav.duvidas': 'FAQ',
      'lang.label': 'Language',
      'topo.github': 'View on GitHub',
      'topo.githubCurto': 'GitHub',
      'hero.1.t': 'All your <span class="ex-grifo">channels</span> in one place.',
      'hero.1.d': 'Website, WhatsApp, email and other channels in a single inbox. Agents see the customer\u2019s full history before replying, without switching tabs.',
      'hero.2.t': 'Stop losing deals <span class="ex-grifo">to forgetfulness.</span>',
      'hero.2.d': 'In EIXO every quote becomes an opportunity with a stage, value, owner and due date. Open the pipeline and see at a glance what is moving, what is stuck and how much money sits in each stage.',
      'hero.3.t': 'Every quote with <span class="ex-grifo">an owner, a deadline and a next step.</span>',
      'hero.3.d': 'Build the proposal inside the deal and send it as a link or by email. The customer approves or declines right there, with no login, and the answer shows up on the opportunity. Once approved, the Pix is ready to charge.',
      'hero.4.t': 'Know today which customers <span class="ex-grifo">need attention.</span>',
      'hero.4.d': 'The list shows what is due today and what is already late, per salesperson. The calendar brings the team\u2019s appointments together, reports show service and satisfaction in real time, and the finance module shows what came in.',
      'hero.github': 'View on GitHub',
      'hero.verSistema': 'See the system inside',
      'hero.g1': 'Open source (MIT)',
      'hero.g2': 'Install on your VPS',
      'hero.g3': 'On desktop and mobile',
      'hero.d1': 'Show highlight 1 of 4: All your channels in one place.',
      'hero.d2': 'Show highlight 2 of 4: Stop losing deals to forgetfulness.',
      'hero.d3': 'Show highlight 3 of 4: Every quote with an owner, a deadline and a next step.',
      'hero.d4': 'Show highlight 4 of 4: Know today which customers need attention.',
      'hero.pausar': 'Pause automatic highlight rotation',
      'hero.pausarTexto': 'Pause',
      'hero.retomar': 'Resume',
      'win.inbox': 'EIXO · inbox',
      'win.pipeline': 'EIXO · sales pipeline',
      'win.negocio': 'EIXO · deal',
      'win.relatorios': 'EIXO · reports',
      'win.proposta': 'EIXO · proposal',
      'win.cliente': 'EIXO · customer record',
      'win.agenda': 'EIXO · calendar',
      'alt.inbox': 'EIXO unified inbox, with WhatsApp and email conversations and the contact panel',
      'alt.phonePainel': 'EIXO dashboard on mobile, with values, tasks and reports',
      'alt.pipeline': 'EIXO sales pipeline with columns by stage, values and owners',
      'alt.phoneNegocio': 'Opportunity on mobile, with alerts and pipeline progress',
      'alt.negocio': 'An EIXO deal screen: alerts at the top and stage-by-stage progress, with due date and owner',
      'alt.proposta': 'EIXO commercial proposal with items, total and the approve and decline buttons',
      'alt.relatorios': 'EIXO reports dashboard with conversations, response time, satisfaction and charts',
      'alt.agenda': 'EIXO calendar with the team\u2019s appointments colour-coded by priority',
      'alt.inboxTab': 'EIXO inbox with conversations by channel and the contact panel',
      'alt.pipelineTab': 'EIXO sales pipeline board with columns by stage, values and deadlines',
      'alt.contato': 'Customer record in EIXO with contacts, address, tasks and emails',
      'alt.agendaTab': 'Month calendar with the team\u2019s appointments colour-coded by priority',
      'alt.figura': 'An EIXO deal screen: attention alerts at the top and stage-by-stage pipeline progress, with due date and owner',
      'alt.phonePainel2': 'Mobile home: values, open tasks and reports',
      'aviso.1': '<b>All channels</b>Website, WhatsApp, email and other channels land in the same inbox.',
      'aviso.2': '<b>Pipeline under control</b>Every deal with a stage, value, owner and due date.',
      'aviso.3': '<b>Proposal approved</b>The customer approved via the link and the Pix is ready to charge.',
      'aviso.4': '<b>For today and overdue</b>One-click filters to start the day with what matters.',
      'faixa.rotulo': 'Developed by',
      'faixa.role': 'Developer · LinkedIn',
      'faixa.texto': 'Open-source project under the MIT license, built on Chatwoot.',
      'dores.h': 'Where do sales slip away in your company?',
      'dores.sub': 'These are everyday situations, and each one costs a conversation or a sale.',
      'dores.q1': 'A chat on WhatsApp, email in Gmail, a call on the phone. No one knows where each customer stopped.',
      'dores.a1': 'Website, WhatsApp, email and other channels fall into a single inbox. Agents see the full history before replying, and nothing gets lost across different devices.',
      'dores.q2': 'The lead asked for a price and vanished, because no one followed up on the next step.',
      'dores.a2': 'Every opportunity has a stage, value, owner and due date on a kanban board. Past its deadline, it is flagged as late and the owner is notified. What needs action rises to the top.',
      'dores.q3': 'The proposal went out by email, as a PDF, and to this day no one knows if the customer read it.',
      'dores.a3': 'The proposal goes out as a link. The customer approves or declines right there, with no login, and the answer shows up on the deal. Whoever sells follows every step without chasing by phone.',
      'dores.q4': 'The customer\u2019s history lives in the salesperson\u2019s head. When they leave, the accounts leave with them.',
      'dores.a4': 'Contacts, companies, labels and every interaction are saved in the company\u2019s system, not on the salesperson\u2019s phone. Whoever takes over the accounts continues where the other stopped.',
      'dores.comO': 'With',
      'fig.cap': 'Every deal tells you what needs attention right now.',
      'fig.sub': 'EIXO screen: due date, stage, proposal and who has not seen the latest update.',
      'calc.h': 'How much is lost to leads that never get a reply?',
      'calc.sub': 'Run the numbers for a typical month.',
      'calc.l1': 'Conversations or quotes per month',
      'calc.l2': 'Average value of a sale',
      'calc.l3': 'How many get no reply',
      'calc.rotulo': 'Per month, in opportunities left without a reply',
      'calc.nota': 'Not every rekindled lead becomes a sale. The math only shows what goes without follow-up. In EIXO, each of them would have an owner and a next step.',
      'calc.github': 'View the project on GitHub',
      'calc.ano': 'In a year',
      'calc.esquecidos': 'Forgotten customers',
      'calc.pormes': 'per month',
      'sis.h': 'The system inside the team\u2019s daily routine',
      'sis.tabs': 'Choose the screen',
      'tab.atendimento': 'Inbox',
      'tab.funil': 'Sales pipeline',
      'tab.proposta': 'Proposal',
      'tab.cliente': 'Customer record',
      'tab.agenda': 'Calendar',
      'p.atendimento.h': 'Reply in seconds',
      'p.atendimento.d': 'Conversations from WhatsApp, website, email and other channels in one inbox. The customer\u2019s history sits beside the message, and you reply without switching tabs.',
      'p.atendimento.l1': 'One inbox for every channel',
      'p.atendimento.l2': 'Private notes and @mentions for the team',
      'p.atendimento.l3': 'Canned replies and automatic assignment',
      'p.funil.h': 'The whole pipeline on one screen',
      'p.funil.d': 'Each column is a stage, with the total and the number of deals. The card shows the customer, the owner, the value and the next action\u2019s due date.',
      'p.funil.l1': 'Drag the card to change stages',
      'p.funil.l2': 'Late deals stand out',
      'p.funil.l3': 'One pipeline per type of sale',
      'p.proposta.h': 'A proposal the customer answers',
      'p.proposta.d': 'Build the proposal inside the deal, with items, terms and validity. The customer receives a link, approves or declines, and the answer appears on the opportunity.',
      'p.proposta.l1': 'No PDF lost in email',
      'p.proposta.l2': 'Validity with a date',
      'p.proposta.l3': 'Your company logo at the top',
      'p.cliente.h': 'The customer\u2019s history stays with the company',
      'p.cliente.d': 'Contacts, address, tasks, exchanged emails and what the customer agrees to receive. Whoever serves today knows what was agreed yesterday.',
      'p.cliente.l1': 'Contacts and companies with history',
      'p.cliente.l2': 'Labels and custom attributes',
      'p.cliente.l3': 'Stored LGPD consent',
      'p.agenda.h': 'The team calendar with pipeline deadlines',
      'p.agenda.d': 'Appointments and deadlines for each deal appear on the calendar, colour-coded by priority. You can sync it with Google Calendar.',
      'p.agenda.l1': 'Month, week, day and list',
      'p.agenda.l2': 'Colours by priority',
      'p.agenda.l3': 'Syncs with Google Calendar',
      'celular.h': 'Those who serve on the go use it too',
      'celular.sub': 'On mobile, EIXO opens in the browser, with nothing to install. During a visit, the agent sees the history, replies to the customer and updates the opportunity on the spot.',
      'celular.l1': 'The day\u2019s conversations and alerts',
      'celular.l2': 'Phone, email and other channels one tap away',
      'celular.l3': 'Opportunities and values in your pocket',
      'rec.h': 'Service, CRM, Pix and AI sharing the same customer records',
      'rec.a1.selo': 'Unified channels',
      'rec.a1.h': 'Omnichannel service',
      'rec.a1.d': 'Live chat on the website, email, WhatsApp and other channels in one inbox, with automatic assignment, business hours and canned replies.',
      'rec.a2.selo': 'Pipeline and proposals',
      'rec.a2.h': 'CRM and sales',
      'rec.a2.d': 'Kanban pipeline by stage, contacts and companies with history, labels and custom attributes, link-based proposals and campaigns to get ahead of the customer.',
      'rec.a3.selo': 'Automation and AI',
      'rec.a3.h': 'Intelligence and productivity',
      'rec.a3.d': 'An AI agent to handle the repetitive work, automations and flows to standardise service, an integrated help centre and real-time reports.',
      'rec.a4.selo': 'Pix and finance',
      'rec.a4.h': 'From quote to payment',
      'rec.a4.d': 'An approved proposal generates a Pix with a ready-to-send QR Code. When payment is confirmed, the revenue lands in the finance module and the entry appears on its own, with nothing retyped.',
      'rec.mod.h': 'Also built in',
      'rec.m1': '<b>Catalogue and stock.</b> Products, categories, variations and stock control.',
      'rec.m2': '<b>Tracking.</b> The visitor\u2019s journey all the way to the sale, with source reports.',
      'rec.m3': '<b>Appointments.</b> Booking per professional, with the customer\u2019s history.',
      'rec.m4': '<b>Proposal by email.</b> Sent with the PDF attached and an approval link.',
      'rec.m5': '<b>Send from the chat.</b> Proposal and Pix charge straight from the message composer.',
      'rec.m6': '<b>Calendar reminders.</b> Email reminders to contacts before the appointment.',
      'fluxo.h': 'From the chat to payment, without leaving EIXO',
      'fluxo.sub': 'The difference is not a single channel: it is the integration between modules. Each step feeds the next, with no copy and paste.',
      'fluxo.s1.h': 'Serve',
      'fluxo.s1.d': 'Every conversation in one inbox, with the customer\u2019s history beside the message.',
      'fluxo.s2.h': 'Negotiate',
      'fluxo.s2.d': 'Every quote becomes an opportunity in the pipeline, with a stage, value, owner and due date.',
      'fluxo.s3.h': 'Propose',
      'fluxo.s3.d': 'Build the proposal in the deal and send it by link or email, with a PDF. The customer approves without a login.',
      'fluxo.s4.h': 'Charge',
      'fluxo.s4.d': 'The approved proposal generates a Pix with a BR Code and QR Code, with validity and webhook confirmation.',
      'fluxo.s5.h': 'Get paid',
      'fluxo.s5.d': 'The confirmed payment becomes an entry in the finance module, with accounts, categories and totals by currency.',
      'seg.quemR': 'Who is behind it',
      'seg.role': 'Developer · LinkedIn',
      'seg.h': 'EIXO is an open project by Guilherme Torres',
      'seg.p': 'EIXO is built on Chatwoot and distributed under the MIT license. The code, the issues and the history of every release live on GitHub, and the invitation is to use it, study it and contribute.',
      'seg.linkedin': 'View on LinkedIn',
      'seg.github': 'View on GitHub',
      'seg.dadosH': 'Care for what belongs to your company',
      'seg.c1.h': 'Everyone sees only what is theirs',
      'seg.c1.d': 'Administrator, supervisor and agent roles, separated by department and team.',
      'seg.c2.h': 'Everything is logged',
      'seg.c2.d': 'Access, important actions and the timeline of every conversation and deal.',
      'seg.c3.h': 'LGPD in daily practice',
      'seg.c3.d': 'Stored consent and access controls to handle data responsibly.',
      'seg.c4.h': 'The data is yours',
      'seg.c4.d': 'It runs on your VPS: the data stays on your server. Import from a spreadsheet and export whenever you want.',
      'faq.h': 'Before putting EIXO live',
      'faq.q1': 'How do I get EIXO running?',
      'faq.a1': 'EIXO is self-hosted: you need a <b>VPS or your own server</b>, install the application following the repository guide and then access everything through the browser. It is not a ready-made service in someone else\u2019s cloud.',
      'faq.q2': 'How much does it cost to use EIXO?',
      'faq.a2': 'The code is open and free, under the MIT license, with no license fee. The only cost is the <b>VPS or server</b> where EIXO runs.',
      'faq.q3': 'Which VPS do I need?',
      'faq.a3': 'For a small or mid-sized team, an entry-level VPS with about 2 vCPU, 4 GB of memory and 40 GB of disk does the job. Start with that setup and scale up as the volume of conversations and users grows.',
      'faq.q4': 'Do I need to know how to code to install it?',
      'faq.a4': 'To use the system, no. Installation follows a documented step-by-step in the repository, with Docker, and someone with basic server skills can get EIXO up in a few minutes. After that, the day-to-day is all in the browser.',
      'faq.q5': 'Can I bring my contacts from a spreadsheet?',
      'faq.a5': 'Yes. Contacts and other data can be imported from a spreadsheet, and you export whenever you want. The data stays on your server, under your control.',
      'faq.q6': 'Which channels does EIXO handle?',
      'faq.a6': 'Website, email, WhatsApp and other channels, all in a single inbox.',
      'faq.q7': 'Does every agent see the others\u2019 conversations?',
      'faq.a7': 'You decide. There are administrator, supervisor and agent roles, and each one sees what makes sense for their role, team and department.',
      'faq.q8': 'Where do I find the code and the documentation?',
      'faq.a8': 'On GitHub, at <a href="https://github.com/torresguilherme/eixo" target="_blank" rel="noopener">github.com/torresguilherme/eixo</a>. There you find the code, the installation guide and the project history.',
      'faq.q9': 'Does EIXO charge with Pix?',
      'faq.a9': 'Yes. An approved proposal generates a Pix with a BR Code (copy-and-paste) and QR Code, with validity and webhook confirmation. When payment is confirmed, it lands in the finance module automatically. Today Pix works without a provider: the entry can also be marked by hand.',
      'faq.q10': 'Is the finance module included?',
      'faq.a10': 'Yes. Accounts, categories and entries, with totals separated by currency.',
      'faq.q11': 'Is there a catalogue and stock control?',
      'faq.a11': 'Yes. Products, categories and variations, with stock control and components.',
      'faq.q12': 'Can I send the proposal by email?',
      'faq.a12': 'Yes. The proposal goes out by email with the PDF attached and the approval link, and the customer approves or declines without a login.',
      'final.h': 'Get EIXO live on your VPS.',
      'final.p': 'EIXO is self-hosted: clone the repository, deploy it on a VPS or your own server following the installation guide, and bring your company\u2019s connections onto a single axis. Open source, MIT license.',
      'final.github': 'View on GitHub',
      'final.falar': 'Talk to the author',
      'rodape.desc': 'CRM, service, Pix, finance and AI in one place. Every connection runs through here.',
      'rodape.label': 'Footer',
      'rodape.licenca': 'MIT license',
      'rodape.copy': '© 2026 EIXO. All rights reserved.',
      'rodape.dev': 'Developed by <a href="https://www.linkedin.com/in/torresguilherme1/" target="_blank" rel="noopener">Guilherme Torres</a> · Based on Chatwoot · MIT license'
    },

    es: {
      'meta.title': 'EIXO · atención, ventas e IA en un solo lugar',
      'meta.desc': 'EIXO reúne atención omnicanal, CRM, Pix, finanzas e inteligencia artificial en una sola plataforma de código abierto. Todas las conexiones pasan por aquí.',
      'skip': 'Ir al contenido',
      'nav.label': 'Secciones',
      'nav.sistema': 'El sistema',
      'nav.recursos': 'Recursos',
      'nav.seguranca': 'Seguridad',
      'nav.duvidas': 'Preguntas',
      'lang.label': 'Idioma',
      'topo.github': 'Ver en GitHub',
      'topo.githubCurto': 'GitHub',
      'hero.1.t': 'Todas tus <span class="ex-grifo">conexiones</span> en un solo lugar.',
      'hero.1.d': 'Sitio web, WhatsApp, correo y otros canales en una única bandeja de entrada. El agente ve el historial completo del cliente antes de responder, sin cambiar de pestaña.',
      'hero.2.t': 'Deja de perder ventas <span class="ex-grifo">por olvido.</span>',
      'hero.2.d': 'En EIXO cada presupuesto se convierte en una oportunidad con etapa, valor, responsable y plazo. Abre el embudo y ves de un vistazo qué avanza, qué se atascó y cuánto dinero hay en cada etapa.',
      'hero.3.t': 'Cada presupuesto con <span class="ex-grifo">responsable, plazo y próximo paso.</span>',
      'hero.3.d': 'Arma la propuesta dentro de la negociación y envíala por enlace o correo. El cliente aprueba o rechaza ahí mismo, sin iniciar sesión, y la respuesta aparece en la oportunidad. Aprobada, el Pix queda listo para cobrar.',
      'hero.4.t': 'Sabe hoy qué clientes <span class="ex-grifo">necesitan atención.</span>',
      'hero.4.d': 'La lista muestra lo que vence hoy y lo que ya está atrasado, por vendedor. La agenda reúne las citas del equipo, los informes muestran atención y satisfacción en tiempo real, y finanzas dice lo que entró.',
      'hero.github': 'Ver en GitHub',
      'hero.verSistema': 'Ver el sistema por dentro',
      'hero.g1': 'Código abierto (MIT)',
      'hero.g2': 'Instálalo en tu VPS',
      'hero.g3': 'En computadora y móvil',
      'hero.d1': 'Mostrar el destacado 1 de 4: Todas tus conexiones en un solo lugar.',
      'hero.d2': 'Mostrar el destacado 2 de 4: Deja de perder ventas por olvido.',
      'hero.d3': 'Mostrar el destacado 3 de 4: Cada presupuesto con responsable, plazo y próximo paso.',
      'hero.d4': 'Mostrar el destacado 4 de 4: Sabe hoy qué clientes necesitan atención.',
      'hero.pausar': 'Pausar el cambio automático de destacados',
      'hero.pausarTexto': 'Pausar',
      'hero.retomar': 'Reanudar',
      'win.inbox': 'EIXO · bandeja de entrada',
      'win.pipeline': 'EIXO · embudo de ventas',
      'win.negocio': 'EIXO · negociación',
      'win.relatorios': 'EIXO · informes',
      'win.proposta': 'EIXO · propuesta',
      'win.cliente': 'EIXO · ficha del cliente',
      'win.agenda': 'EIXO · agenda',
      'alt.inbox': 'Bandeja de entrada unificada de EIXO, con conversaciones de WhatsApp y correo y el panel del contacto',
      'alt.phonePainel': 'Panel de EIXO en el celular, con valores, tareas e informes',
      'alt.pipeline': 'Embudo de ventas de EIXO con columnas por etapa, valores y responsables',
      'alt.phoneNegocio': 'Oportunidad en el celular, con los avisos y el avance en el embudo',
      'alt.negocio': 'Pantalla de una negociación en EIXO: avisos arriba y el avance por etapa, con plazo y responsable',
      'alt.proposta': 'Propuesta comercial de EIXO con ítems, total y los botones aprobar y rechazar',
      'alt.relatorios': 'Panel de informes de EIXO con conversaciones, tiempo de respuesta, satisfacción y gráficos',
      'alt.agenda': 'Agenda de EIXO con las citas del equipo coloreadas por prioridad',
      'alt.inboxTab': 'Bandeja de entrada de EIXO con conversaciones por canal y el panel del contacto',
      'alt.pipelineTab': 'Tablero del embudo de ventas de EIXO con columnas por etapa, valores y plazos',
      'alt.contato': 'Ficha del cliente en EIXO con contactos, dirección, tareas y correos',
      'alt.agendaTab': 'Calendario del mes con las citas del equipo coloreadas por prioridad',
      'alt.figura': 'Pantalla de una negociación en EIXO: avisos de atención arriba y el avance por etapa del embudo, con plazo y responsable',
      'alt.phonePainel2': 'Inicio en el celular: valores, tareas abiertas e informes',
      'aviso.1': '<b>Todas las conexiones</b>Sitio web, WhatsApp, correo y otros canales llegan a la misma bandeja de entrada.',
      'aviso.2': '<b>Embudo bajo control</b>Cada negociación con etapa, valor, responsable y plazo.',
      'aviso.3': '<b>Propuesta aprobada</b>El cliente aprobó por el enlace y el Pix queda listo para cobrar.',
      'aviso.4': '<b>Para hoy y atrasadas</b>Filtros de un clic para empezar el día por lo que importa.',
      'faixa.rotulo': 'Desarrollado por',
      'faixa.role': 'Desarrollador · LinkedIn',
      'faixa.texto': 'Proyecto de código abierto bajo la licencia MIT, construido sobre Chatwoot.',
      'dores.h': '¿Dónde se escapan las ventas en tu empresa?',
      'dores.sub': 'Son situaciones cotidianas, y cada una cuesta una atención o una venta.',
      'dores.q1': 'Conversación en WhatsApp, correo en Gmail, contacto en el celular. Nadie sabe dónde quedó cada cliente.',
      'dores.a1': 'Sitio web, WhatsApp, correo y otros canales caen en una única bandeja de entrada. El agente ve el historial completo antes de responder, y nada se pierde en distintos dispositivos.',
      'dores.q2': 'El cliente potencial pidió el precio y desapareció, porque nadie dio seguimiento al próximo paso.',
      'dores.a2': 'Cada oportunidad tiene etapa, valor, responsable y plazo en un tablero kanban. Si pasa el plazo, se marca como atrasada y se avisa al responsable. Lo que requiere acción aparece arriba.',
      'dores.q3': 'La propuesta salió por correo, en PDF, y hasta hoy nadie sabe si el cliente la leyó.',
      'dores.a3': 'La propuesta va por enlace. El cliente aprueba o rechaza ahí mismo, sin iniciar sesión, y la respuesta aparece en la negociación. Quien vende sigue cada paso sin tener que perseguir por teléfono.',
      'dores.q4': 'El historial del cliente está en la cabeza del vendedor. Cuando se va, la cartera se va con él.',
      'dores.a4': 'Contactos, empresas, etiquetas y cada interacción quedan guardados en el sistema de la empresa, no en el celular de quien vende. Quien asume la cartera continúa donde el otro quedó.',
      'dores.comO': 'Con',
      'fig.cap': 'Cada negociación dice lo que necesita atención ahora.',
      'fig.sub': 'Pantalla de EIXO: plazo, etapa, propuesta y quién aún no vio el último movimiento.',
      'calc.h': '¿Cuánto vale lo que queda sin respuesta en tu empresa?',
      'calc.sub': 'Haz la cuenta con los números de un mes normal.',
      'calc.l1': 'Atenciones o presupuestos por mes',
      'calc.l2': 'Valor promedio de una venta',
      'calc.l3': 'Cuántos quedan sin respuesta',
      'calc.rotulo': 'Por mes, en oportunidades que quedaron sin respuesta',
      'calc.nota': 'No todo contacto retomado se convierte en venta. La cuenta solo muestra lo que queda sin seguimiento. En EIXO, cada uno tendría un responsable y un próximo paso.',
      'calc.github': 'Ver el proyecto en GitHub',
      'calc.ano': 'En un año',
      'calc.esquecidos': 'Clientes olvidados',
      'calc.pormes': 'por mes',
      'sis.h': 'El sistema dentro del día a día del equipo',
      'sis.tabs': 'Elige la pantalla',
      'tab.atendimento': 'Atención',
      'tab.funil': 'Embudo de ventas',
      'tab.proposta': 'Propuesta',
      'tab.cliente': 'Ficha del cliente',
      'tab.agenda': 'Agenda',
      'p.atendimento.h': 'Responde en segundos',
      'p.atendimento.d': 'Conversaciones de WhatsApp, sitio web, correo y otros canales en una sola bandeja de entrada. El historial del cliente queda junto al mensaje, y respondes sin cambiar de pestaña.',
      'p.atendimento.l1': 'Una bandeja de entrada para todos los canales',
      'p.atendimento.l2': 'Notas privadas y @menciones para el equipo',
      'p.atendimento.l3': 'Respuestas guardadas y asignación automática',
      'p.funil.h': 'El embudo completo en una pantalla',
      'p.funil.d': 'Cada columna es una etapa, con el total y el número de negociaciones. La tarjeta muestra el cliente, el responsable, el valor y el plazo de la próxima acción.',
      'p.funil.l1': 'Arrastra la tarjeta para cambiar de etapa',
      'p.funil.l2': 'La negociación atrasada se destaca',
      'p.funil.l3': 'Un embudo para cada tipo de venta',
      'p.proposta.h': 'Una propuesta que el cliente responde',
      'p.proposta.d': 'Arma la propuesta dentro de la negociación, con ítems, condiciones y vigencia. El cliente recibe un enlace, aprueba o rechaza, y la respuesta aparece en la oportunidad.',
      'p.proposta.l1': 'Sin PDF perdido en el correo',
      'p.proposta.l2': 'Vigencia con fecha',
      'p.proposta.l3': 'El logo de tu empresa arriba',
      'p.cliente.h': 'El historial del cliente queda en la empresa',
      'p.cliente.d': 'Contactos, dirección, tareas, correos intercambiados y lo que el cliente acepta recibir. Quien atiende hoy sabe lo que se acordó ayer.',
      'p.cliente.l1': 'Contactos y empresas con historial',
      'p.cliente.l2': 'Etiquetas y atributos personalizados',
      'p.cliente.l3': 'Consentimiento de LGPD guardado',
      'p.agenda.h': 'La agenda del equipo con los plazos del embudo',
      'p.agenda.d': 'Las citas y plazos de cada negociación aparecen en el calendario, con el color de la prioridad. Se puede sincronizar con Google Calendar.',
      'p.agenda.l1': 'Mes, semana, día y lista',
      'p.agenda.l2': 'Colores por prioridad',
      'p.agenda.l3': 'Se sincroniza con Google Calendar',
      'celular.h': 'Quien atiende en la calle también lo usa',
      'celular.sub': 'En el celular, EIXO se abre en el navegador, sin instalar nada. En la visita, el agente ve el historial, responde al cliente y actualiza la oportunidad al momento.',
      'celular.l1': 'Conversaciones y avisos del día',
      'celular.l2': 'Teléfono, correo y otros canales a un toque',
      'celular.l3': 'Oportunidades y valores en el bolsillo',
      'rec.h': 'Atención, CRM, Pix e IA con el mismo registro de clientes',
      'rec.a1.selo': 'Canales unificados',
      'rec.a1.h': 'Atención omnicanal',
      'rec.a1.d': 'Live chat en el sitio, correo, WhatsApp y otros canales en una sola bandeja de entrada, con asignación automática, horario de atención y respuestas guardadas.',
      'rec.a2.selo': 'Embudo y propuestas',
      'rec.a2.h': 'CRM y ventas',
      'rec.a2.d': 'Embudo kanban por etapa, contactos y empresas con historial, etiquetas y atributos personalizados, propuestas por enlace y campañas para anticiparse al cliente.',
      'rec.a3.selo': 'Automatización e IA',
      'rec.a3.h': 'Inteligencia y productividad',
      'rec.a3.d': 'Un agente de IA para responder lo repetitivo, automatizaciones y flujos para estandarizar la atención, centro de ayuda integrado e informes en tiempo real.',
      'rec.a4.selo': 'Pix y finanzas',
      'rec.a4.h': 'Del presupuesto al cobro',
      'rec.a4.d': 'La propuesta aprobada genera un Pix con código QR listo para enviar. Cuando se confirma el pago, el ingreso entra en finanzas y el asiento aparece solo, sin volver a escribirlo.',
      'rec.mod.h': 'También viene integrado',
      'rec.m1': '<b>Catálogo y stock.</b> Productos, categorías, variantes y control de stock.',
      'rec.m2': '<b>Seguimiento.</b> El recorrido del visitante hasta la venta, con informes de origen.',
      'rec.m3': '<b>Consultas.</b> Agenda por profesional, con el historial del cliente.',
      'rec.m4': '<b>Propuesta por correo.</b> Envío con PDF adjunto y enlace de aprobación.',
      'rec.m5': '<b>Envío desde el chat.</b> Propuesta y cobro Pix directo del compositor de mensajes.',
      'rec.m6': '<b>Recordatorios de agenda.</b> Avisos por correo a los contactos antes de la cita.',
      'fluxo.h': 'De la conversación al cobro, sin salir de EIXO',
      'fluxo.sub': 'El diferencial no es un canal aislado: es la integración entre los módulos. Cada etapa alimenta la siguiente, sin copiar y pegar.',
      'fluxo.s1.h': 'Atiende',
      'fluxo.s1.d': 'Todas las conversaciones en una bandeja de entrada, con el historial del cliente junto al mensaje.',
      'fluxo.s2.h': 'Negocia',
      'fluxo.s2.d': 'Cada presupuesto se convierte en una oportunidad en el embudo, con etapa, valor, responsable y plazo.',
      'fluxo.s3.h': 'Propón',
      'fluxo.s3.d': 'Arma la propuesta en la negociación y envíala por enlace o correo, con PDF. El cliente aprueba sin iniciar sesión.',
      'fluxo.s4.h': 'Cobra',
      'fluxo.s4.d': 'La propuesta aprobada genera un Pix con BR Code y código QR, con vigencia y confirmación por webhook.',
      'fluxo.s5.h': 'Recibe',
      'fluxo.s5.d': 'El pago confirmado se convierte en asiento en finanzas, con cuentas, categorías y totales por moneda.',
      'seg.quemR': 'Quién está detrás',
      'seg.role': 'Desarrollador · LinkedIn',
      'seg.h': 'EIXO es un proyecto abierto de Guilherme Torres',
      'seg.p': 'EIXO está construido sobre Chatwoot y distribuido bajo la licencia MIT. El código, las incidencias y el historial de cada versión están en GitHub, y la invitación es a usarlo, estudiarlo y contribuir.',
      'seg.linkedin': 'Ver en LinkedIn',
      'seg.github': 'Ver en GitHub',
      'seg.dadosH': 'Cuidado con lo que es de tu empresa',
      'seg.c1.h': 'Cada uno ve solo lo suyo',
      'seg.c1.d': 'Perfiles de administrador, supervisor y agente, separados por sector y por equipo.',
      'seg.c2.h': 'Todo queda registrado',
      'seg.c2.d': 'Accesos, acciones importantes y la línea de tiempo de cada conversación y negociación.',
      'seg.c3.h': 'LGPD en el día a día',
      'seg.c3.d': 'Consentimiento guardado y controles de acceso para tratar datos con responsabilidad.',
      'seg.c4.h': 'Los datos son tuyos',
      'seg.c4.d': 'Corre en tu VPS: los datos quedan en tu servidor. Importa desde una planilla y exporta cuando quieras.',
      'faq.h': 'Antes de poner EIXO en marcha',
      'faq.q1': '¿Cómo pongo EIXO en marcha?',
      'faq.a1': 'EIXO es autoalojado: necesitas una <b>VPS o tu propio servidor</b>, instalas la aplicación siguiendo la guía del repositorio y luego accedes a todo desde el navegador. No es un servicio listo en la nube de otra empresa.',
      'faq.q2': '¿Cuánto cuesta usar EIXO?',
      'faq.a2': 'El código es abierto y gratuito, bajo la licencia MIT, sin costo de licencia. El único costo es la <b>VPS o el servidor</b> donde corre EIXO.',
      'faq.q3': '¿Qué VPS necesito?',
      'faq.a3': 'Para un equipo pequeño o mediano, una VPS de entrada, con unos 2 vCPU, 4 GB de memoria y 40 GB de disco, alcanza. Empiezas con esa configuración y la aumentas a medida que crece el volumen de conversaciones y usuarios.',
      'faq.q4': '¿Necesito saber programar para instalarlo?',
      'faq.a4': 'Para usar el sistema, no. La instalación sigue un paso a paso documentado en el repositorio, con Docker, y alguien con lo básico de servidor puede levantar EIXO en pocos minutos. Después de eso, el día a día es todo por el navegador.',
      'faq.q5': '¿Puedo traer mis contactos desde una planilla?',
      'faq.a5': 'Sí. Los contactos y otros datos se pueden importar desde una planilla, y exportas cuando quieras. Los datos quedan en tu servidor, bajo tu control.',
      'faq.q6': '¿Qué canales atiende EIXO?',
      'faq.a6': 'Sitio web, correo, WhatsApp y otros canales, todos en una única bandeja de entrada.',
      'faq.q7': '¿Cada agente ve las conversaciones de los demás?',
      'faq.a7': 'Tú decides. Hay perfiles de administrador, supervisor y agente, y cada uno ve lo que tiene sentido para su rol, equipo y sector.',
      'faq.q8': '¿Dónde encuentro el código y la documentación?',
      'faq.a8': 'En GitHub, en <a href="https://github.com/torresguilherme/eixo" target="_blank" rel="noopener">github.com/torresguilherme/eixo</a>. Ahí están el código, la guía de instalación y el historial del proyecto.',
      'faq.q9': '¿EIXO cobra por Pix?',
      'faq.a9': 'Sí. La propuesta aprobada genera un Pix con BR Code (copiar y pegar) y código QR, con vigencia y confirmación por webhook. Cuando se confirma el pago, entra en finanzas automáticamente. Hoy el Pix funciona sin proveedor: la baja también se puede marcar a mano.',
      'faq.q10': '¿El módulo de finanzas viene incluido?',
      'faq.a10': 'Sí. Cuentas, categorías y asientos, con los totales separados por moneda.',
      'faq.q11': '¿Hay catálogo y control de stock?',
      'faq.a11': 'Sí. Productos, categorías y variantes, con control de stock y componentes.',
      'faq.q12': '¿Puedo enviar la propuesta por correo?',
      'faq.a12': 'Sí. La propuesta sale por correo con el PDF adjunto y el enlace de aprobación, y el cliente aprueba o rechaza sin iniciar sesión.',
      'final.h': 'Pon EIXO en marcha en tu VPS.',
      'final.p': 'EIXO es autoalojado: clona el repositorio, súbelo en una VPS o en tu propio servidor siguiendo la guía de instalación y trae las conexiones de tu empresa a un solo eje. Código abierto, licencia MIT.',
      'final.github': 'Ver en GitHub',
      'final.falar': 'Hablar con el autor',
      'rodape.desc': 'CRM, atención, Pix, finanzas e IA en un solo lugar. Todas las conexiones pasan por aquí.',
      'rodape.label': 'Pie de página',
      'rodape.licenca': 'Licencia MIT',
      'rodape.copy': '© 2026 EIXO. Todos los derechos reservados.',
      'rodape.dev': 'Desarrollado por <a href="https://www.linkedin.com/in/torresguilherme1/" target="_blank" rel="noopener">Guilherme Torres</a> · Basado en Chatwoot · Licencia MIT'
    }
  };

  var idiomaAtual = 'pt';
  var estado = { pausado: false };
  var contaAtualizar = null;
  var pausaRender = null;

  function t9(chave) {
    var dic = IDIOMAS[idiomaAtual] || IDIOMAS.pt;
    return dic[chave] != null ? dic[chave] : IDIOMAS.pt[chave];
  }

  function aplicarIdioma(codigo) {
    if (!IDIOMAS[codigo]) codigo = 'pt';
    idiomaAtual = codigo;

    document.querySelectorAll('[data-i18n]').forEach(function (el) {
      var texto = t9(el.getAttribute('data-i18n'));
      if (texto != null) el.textContent = texto;
    });
    document.querySelectorAll('[data-i18n-html]').forEach(function (el) {
      var html = t9(el.getAttribute('data-i18n-html'));
      if (html != null) el.innerHTML = html;
    });
    document.querySelectorAll('[data-i18n-attr]').forEach(function (el) {
      el.getAttribute('data-i18n-attr').split(',').forEach(function (par) {
        var partes = par.split(':');
        var attr = (partes[0] || '').trim();
        var chave = (partes[1] || '').trim();
        var valor = t9(chave);
        if (attr && valor != null) el.setAttribute(attr, valor);
      });
    });
    document.querySelectorAll('[data-i18n-alt]').forEach(function (el) {
      var alt = t9(el.getAttribute('data-i18n-alt'));
      if (alt != null) el.setAttribute('alt', alt);
    });

    var titulo = t9('meta.title');
    if (titulo) document.title = titulo;
    document.documentElement.lang = codigo === 'pt' ? 'pt-BR' : codigo;

    document.querySelectorAll('[data-idioma]').forEach(function (botao) {
      botao.setAttribute('aria-pressed', botao.getAttribute('data-idioma') === codigo ? 'true' : 'false');
    });

    try { localStorage.setItem('eixo-idioma', codigo); } catch (erro) { /* privacidade */ }

    if (pausaRender) pausaRender();
    if (contaAtualizar) contaAtualizar();
  }

  function initIdiomas() {
    var botoes = document.querySelectorAll('[data-idioma]');
    if (!botoes.length) return;
    botoes.forEach(function (botao) {
      botao.addEventListener('click', function () {
        aplicarIdioma(botao.getAttribute('data-idioma'));
      });
    });

    var salvo = null;
    try { salvo = localStorage.getItem('eixo-idioma'); } catch (erro) { /* privacidade */ }
    aplicarIdioma(salvo && IDIOMAS[salvo] ? salvo : 'pt');
  }

  function initCarrossel() {
    var secao = document.querySelector('[data-carrossel]');
    if (!secao) return;

    var slides = Array.prototype.slice.call(secao.querySelectorAll('[data-slide]'));
    var controles = secao.querySelector('[data-carrossel-controles]');
    var pontos = controles ? Array.prototype.slice.call(controles.querySelectorAll('[data-ir]')) : [];
    var pausa = secao.querySelector('[data-pausa]');
    var pausaTexto = secao.querySelector('[data-pausa-texto]');
    if (!slides.length) return;

    var total = 1;
    slides.forEach(function (slide) {
      total = Math.max(total, Number(slide.getAttribute('data-slide')) + 1);
    });

    var atual = 0;
    var timer = null;

    pausaRender = function () {
      if (!pausa) return;
      var rotulo = t9(estado.pausado ? 'hero.retomar' : 'hero.pausarTexto');
      if (pausaTexto) pausaTexto.textContent = rotulo;
      pausa.setAttribute('aria-label', rotulo);
    };

    function render(indice) {
      atual = (indice + total) % total;
      slides.forEach(function (slide) {
        var ativo = Number(slide.getAttribute('data-slide')) === atual;
        slide.classList.toggle('ex-slide-atual', ativo);
        slide.setAttribute('aria-hidden', ativo ? 'false' : 'true');
      });
      pontos.forEach(function (ponto) {
        ponto.setAttribute('aria-current', Number(ponto.getAttribute('data-ir')) === atual ? 'true' : 'false');
      });
    }

    function parar() {
      if (timer) { clearInterval(timer); timer = null; }
    }

    function tocar() {
      parar();
      if (estado.pausado) return;
      timer = setInterval(function () { render(atual + 1); }, 7000);
    }

    pontos.forEach(function (ponto) {
      ponto.addEventListener('click', function () {
        render(Number(ponto.getAttribute('data-ir')));
        tocar();
      });
    });

    if (pausa) {
      pausa.addEventListener('click', function () {
        estado.pausado = !estado.pausado;
        pausa.classList.toggle('ex-pausado', estado.pausado);
        if (pausaRender) pausaRender();
        if (estado.pausado) parar(); else tocar();
      });
    }

    if (controles) controles.hidden = false;

    var reduzido = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    render(0);
    if (!reduzido) tocar();
  }

  function initAbas() {
    var raiz = document.querySelector('[data-abas]');
    if (!raiz) return;

    var abas = Array.prototype.slice.call(raiz.querySelectorAll('[data-aba]'));
    var paineis = Array.prototype.slice.call(raiz.querySelectorAll('[data-painel]'));
    if (!abas.length || !paineis.length) return;

    function ativar(nome) {
      abas.forEach(function (aba) {
        var selecionada = aba.getAttribute('data-aba') === nome;
        aba.setAttribute('aria-selected', selecionada ? 'true' : 'false');
        aba.tabIndex = selecionada ? 0 : -1;
      });
      paineis.forEach(function (painel) {
        var visivel = painel.getAttribute('data-painel') === nome;
        painel.hidden = !visivel;
        if (visivel) {
          painel.classList.remove('ex-surge');
          void painel.offsetWidth;
          painel.classList.add('ex-surge');
        }
      });
    }

    abas.forEach(function (aba) {
      aba.addEventListener('click', function () { ativar(aba.getAttribute('data-aba')); });
      aba.addEventListener('keydown', function (evento) {
        var passo = evento.key === 'ArrowRight' ? 1 : evento.key === 'ArrowLeft' ? -1 : 0;
        if (!passo) return;
        evento.preventDefault();
        var indice = abas.indexOf(aba);
        var proxima = abas[(indice + passo + abas.length) % abas.length];
        proxima.focus();
        ativar(proxima.getAttribute('data-aba'));
      });
    });
  }

  function initCalculadora() {
    var raiz = document.querySelector('[data-calc]');
    if (!raiz) return;

    var campos = Array.prototype.slice.call(raiz.querySelectorAll('[data-calc-campo]'));
    if (!campos.length) return;

    var saida = {};
    raiz.querySelectorAll('[data-calc-saida]').forEach(function (el) {
      saida[el.getAttribute('data-calc-saida')] = el;
    });

    var valorEl = raiz.querySelector('.ex-calc-valor');
    var brl = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL', maximumFractionDigits: 0 });

    function valorDe(nome) {
      var campo = raiz.querySelector('[data-calc-campo="' + nome + '"]');
      return campo ? Number(campo.value) : 0;
    }

    function atualizar() {
      var orc = valorDe('orc');
      var valor = valorDe('valor');
      var pct = valorDe('pct');
      var mes = Math.round((orc * valor * pct) / 100);
      var esquecidos = Math.round((orc * pct) / 100);

      if (saida.orc) saida.orc.textContent = orc;
      if (saida.valor) saida.valor.textContent = brl.format(valor);
      if (saida.pct) saida.pct.textContent = pct + '%';
      if (saida.mes) saida.mes.textContent = brl.format(mes);
      if (saida.ano) saida.ano.textContent = brl.format(mes * 12);
      if (saida.qtd) saida.qtd.textContent = esquecidos;
    }

    contaAtualizar = atualizar;

    campos.forEach(function (campo) {
      campo.addEventListener('input', function () {
        atualizar();
        if (valorEl) {
          valorEl.classList.remove('ex-pulsa');
          void valorEl.offsetWidth;
          valorEl.classList.add('ex-pulsa');
        }
      });
    });

    atualizar();
  }

  function initRevelar() {
    var alvos = Array.prototype.slice.call(document.querySelectorAll('[data-animar]'));
    if (!alvos.length) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    if (!('IntersectionObserver' in window)) return;

    alvos.forEach(function (alvo) {
      var pai = alvo.parentElement;
      if (!pai) return;
      var irmaos = Array.prototype.slice.call(pai.children).filter(function (filho) {
        return filho.hasAttribute('data-animar');
      });
      var indice = irmaos.indexOf(alvo);
      if (indice > 0) alvo.style.transitionDelay = Math.min(indice, 5) * 70 + 'ms';
    });

    var observador = new IntersectionObserver(function (entradas) {
      entradas.forEach(function (entrada) {
        if (entrada.isIntersecting) {
          entrada.target.classList.add('ex-visivel');
          observador.unobserve(entrada.target);
        }
      });
    }, { rootMargin: '0px 0px -8% 0px', threshold: 0.08 });

    alvos.forEach(function (alvo) { observador.observe(alvo); });
  }

  function initTopo() {
    var topo = document.querySelector('.ex-topo');
    if (!topo) return;
    var progresso = topo.querySelector('.ex-progresso span');
    var aoRolar = function () {
      topo.classList.toggle('ex-rolado', window.scrollY > 8);
      if (progresso) {
        var alcance = document.documentElement.scrollHeight - window.innerHeight;
        var parte = alcance > 0 ? Math.min(Math.max(window.scrollY / alcance, 0), 1) : 0;
        progresso.style.transform = 'scaleX(' + parte.toFixed(4) + ')';
      }
    };
    window.addEventListener('scroll', aoRolar, { passive: true });
    window.addEventListener('resize', aoRolar, { passive: true });
    aoRolar();
  }

  function pronto() {
    initCarrossel();
    initAbas();
    initCalculadora();
    initRevelar();
    initTopo();
    initIdiomas();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', pronto);
  } else {
    pronto();
  }
})();
