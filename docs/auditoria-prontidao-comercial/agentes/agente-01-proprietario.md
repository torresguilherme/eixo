# Proprietária de empresa — Lúcia Nascimento, Barbearia Horizonte

Identidade fictícia. Proprietária que também atende, com pouca experiência em CRM e uso principal pelo celular. Acesso anônimo ao site e à produção, com papel de administradora somente na conta fictícia de laboratório. Objetivo de entender a oferta e dar os primeiros passos sem orientação sobre a interface.

## Primeira experiência

Em Chromium/Playwright, 390 × 844 emulado, entendi que o EIXO concentra mensagens, vendas e Pix e que a licença é gratuita. A abertura usa um título abstrato, mas o subtítulo explica a proposta e identifica servidor próprio. O botão mais evidente me orientou ao GitHub. Li os requisitos de VPS no FAQ e voltei ao site, pois não encontrei uma demonstração ou solicitação de piloto para experimentar sem instalar. Via rodapé → Privacidade, encontrei a referência ao endereço da aplicação no texto. Nesse endereço encontrei login e recuperação, sem opção visível de criar conta. Cheguei à recuperação e voltei sem enviar o formulário.

O site indicava beta.21 para pilotos. A diferença para a estável 0.7.3 só apareceu no README. A FAQ explica que a adoção exige infraestrutura, com mínimo de 2 GB de memória, 1 vCPU e 2 GB de swap. O único convite para conversar com o projeto leva ao perfil LinkedIn do mantenedor. A política de privacidade, os termos e as regras de exclusão abriram. O texto de privacidade afirma criptografia de tokens de canal no banco hospedado, em divergência com o registro da publicação beta.25.

No laboratório, a empresa, credenciais e primeira conversa fictícias foram preparadas para a simulação. Fiz login, visualizei o histórico recente no Início e descobri o roteiro pelo botão Continuar configuração. O roteiro apresentava 4 de 14 etapas já atendidas pelo preparo, com instruções de Pix, canais, equipe, catálogo, CRM e outros módulos. Ele informa que nenhuma etapa é obrigatória e apresenta Pix como Essencial, sem contextualizar se a barbearia que recebe presencialmente deve começar por outro caminho. Uma chamada no Início descreve resposta de IA no WhatsApp 24h, enquanto a aplicação publicada mantém a IA desativada de acordo com seu registro operacional.

Uma sessão inicial do navegador foi interrompida. Uma nova tentativa retornou limite de tentativas no proxy compartilhado. Retomei em sessão isolada da mesma instância e preservei a sessão nas recargas. Essa observação estabelece que o aviso apareceu, e a amostra não estabelece a causa exata do contador nem sua equivalência com a configuração de produção.

| Tarefa | Resultado em 390 × 844 |
| --- | --- |
| Entrar e descobrir primeiro passo | Login feito com conta fictícia preparada. Início → Continuar configuração abriu o roteiro, com 4 de 14 etapas pré-atendidas. |
| Identificar versão do laboratório | Configurações → Conta apresentou v0.8.0-beta.25, build b0744f1. |
| Configurar empresa | Alterei o nome da conta fictícia, confirmei a interface em português brasileiro e conferi nome persistido após recarga. |
| Convidar colaborador | Após preenchimento com endereço inválido, o formulário desabilitou o botão sem mensagem sobre o e-mail. Com endereço fictício válido, a lista subiu de cinco para seis agentes e mostrou Verificação Pendente após recarga. Entrega e confirmação de e-mail não verificadas. |
| Configurar canal | Criei uma caixa Site com domínio fictício. Na etapa Agentes, a lista aberta cobriu o botão Adicionar agentes depois de selecionar Admin. Foi preciso tocar fora da lista para liberar o botão. A tela confirmou a criação e o canal apareceu após recarga. O widget não foi instalado em site externo. |
| Cadastrar um serviço | Catálogo → Novo produto → tipo Serviço. Erros para nome e unidade vazios explicaram o que corrigir. O estoque continuou marcado por padrão mesmo após a seleção de Serviço. Desmarquei e inseri R$ 75,00, com unidade sessão. O valor e o estoque não controlado persistiram. |
| Criar um contato | Contatos → Adicionar contato chamou o novo formulário de Alterar detalhes do contato. Cadastrei a cliente fictícia e confirmei sua presença após recarga. |
| Criar uma negociação | Início → Criar negociação abriu o funil sem formulário, exigindo Adicionar negociação. Selecionei a cliente recém-cadastrada e gravei R$ 150,00. O funil exibiu um negócio aberto de R$ 150,00 com o contato associado após recarga. |
| Encontrar ajuda | O roteiro explicou configuração em termos compreensíveis. O menu Central de Ajuda abriu a gestão de portal para clientes, sem orientação para a dúvida do operador. |
| Criar conta e confirmar titular | Cadastro público indisponível como ação visível no login. A conta de laboratório já estava preparada. Não fiz cadastro ou recuperação com envio em produção. |

## Parecer

1. Consegui entender a oferta e, com acesso pré-fornecido ao laboratório, configurei o perfil, convidei uma colaboradora, criei um canal, cadastrei um serviço, um contato e uma negociação vinculada.
2. A apresentação visual e os primeiros passos foram compreensíveis. O caminho público exige que eu deduza como obter acesso. A navegação no celular funcionou e acumulou pequenos desvios na criação de canal, serviços e oportunidades.
3. Hesitei entre instalar, procurar demonstração ou criar conta. Também hesitei sobre por que iniciar por Pix em um negócio que recebe presencialmente.
4. A caixa de entrada com histórico e a lista de primeiros passos foram as partes mais úteis do que vi.
5. Como visitante, faltou um caminho de teste ou solicitação de acesso. No laboratório, o menu sobreposto atrasou a conclusão da caixa de entrada e faltou ajuda contextual para o operador.
6. Eu avaliaria com dados fictícios em uma demonstração guiada. Ainda não adotaria como rotina da barbearia.
7. Recomendaria conhecer a proposta se a empresa já tiver apoio técnico para operar o servidor. Para uma empresa que depende do celular e precisa começar sozinha, aguardaria.
8. Disponibilizar um percurso explícito para o modo de adoção pretendido, publicar os requisitos e limites junto ao convite e confirmar que o roteiro chega à primeira conversa e à primeira venda em condições realistas.

Fontes públicas: [site institucional](https://eixocrm.cv/), [política de privacidade](https://eixocrm.cv/privacidade/), [documentação pública](https://github.com/torresguilherme/eixo), [registro da beta.25](https://github.com/torresguilherme/eixo/pull/70).
