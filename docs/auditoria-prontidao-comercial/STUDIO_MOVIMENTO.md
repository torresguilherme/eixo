# Rodada complementar — Studio Movimento

Persona simulada: Luísa Campos, administradora de um estúdio de serviços recorrentes, com familiaridade intermediária com agendas e planilhas. Acesso admin2 na empresa 2 do laboratório beta.25, build b0744f1. Chromium em 1440 px, locale pt-BR, fuso America/Sao_Paulo. Cliente e operação fictícios. Sem pagamento, e-mail, lembrete ou sincronização externa.

| Caminho na interface | Ação e resultado | Estado |
|---|---|---|
| Agenda → Eventos → Novo evento | Criei reunião de mobilidade em 07/01/2027 às 09h, duração 45 min, responsável Atendimento, local Sala Movimento 1. Lista exibiu Agendado e Não sincronizado. Alterei data para 09/01/2027 às 10h, duração 45 min e estado Cancelado. Recarga preservou data, duração, responsável e situação. | Aprovada no laboratório |
| Contatos → Adicionar contato | Cadastrei Lia Fictícia Movimento e encontrei o contato pelo nome no seletor de Consultas. O seletor exibe Nenhum resultado encontrado enquanto está vazio, mesmo após já existir contato. Digitar Lia trouxe a opção. | Aprovada com ressalva de descoberta |
| Consultas → Nova consulta | Agendei Lia para 07/01/2027 às 09h e profissional Atendimento. Remarquei para 08/01/2027 às 14h15, voltei a Editar e selecionei Cancelada em Situação. Recarga preservou estado, data, profissional e observações. | Aprovada no laboratório |
| Catálogo → Produtos → Novo produto | Cadastrei Pacote descritivo de 4 sessões — laboratório como Serviço, unidade pacote, preço R$ 320,00 e descrição. Tipo e preço persistiram. Busca global por pacote encontrou o serviço criado. O cadastro comercial funcionou como item avulso. O roteiro não vincula saldo de sessões nem cobrança ou matrícula. | Aprovada como item comercial |
| Busca global e formulários | Os termos matrícula e recorrência não apresentaram destino no menu rápido. O evento mostrou início, fim e lembrete por e-mail opcional. O formulário de consulta mostrou contato, data, situação, profissional e observações. Nessas telas não encontrei campo de preço, periodicidade, renovação, faturamento automático ou consumo de pacote. | Não descoberto na navegação exercitada |

**Conclusão da persona.** A empresa pode agendar e acompanhar sessões individuais e cadastrar serviços com preço. Uma série de sessões exigiria operação manual pelo caminho encontrado. Gestão dedicada de matrículas, consumo de pacote e renovação não ficou demonstrada. Não foram testados Google Agenda, lembretes enviados, cobrança recorrente e uso concorrente.

**Evidências aptas.** studio-agenda-sessao-criada.png, studio-agenda-cancelada-reload.png, studio-consulta-criada.png, studio-consulta-remarcada.png, studio-consulta-cancelada-reload.png, studio-catalogo-servico-preco.png, studio-busca-matricula.png e studio-busca-recorrencia.png.
