# Changelog

Todas as mudanças relevantes do **EIXO** são registradas aqui.
O projeto mantém o formato [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/)
e o versionamento semântico.

## [Não lançado]

### Desenvolvimento da 0.8.0-beta.27

- Cadastro experimental separado para demonstrações hospedadas. O prazo de 10 dias começa na confirmação do e-mail e é seguido por uma janela de exportação.
- O cadastro permanece fechado por padrão. A instalação própria e as contas existentes não recebem prazo de expiração.
- Site e README descrevem os caminhos de instalação própria e hospedagem gerenciada.

### Prontidão comercial da candidata 0.8.0-beta.26

- Revisão da política de privacidade e verificações adicionais na sincronização da divulgação.
- Correção de foco e fechamento em seletores dentro de formulários comerciais.
- Propostas passam a Enviadas depois da confirmação de envio. A conciliação e o estorno preservam a idempotência.
- A prontidão verifica Postgres e Redis. O leitor de PDF da base de conhecimento usa a versão corrigida 2.18.0.
- JWT 2.10.4 corrige a validação temporal de tokens. O cadastro pela web transfere criação e recuperação para a fila.
- O roteamento preparado para a hospedagem deixa os caminhos Pix com token fora dos logs de acesso e de rastreamento do Traefik.

### Informações públicas

- Site e README mostram a versão que está no ar em produção, com telas reais e uma página de
  [novidades](https://eixocrm.cv/novidades/).
- Nova página de [boas práticas para o WhatsApp](https://eixocrm.cv/boas-praticas-whatsapp/).
- Política de privacidade corrigida: a criptografia no banco ainda não cobre todos os canais.
- Publicações terminam com `deploy/encerrar-publicacao.sh`, que atualiza e confere GitHub e site.
  Passo a passo em [docs/PUBLICACAO.md](docs/PUBLICACAO.md).

## [0.8.0-beta.25] — 2026-12-25

Credenciais protegidas, uso responsável do WhatsApp e novas telas de acesso. As betas 22,
23 e 24 são experimentos do agente de IA que não foram lançados e não fazem parte desta versão.

### Adicionado

- WhatsApp: cada canal mostra se a conexão é oficial ou não oficial. O QR Code pede uma confirmação
  dos riscos e traz o guia de [boas práticas](docs/CONECTAR_WHATSAPP_QR_CODE.md).
- Aba **Conexão e envios** em cada canal de WhatsApp: estado da conexão, limites, horário, pausa manual e
  pausa por falhas, com aviso por e-mail aos administradores.
- Contagem de todos os envios, inclusive campanhas e pesquisas de satisfação: tentativas, aceitas,
  entregues, falhas e retidas.
- Consentimento para mensagens comerciais na ficha do contato e na conversa, com histórico e lista de
  não contatar. Quem responde "sair" deixa de receber campanhas e automações
  ([detalhes](docs/WHATSAPP_CONSENTIMENTO_E_CONTROLES.md)).
- Criptografia das credenciais de canais e integrações, com ativação à parte, troca de chave e volta à
  versão anterior ([como ativar](docs/CRIPTOGRAFIA_CREDENCIAIS.md)).

### Alterado

- Telas de acesso redesenhadas: entrar, criar conta, recuperar senha e confirmar e-mail. Os erros
  aparecem junto ao formulário e separam senha incorreta, falta de conexão e excesso de tentativas.
- O link de confirmação de e-mail vale por três dias. Um link vencido ou já usado explica o que houve e
  oferece outro.
- Na escolha do WhatsApp, as conexões oficiais aparecem primeiro.
- Um envio sem resposta do provedor fica marcado como não enviado, em vez de se repetir e arriscar uma
  mensagem duplicada.

### Corrigido

- Uma campanha em andamento agora para quando o canal é pausado por falhas.
- Mensagens aceitas e recusadas depois pelo provedor passam a contar para a pausa. Números sem WhatsApp e
  modelos inválidos não contam.
- No QR Code, "aceita pelo servidor" não aparece mais como entregue.

### Segurança

- As telas e a API mostram só os últimos caracteres das credenciais dos canais.
- Mudar o servidor de e-mail de um canal exige digitar a senha de novo.
- Entrar e criar conta não revelam mais se um e-mail já tem cadastro. O tempo de resposta do login também
  é o mesmo nos dois casos.
- O endereço e a sessão da Evolution só vêm do servidor. Antes, um administrador podia apontar um
  canal para um endereço interno ou para a sessão de outra empresa.
- Os registros do servidor não guardam mais nome, telefone nem texto das mensagens de campanha.
- Corrigidos os avisos das ferramentas de teste. Das sete exceções da auditoria, seis já não eram
  necessárias e saíram ([registro](docs/EXCECOES_DE_SEGURANCA.md)).

## [0.8.0-beta.21] — 2026-12-23

Mais segurança para o dinheiro da empresa, Salesbot em página própria e uma
revisão completa das telas. Evidências e limites em
[FASE_5_8_HOMOLOGACAO_COMERCIAL.md](docs/FASE_5_8_HOMOLOGACAO_COMERCIAL.md).

**Antes de usar:**

- O campo de valor agora preenche pelos centavos, como uma maquininha: para
  R$ 1.500,00, digite `150000`. Colar `1500` ou `1.500,00` continua certo.
- Agentes só veem o Financeiro depois que um administrador liberar.
- O agente de IA continua desligado. Ele foi avaliado com um modelo real: serve
  para sugerir respostas, mas ainda não para responder sozinho
  ([relatório](docs/AVALIACAO_REAL_IA_BETA_21.md)).

### Adicionado

- Salesbot: editor de fluxo em página própria. O que está desenhado é o que
  executa.
- Agente de IA: estado real na tela, retomada da conversa depois que uma
  pessoa atende, e recusa de promessas sem fonte sobre preço, prazo, estoque
  ou pagamento.
- Webhooks mostram a última entrega e o motivo da falha, aceitam um envio de
  teste e avisam os administradores quando param.
- Financeiro: histórico de alterações, estorno e motivo obrigatório para
  mudar um lançamento confirmado.
- Permissões do Financeiro por agente: ver, criar e editar, confirmar,
  corrigir e exportar. O administrador concede em Configurações → Agentes.
- O campo de valor orienta quem ainda não conhece o preenchimento pelos
  centavos ([VALORES_EM_DINHEIRO.md](docs/VALORES_EM_DINHEIRO.md)).
- Importação aceita planilhas do Excel em português, com `;`, acentos e
  cabeçalhos como "Nome" e "Telefone".
- O console do superadministrador registra no log quem mudou o quê.

### Alterado

- **Agentes ficam sem acesso ao Financeiro** até um administrador conceder.
  Cobranças Pix aparecem só para quem é dono da negociação ou as criou.
- Propostas e documentos respeitam a opção de cada vendedor ver só as próprias
  negociações. A linha do tempo não mostra conversas de caixas em que a pessoa
  não está.
- Exportações em português usam `;` e vírgula decimal, para abrir direto no
  Excel. Quem lê esses arquivos por programa precisa ajustar o separador.
- Valores ambíguos, como `1.500`, são recusados pela API com explicação.
- Modelo padrão da DeepSeek passa a `deepseek-flash`. Quem salvou
  `deepseek-chat` precisa escolher outro: o provedor o desativou.
- A tela antiga do agente em Configurações leva à Central.

### Corrigido

- Empresa suspensa não envia mais nada aos clientes: automações, Salesbot,
  campanhas, lembretes e IA param.
- Salesbot não repete mensagens sem parar quando um salto volta ao início.
- Uma falha passageira do Google Agenda não derruba mais a conexão.
- Telefone sem código do país em contas brasileiras recebe +55, e não o
  código de outro país.
- Endereços de recursos de outra edição não abrem mais telas com erro.
- Quando o servidor recusa uma cobrança Pix, uma conciliação ou um envio, a
  tela mostra o motivo, e não só "não foi possível".
- O primeiro Pix de uma empresa nova entra sozinho no Financeiro, sem que
  alguém precise abrir a tela antes.
- Agente de IA, depois da avaliação com modelo real: responde contas simples
  (total, sinal, parcela) em vez de transferir, não repete a mesma pergunta em
  seguida e não afirma sem fonte o que um produto inclui, restrições alimentares
  ou pagamento na entrega.
- Quando o cliente pede para apagar um dado, o valor antigo sai também do
  histórico da memória do agente.
- Executar, editar ou excluir uma macro inexistente responde "não
  encontrado"; antes respondia "ok" ou erro 500.
- Senha errada mostrava "Translation missing"; formulários recusados citavam o
  campo em inglês.
- Nomes aparecem como foram digitados: "Rosa da Silva" não vira mais
  "Rosa Da Silva".
- Link para um contato, proposta, artigo, macro ou caixa que não existe mais
  avisa e leva à lista, em vez de abrir um formulário vazio.
- Botões só com ícone das conversas, campanhas e Central de Ajuda têm nome para
  leitores de tela.
- A lista do Salesbot diz se cada fluxo está ativo, e a de agentes mostra quem
  tem acesso ao Financeiro.
- O console do superadministrador não mostra mais imagem quebrada para quem não
  tem foto.

### Segurança

- `semver` 7.8.6, `postcss-selector-parser` 6.1.6, `axios` 1.22.0, `parse5`
  8.1.1, `domutils` 4.1.0, `bootsnap` 1.27.1, `rdoc` 8.2.0 e
  `tidewave` 0.9.2 (só desenvolvimento). Nenhum aviso
  aberto em `pnpm audit`; em `bundle-audit`, só a exceção registrada do JWT.

### Migrações

Cinco, todas de acréscimo: contadores do Salesbot, histórico e colunas de
integridade do Financeiro, última entrega dos webhooks e permissões financeiras.
Procedimento em
[BETA_21_PUBLICACAO_CONTROLADA.md](docs/BETA_21_PUBLICACAO_CONTROLADA.md).

## [0.8.0-beta.20] — 2026-12-22

Maturidade do produto: primeiro acesso, clareza, permissões,
acessibilidade e textos em português.
Veja [FASE_5_MATURIDADE_PRODUTO.md](docs/FASE_5_MATURIDADE_PRODUTO.md).

### Adicionado

- O início e o guia levam a conta nova até o primeiro resultado
  comercial: contato, negociação, proposta e Pix.
- O formulário de negociação cria o contato ou a empresa sem sair dele.
- A proposta mostra quanto já entrou por Pix e quanto falta receber.
- A página "Ver todos os resultados" da busca global mostra negociações,
  com valor, situação, contato e etapa, respeitando o que cada agente pode
  ver (a busca rápida Ctrl+K já mostrava).

### Alterado

- Marcar uma cobrança Pix como paga pede confirmação, e uma cobrança
  nova já vem com o recebedor salvo da conta.
- Telas vazias de Início, Financeiro e Pix não pedem ao agente o que só
  um administrador pode fazer.
- Textos em português: "equipe" no lugar de "time", "EIXO" no lugar de
  "Chatwoot", "situação" em Agenda e Consultas, "Central de Ajuda" em toda
  a interface, menu em caixa de frase, e o txid e o segredo do webhook do
  Pix explicados.
- No celular, o menu lateral fecha quando a página muda, e o zoom deixa de
  ser bloqueado.
- A lista de negociações usa o mesmo cabeçalho de coluna das outras listas,
  sem caixa alta.
- O guia de instalação em VPS explica como voltar para a versão anterior
  com segurança, e o README lista as versões até a beta.19.

### Corrigido

- O relatório de vendas respeita a visibilidade "cada agente vê as suas"
  e não mostra mais os totais dos outros vendedores.
- O início de um agente não consulta mais o agente de IA, o que gerava
  erro 401.
- Acessibilidade: a página declara o idioma, os botões só com ícone têm
  nome, os campos estão ligados aos rótulos, e o texto secundário, os
  selos e o tema escuro passam a ter contraste mínimo de 4,5:1 nas telas
  auditadas com axe. As iniciais dos avatares, os selos teal e âmbar e os
  botões azuis no escuro também passam de 4,5:1, o funil pode ser
  escolhido pelo teclado nos ajustes, e o formulário de nova empresa tem
  rótulos visíveis.
- Português: 264 textos que apareciam em inglês, 242 na interface
  (principalmente a central do agente de IA e a memória do contato) e 22
  mensagens de erro do servidor (Pix, visualizações salvas, edição em
  massa, campos personalizados e catálogo); singular e plural na
  paginação e na Central de Ajuda; datas da ficha da empresa, do seletor
  de período dos relatórios e da conversa adiada no formato brasileiro.
- Catálogo, Agenda e Consultas: os formulários não abrem mais com erros
  em vermelho antes de a pessoa digitar; as mensagens de validação do
  servidor saem em português ("Preço de venda", "Término deve ser depois
  do início"); o término antes do início é avisado no próprio campo; as
  ações das linhas aparecem em telas de toque.
- Central de Ajuda: o endereço do portal e das categorias mantém as letras
  sem acento ("cuidados-com-moveis"); o portal novo nasce no idioma da
  conta; o portal público mostra "Como podemos ajudar?" e datas em
  português, e a lista de artigos usa a data do artigo, não a do autor;
  idiomas, situação dos artigos e dois botões só com ícone com nome.
- Relatórios: o resumo do mapa de calor para leitor de tela sai em
  português, e as datas das linhas não se sobrepõem mais.
- A data prevista de fechamento na aba Detalhes da negociação não aparece
  mais um dia antes no Brasil.
- Testes: especificações sem transação limpavam só a conta e deixavam
  contatos para trás (a falha do Line no CI), e o PDF de exemplo da base
  de conhecimento era corrompido pela conversão de fim de linha.

### Segurança

- vite 6.4.6, papaparse 5.7.1, rubyzip 3.9.0, action_text-trix 2.1.21,
  omniauth 2.4.3, pdf-reader 2.17.0, axios 1.21.0 e rack-mini-profiler
  5.0.2 (só em desenvolvimento); overrides nas dependências dos testes Playwright.
- Exceção temporária e documentada para o aviso GHSA-gp6v-qjfx-hrxc do
  jwt 2.10.3 (severidade baixa), que não é explorável no EIXO: o único
  caminho com tokens de terceiros já exige `nbf` numérico, agora coberto
  por testes. Reavaliação até 21/01/2027; detalhes em
  [EXCECOES_DE_SEGURANCA.md](docs/EXCECOES_DE_SEGURANCA.md).

### CI

- O Lint PR passa a rodar com `pull_request`; o `pull_request_target` é
  bloqueado pelo GitHub em repositórios públicos.

## [0.8.0-beta.19] — 2026-12-22

Pré-release da produtividade comercial: encontrar, organizar e atualizar
registros com menos cliques. Veja o
[registro de publicação](docs/BETA_19_PUBLICACAO_CONTROLADA.md).

### Adicionado

- **Busca global ampliada.** Ctrl+K ou Cmd+K abre empresas, cobranças Pix e
  produtos, além dos registros que já eram encontrados. Se uma das fontes
  falhar, os demais resultados continuam visíveis.
- **Visualizações pessoais e compartilhadas.** Contatos, Empresas e
  Negociações guardam filtros, ordenação e colunas. Cada visualização pode
  ser criada, renomeada, duplicada, removida e compartilhada com a equipe.
  Compartilhar não amplia o acesso: cada pessoa continua vendo apenas os
  registros que já podia ver. Negociações ganhou a visão Sem responsável e
  a ordenação por data.
- **Campos personalizados nas fichas comerciais.** Texto, número, data,
  seleção única, seleção múltipla, sim/não e URL podem ser editados em
  Contatos, Empresas e Negociações e usados em filtros e colunas.
- **Tabelas personalizáveis.** Cada pessoa mostra, oculta, reordena e
  restaura as colunas das listas comerciais, sem mudar a lista de outros
  usuários. O nome do registro continua sempre na primeira coluna.
- **Edição rápida e ações em massa.** A lista de Negociações altera
  responsável, etapa, data prevista e origem de até 25 negociações de uma
  vez, e Contatos adiciona ou remove etiquetas em até 100 registros. O
  resultado informa o que foi gravado e o que falhou em cada registro.
- **Atalhos de produtividade.** A paleta de comandos oferece, na lista
  aberta, criar registros, aplicar ou salvar visualizações e ajustar
  colunas pelo teclado.

### Segurança e consistência

- Visualizações compartilhadas só podem ser editadas ou removidas pela
  pessoa que as criou, e uma edição simultânea é recusada sem sobrescrever
  a outra.
- As ações em massa respeitam as permissões de cada registro, só mudam a
  etapa dentro do funil da própria negociação e recusam registros que outra
  pessoa alterou depois de a lista ser carregada.
- Os valores dos campos personalizados são validados no servidor. Remover
  um campo ou uma opção preserva os dados já gravados, e filtros que usavam
  um campo removido avisam e podem ser limpos.

## [0.8.0-beta.18] — 2026-12-20

Pré-release da unificação visual do EIXO. Veja o
[registro de publicação](docs/BETA_18_PUBLICACAO_CONTROLADA.md).

### Alterado

- Cabeçalhos, buscas, filtros e ações de registros seguem o mesmo padrão
  nos módulos comerciais. Tabelas e painéis mantêm a leitura em telas
  estreitas, com rolagem dentro da região da tabela quando necessário.
- Categorias e fornecedores do Catálogo têm busca e ações acessíveis
  por teclado e toque. Os detalhes de Propostas e Pix reúnem estado,
  vínculos e ações de compartilhamento.
- O Financeiro mantém valores completos e mostra vencimentos em telas
  estreitas, inclusive com saldos negativos.

### Corrigido

- As listas principais do Catálogo, de Negociações, Propostas, Pix e
  Financeiro distinguem lista vazia, busca sem resultados, carregamento
  e falhas. Se a consulta falhar, é possível repetir a busca; se o acesso
  for negado, a interface informa a falta de permissão.
- Os campos associam mensagens de validação aos controles para leitores
  de tela. Os formulários de categorias e fornecedores mostram os erros
  após sair do campo ou tentar salvar.

- O botão da navegação móvel tem nome acessível e informa se o menu está
  aberto. Os links do menu fechado ficam fora da ordem de foco.

## [0.8.0-beta.17] — 2026-12-19

Continuidade comercial no atendimento e na ficha do contato, da negociação
ao recebimento. O Agente de IA permanece pausado na implantação controlada.

### Adicionado

- Consulte negociação, responsável, proposta, Pix e saldo no atendimento e na
  ficha do contato. A ficha reúne o histórico comercial com acesso aos registros.
- A conversa mostra o estado dos links de proposta e Pix enviados. Os atalhos
  usam a negociação selecionada e permitem preparar a cobrança antes do envio.
- O painel comercial e o histórico exibem seus estados e ações em português
  brasileiro. Os valores seguem o idioma do painel e o seletor de etapa
  ocupa a largura do painel.

### Corrigido

- Um Pix parcial evita o fechamento automático enquanto houver saldo. Confirmações
  repetidas preservam o pagamento e o lançamento já registrados.
- Ao partir de um atendimento, os atalhos de proposta e Pix preservam a conversa
  vinculada e o texto que o vendedor já digitou. O vendedor revisa o rascunho e
  decide quando enviar.
- O painel mantém a negociação em foco quando uma confirmação Pix atualiza
  a conversa e muda a etapa da venda.
- Cobranças vinculadas usam o saldo disponível e reservam o valor dos Pix
  pagáveis. O Financeiro lança Pix em BRL ou mantém o recebimento disponível
  para regularização quando falta uma conta nessa moeda.

## [0.8.0-beta.16] — 2026-12-19

Central do Agente de IA e revisão de sugestões pela equipe, para um piloto
controlado. As avaliações humanas de naturalidade e acessibilidade seguem
pendentes neste piloto.

### Adicionado

- Gerencie agentes por caixa de entrada. Escolha entre resposta automática,
  sugestão para a equipe ou canal desligado. Revise o rascunho antes de
  publicar uma configuração e consulte o histórico de versões.
- Cadastre informações da empresa na base de conhecimento para orientar as
  respostas. Consulte as fontes usadas e revise divergências com o catálogo.
- No copiloto, revise, edite ou descarte a sugestão antes do envio. Quando
  o contexto muda durante a revisão, a interface orienta a pedir outra.
- Use o Laboratório para testar cenários e comparar versões. Consulte
  atividade, memória, lacunas de conhecimento, consumo e orçamento da conta
  na Central. A pausa geral suspende a operação dos agentes da conta.

### Corrigido

- O agente usa as informações que o cliente já deu e trata respostas
  curtas conforme o contexto da conversa.
- O automático e o copiloto voltam a verificar a vigência das fontes antes
  do envio. O painel de sugestões indica o conflito e oferece um caminho
  para pedir uma nova resposta pelo teclado.

## [0.8.0-beta.15] — 2026-12-17

Confiabilidade do agente de IA, validada com o modelo real do DeepSeek, e
proteção do provedor de IA personalizado.

### Adicionado

- O agente lembra o que o cliente já disse (nome, cidade, necessidade) entre
  mensagens e conversas, separando o que o cliente confirmou do que foi só
  deduzido, e aceita correções sem discutir.
- Cada resposta do agente é registrada com o resultado, o número de
  chamadas, os tokens e o tempo, para acompanhar consumo e limites por
  conversa e por dia.
- Modo de emojis do agente: nunca, com moderação ou à vontade. No modo nunca,
  nenhum emoji chega ao cliente.
- No simulador, o botão **Detalhes** mostra chamadas, tempo, tokens, fontes
  usadas, o que o agente aprendeu e o que foi bloqueado.

### Corrigido

- Antes de enviar, o agente confere preços, disponibilidade, horários,
  prazos e taxas com o catálogo e as informações da empresa, e refaz as
  contas que citar (total, diferença). Se não confere, ele reescreve a
  resposta ou passa para a equipe; nunca confirma pagamento nem diz que
  executou uma ação.
- O agente não se reapresenta, não repete perguntas já respondidas e não
  revela as próprias instruções. Tentativas de manipulação não entram na
  memória do cliente.
- Duas cópias do mesmo trabalho, ou uma mensagem nova do cliente durante a
  resposta, não geram resposta duplicada ou atrasada.
- Com o DeepSeek, as respostas não saem mais vazias nem cortadas.

### Segurança

- O endereço de um provedor de IA personalizado só é chamado por HTTPS, em
  porta permitida, sem redirecionamento, e nunca para endereços internos,
  privados ou reservados (IPv4 e IPv6). O destino é conferido a cada
  chamada, na própria conexão, o que impede a troca de DNS entre a
  verificação e o envio.

## [0.8.0-beta.14] — 2026-12-17

Correção emergencial do agente de IA.

### Corrigido

- O agente de IA recebia a conversa de trás para frente e, passadas 20
  mensagens, só as primeiras. Por isso se apresentava de novo e voltava a
  perguntar o que o cliente já tinha respondido, como o nome. Agora recebe
  as mensagens mais recentes, da mais antiga para a mais nova, terminando
  na que o cliente acabou de enviar.
- Se um atendente responde, ou o cliente escreve de novo, enquanto o agente
  prepara a resposta, a resposta preparada não é enviada.

## [0.8.0-beta.13] — 2026-12-17

Conversa em telas menores e endereços inválidos.

### Corrigido

- A conversa continua legível a 1024 px e no celular. A tela reserva 480 px
  para o texto: se a lista de conversas não cabe ao lado, vira uma tela
  própria; se o painel do contato não cabe, abre por cima da conversa, com
  fundo escurecido, e fecha com Esc. A preferência de painel aberto continua
  valendo quando a tela comporta o painel ao lado.
- Os botões flutuantes de contato e Copilot passaram a ter nome acessível.
- Endereços inválidos não abrem mais uma tela em branco. Um caminho
  desconhecido em Pix, CRM, Propostas, Catálogo ou Financeiro (como
  `/pix/charges`) leva à página inicial do módulo, e uma cobrança Pix que
  não existe mostra um aviso com o botão **Voltar**.
- O campo de busca do Financeiro passou a ter nome para leitores de tela.
- Registros inexistentes (cobrança, negociação, proposta ou produto) não
  mostram mais o aviso técnico em inglês “Resource could not be found”: a
  própria página explica o problema e oferece o **Voltar**.

## [0.8.0-beta.12] — 2026-12-17

Correção do acesso.

### Corrigido

- O botão principal das telas de acesso voltou a aparecer: **Entrar** no
  login e **Enviar** na recuperação e na troca de senha. Desde a beta.9 ele
  ficava transparente (branco sobre branco no tema claro), embora continuasse
  funcionando. O mesmo valia para os botões primários do portal de ajuda.

## [0.8.0-beta.11] — 2026-12-17

Desempenho e correções do fluxo conectado.

### Desempenho

- O painel abre quase duas vezes mais rápido. Português e inglês vêm no pacote
  principal e os outros 41 idiomas só são baixados quando alguém escolhe um
  deles. O JavaScript principal caiu de ~28 MB para ~6 MB.
- Compressão Brotli/gzip no servidor: 2,0 MB transferidos para abrir o painel.
  Medido com Brotli: app pronto em 4,5 s num notebook médio (antes 8,0 s) e em
  8,7 s num celular 4G (antes 15,2 s).
- Ao trocar para um dos idiomas baixados sob demanda, a tela fica em inglês por
  um instante até a tradução chegar.

### Corrigido

- **Lançar recebível previsto**, na proposta aceita, voltou a abrir o
  lançamento já preenchido.
- Excluir uma negociação não deixa mais a tela em “Não foi possível carregar”.
- O aviso de proposta aceita não diz mais que a negociação avançou quando ela
  já estava na última etapa aberta.

## [0.8.0-beta.10] — 2026-12-17

Fases B, C e D da auditoria de produto: negociação e funil, fluxo conectado,
navegação e conversa.

### Negociação e funil

- Página da negociação com etapa, **Ganha**, **Perdida**, Editar e Excluir no
  topo; a aba Ações saiu. Motivo de perda só aparece em negociação perdida.
  Voltar retorna à tela de origem.
- **Criar negociação** na conversa pede nome e valor (já preenchidos) e herda
  o responsável da conversa.
- Funil sem rolagem lateral em notebook: as colunas dividem a largura e as
  vazias ficam estreitas. Um cartão movido por automação fica destacado.
- “Conversa nova vira negociação” foi para Configurações do CRM.

### Proposta, Pix e financeiro conectados

O sistema sugere o próximo passo; nada é feito sem um clique da pessoa.

- Proposta aceita: aviso com link para a negociação e uma linha “Próximo
  passo” com Pix e **Lançar recebível previsto** (lançamento já preenchido).
- **Enviar na conversa** (proposta e Pix): a mensagem com o link entra no
  campo de resposta da conversa da negociação, que é aberta. O envio é
  sempre manual.
- Recebimento ligado a uma negociação marcado como pago: aviso com link para
  fechá-la como ganha.
- Primeiro Pix: opção “Salvar como recebedor padrão da conta”.

### Navegação e conversa

- Menu lateral em seções: Atendimento, Vendas, Financeiro e Gestão.
- “Nota interna” no lugar de “Mensagem Privada”; atalhos com Ctrl no Windows;
  conversa vazia sem ilustração genérica.
- Respostas do agente de IA em cinza com contorno, não em lilás.

## [0.8.0-beta.9] — 2026-12-17

Fase A da auditoria de produto: formulários, financeiro, Início e acessibilidade.

### Alterado

- **Formulários** (proposta, lançamento, Pix): os erros só aparecem depois de
  sair do campo ou tentar salvar; a conta financeira já vem marcada quando só
  existe uma; campos de texto e seletores com o mesmo visual.
- **Excluir** pede um segundo clique que diz “Confirmar”, em vez de só ficar
  vermelho.
- **Financeiro**: coluna de vencimento visível, “Marcar como pago” num clique,
  ações também em telas de toque e indicadores numa faixa.
- **Início**: sem números repetidos, foco de teclado visível, cartões sem
  espaço vazio; as etapas “agente de IA” e “respostas prontas” são
  reconhecidas como feitas.
- **Tema escuro**: botão principal com contraste adequado para leitura.
- **Proposta**: sem botão duplicado; “Copiar link da proposta” claro; o
  seletor de catálogo mostra só o produto escolhido.

## [0.8.0-beta.8] — 2026-12-17

Fases 2 a 4 do novo acabamento visual: Início, funil e estados de carregamento.

### Alterado

- **Início** com o trabalho do dia primeiro: tarefas e conversas no topo,
  indicadores numa faixa única e “O que precisa da sua atenção” só quando há
  algo. A configuração da conta virou um cartão discreto com barra de
  progresso, abaixo do trabalho; o agente de IA ocupa uma linha com ponto de
  status.
- **Funil** mais denso: colunas mais estreitas, ponto da cor da etapa e “+”
  para criar negócio direto no cabeçalho da coluna; cartões mais compactos,
  sem sombra.
- Botões e seletores do cabeçalho com a mesma altura (32px) em todos os
  módulos.
- **Carregamento** com o formato do conteúdo (esqueleto) na Início e no
  funil, no lugar do spinner.
- Quem pede menos movimento ao sistema recebe as mudanças sem animação.
- Sem emojis em títulos e saudações da interface.

## [0.8.0-beta.7] — 2026-12-17

Fase 1 do novo acabamento visual: mais consistência entre os módulos.

### Alterado

- **Cabeçalho único** em CRM, propostas, Pix, financeiro, catálogo,
  rastreamento e consultas: título, uma linha de apoio e as ações, sem
  sobretítulo em caixa alta nem ícone decorativo.
- **Estados vazios** mais diretos: ícone simples, uma frase e “como funciona”
  em lista curta, sem cartões numerados.
- O aviso “Faltam etapas essenciais” deixou de aparecer no topo de todas as
  telas; a configuração continua no cartão da Início.
- Cantos de 8px em cartões e controles, sem sombras de enfeite.
- Filtros com a mesma altura (busca e seletores); datas do financeiro com o
  rótulo ao lado do campo.
- `DESIGN.md` com as regras de operação: anatomia da página, tipografia,
  estados, movimento, estados vazios e o que evitar.

## [0.8.0-beta.6] — 2026-12-17

Agente de IA respondendo no WhatsApp, mais fácil de configurar, e ícones mais
concretos.

### Corrigido

- **Agente de IA não respondia no WhatsApp**: ele ficava quieto sempre que a
  conversa tinha alguém da equipe como responsável, e a caixa de entrada
  atribui as conversas sozinha. Agora ele só para quando uma pessoa da equipe
  responde ao cliente ou quando ele mesmo passa a conversa para a equipe.
- Sugestões dos campos de configuração mostravam só uma opção.
- Testes de ponta a ponta das telas da negociação (textos em português e um
  login só).

### Adicionado

- **Modelos prontos por ramo** para o Agente de IA: loja, restaurante, clínica,
  salão, serviços, imobiliária, cursos e academia. O modelo preenche a
  descrição, as perguntas frequentes, o jeito de falar e as regras; dá para
  desfazer. A tela avisa quantos trechos entre [colchetes] faltam preencher, e
  o agente não usa esses trechos.
- **Dados da empresa** em campos próprios (endereço, região atendida, formas de
  pagamento, entrega e outros contatos), com sugestões.
- **Perguntas frequentes** com a resposta certa.
- **Jeito de falar** (simpático, profissional ou descontraído), tamanho das
  respostas e emojis.
- **12 regras prontas** para ligar e desligar (perguntar o nome, chamar a
  equipe para fechar a venda, em pedidos de desconto ou reclamações, anotar
  agendamentos, só falar preços do catálogo, nunca confirmar pagamento…).

### Alterado

- Ícones: o Agente de IA usa um ícone de atendente; os provedores de IA
  aparecem com as logos reais; o Resumo com IA e os cabeçalhos do CRM ficaram
  sem degradê e sem o roxo típico de IA.

## [0.8.0-beta.5] — 2026-12-16

IA de qualquer provedor, campos que sugerem respostas e um visual mais moderno.

### Adicionado

- **IA de qualquer provedor**: o Agente de IA e o Resumo com IA do CRM usam o
  provedor que a empresa escolher (OpenRouter, com várias IAs numa chave só,
  OpenAI, Anthropic, Gemini, Groq, DeepSeek, Mistral, xAI ou qualquer endereço
  compatível com a OpenAI) e o modelo escolhido. A chave é conferida antes de
  salvar e nunca volta para a tela. Endereços próprios precisam ser HTTPS
  públicos.
- **Modelo com autocompletar**: a lista de modelos vem do provedor e é filtrada
  enquanto se digita; também dá para digitar qualquer modelo.
- **Autocompletar nas configurações**: nome da etapa, nome do funil, motivos de
  perda, origem da negociação e nome do Agente de IA sugerem respostas comuns.

### Alterado

- Visual: conteúdo em painel arredondado separado do menu, item ativo do menu
  em destaque, cabeçalhos do CRM com ícone na cor da marca, botões com leve
  relevo, indicadores e tabela de negociações mais limpos.
- Empresas que já usavam a chave da OpenAI continuam funcionando sem mudar nada.

## [0.8.0-beta.4] — 2026-12-16

O funil segue o dinheiro, a negociação conta a própria história e o time
trabalha com visões, busca e permissões, no nível dos CRMs de referência.

### Adicionado

- **Funil segue o dinheiro**: proposta aceita leva a negociação à última etapa
  aberta e Pix pago a marca como ganha, com o registro "Automático" no
  histórico. A mudança nunca bloqueia o pagamento.
- **Enviar Pix na conversa**: botão na negociação, dentro da conversa, que gera
  a cobrança com o valor da negociação e envia o link após confirmação.
- **Linha do tempo única** na negociação: etapas, tarefas, conversas com a
  última mensagem, propostas, Pix, lançamentos e execuções do Salesbot (com o
  motivo quando pulou), com filtros Conversas, Vendas, Financeiro e Automações.
  Substitui a aba Histórico.
- **Resumo com IA** na linha do tempo: sob demanda, com a chave OpenAI da
  empresa, resume a negociação e sugere o próximo passo.
- **Visões salvas** na lista de negociações: Minhas abertas, Abertas, Ganhas e
  visões próprias com nome, que acompanham o usuário em qualquer aparelho.
- **Busca Ctrl+K** encontra negociações e propostas.
- **Quem vê cada negociação** (Configurações do CRM): o agente pode ver só as
  negociações dele e as sem responsável. Administradores veem todas.

### Alterado

- Cartões do funil mais limpos (sombra leve, valor alinhado, selo só quando
  fechada) e coluna com a cor da etapa no topo.

### Também nesta versão

- A negociação reúne as propostas e cobranças Pix vinculadas, com acesso aos
  detalhes, cópia do link de pagamento e indicação do lançamento financeiro.
- O Financeiro lista os Pix pagos sem lançamento e permite que um administrador
  registre cada recebimento. A ação pode ser repetida sem duplicar o lançamento.
- O Salesbot oferece modelos revisáveis por segmento, incluindo um fluxo que
  cria uma tarefa quando uma proposta vinculada fica 24 horas sem decisão.

### Alterado

- Abrir o Pix da proposta aceita reaproveita a cobrança pendente válida quando
  ela já existe.
- Em telas estreitas, a conversa ganha atalho para as tarefas da negociação e
  as abas do detalhe podem ser roladas horizontalmente.

## [0.8.0-beta.3] — 2026-12-16

Funil de vendas no estilo do Kommo e telas mais claras para quem está começando.

### Adicionado

- **Negociações dentro da conversa**: o painel lateral mostra as negociações do
  contato, troca a etapa ali mesmo e cria uma negociação já ligada à conversa.
- **Conversa nova vira negociação**: interruptor no funil que liga uma
  automação (conversa criada → negociação na primeira etapa). Um contato com
  negociação aberta no funil não ganha outra.
- Funil: **adição rápida** na coluna (nome + valor, Enter), **busca**,
  **"Só as minhas"** e resumo das abertas com o valor total.
- Funil: ganhas e perdidas ficam ocultas por padrão; ao arrastar um cartão
  aparece a barra **Ganho / Perdido** para fechar soltando.
- Cartão do funil mostra o **canal** da conversa (WhatsApp, Instagram…) e há
  quanto tempo ela teve atividade.
- Funil sem etapas oferece os modelos prontos em vez de uma tela em branco.
- Telas vazias de Pix, Propostas, Catálogo, Financeiro e Negociações explicam
  o módulo em 3 passos; com filtro ativo, oferecem limpar os filtros. Pix sem
  chave leva primeiro a **Configurar recebedor**.
- Conversas: com "Minhas" vazia, atalho para as conversas sem responsável.

### Alterado

- Menu com nomes curtos: Catálogo, Propostas, Rastreamento e Notificações.

## [0.8.0-beta.2] — 2026-12-15

### Corrigido

- Conectar uma página do Facebook falhava com "Algo deu errado" em apps Meta
  criados como **Empresa**, que só aceitam o Login do Facebook para Empresas.
  O Super Admin ganhou o campo **ID de configuração do Login do Facebook para
  Empresas**; preenchido, o EIXO conecta a página por essa configuração.
- A versão padrão da API do Facebook passa de `v18.0` (desativada pela Meta)
  para `v22.0`.

## [0.8.0-beta.1] — 2026-12-15

Robô de vendas no CRM e preparação para as APIs oficiais (WhatsApp da Meta e
Pix dos bancos). As integrações oficiais têm testes automáticos, mas ainda não
foram validadas com uma conta real.

### Adicionado

- **Salesbot** (CRM › Salesbot), um robô de vendas visual no estilo do Kommo:
  - dispara quando uma conversa é criada, aberta, atualizada ou resolvida,
    quando chega uma mensagem ou a primeira mensagem do dia, e quando a
    negociação é criada, muda de etapa, é ganha ou perdida;
  - etapas de mensagem (com botões e links), pergunta que guarda a resposta,
    condição se/senão (pela negociação ou pela resposta), espera, pesquisa de
    satisfação, ir para outra etapa e todas as ações das automações (mover
    etapa, atribuir, etiquetar, criar tarefa);
  - para sozinho quando um atendente responde (configurável por robô), não
    duplica a execução para a mesma conversa ou negociação e não entra em laço
    com as automações;
  - modelos prontos: qualificação com faixa de orçamento, pós-venda e
    reconquista de cliente perdido;
  - simulação para testar o fluxo antes de ativar.
- No WhatsApp e nos outros canais, a resposta por botão, pelo número da opção
  ou pelo texto é convertida no valor da opção; links viram texto onde não há
  botão de link; títulos longos são cortados no limite da Meta.
- **Pacote por segmento no cadastro:** a partir do ramo escolhido, o EIXO cria o
  funil, as respostas prontas e esconde os módulos que o segmento não usa.
- **Pix pelo banco:** endereço de webhook no padrão da API Pix do Banco Central
  (Efí, Inter, Sicoob e outros), que dá baixa na cobrança pelo `txid`. O
  endereço aparece em Pix › Configurações. Guia em `docs/CONECTAR_PIX_BANCO.md`.
- Guia do WhatsApp oficial (Cloud API) em `docs/CONECTAR_WHATSAPP_OFICIAL.md`.

### Corrigido

- `devise` 5.0.4 e `devise-secure_password` 2.2.3 corrigem dois alertas de
  segurança do login.
- `vitest` 4.1.12 e `minimatch` 11.0.13 zeram os alertas das ferramentas de
  teste (`pnpm audit` sem vulnerabilidades conhecidas).

### Alterado

- README e site deixam de dizer que a API oficial do WhatsApp não é suportada:
  o EIXO conecta por QR Code (Evolution) ou pela API oficial da Meta.

## [0.7.4-beta.1] — 2026-12-14

Primeira beta para pilotos com dados de teste.

### Corrigido

- O backup do Docker Compose usa o mesmo banco do Rails e rejeita bancos sem o esquema do EIXO.
- A suíte de ponta a ponta restaura um backup e verifica a conta de teste recuperada.
- Os links da landing para instalação e licença apontam para a branch `main`.

### Alterado

- A integração opcional com WhatsApp usa a imagem da Evolution compilada localmente com a correção de pareamento.
- Os builds da Community Edition excluem `enterprise/` e `spec/enterprise/`.
- A imagem da beta tem uma tag própria no GHCR e preserva a tag `latest` para versões estáveis.

## [0.7.3] — 2026-12-14

Preparação para a divulgação pública: o repositório passa a ser distribuído como
**Community Edition** (MIT), com as vulnerabilidades de dependências de produção
zeradas.

### Alterado

- **O repositório público passa a ser o EIXO Community Edition:** a pasta
  `enterprise/` (licença comercial herdada do Chatwoot) **deixou de ser
  versionada** e entrou no `.gitignore`. O núcleo do EIXO não depende dela — a
  integração é pela flag `ChatwootApp.enterprise?`, que só é verdadeira quando a
  pasta existe — então o produto roda normalmente como Community. Quem clonar
  recebe **apenas código MIT**, o que elimina o risco de reivindicação da
  Chatwoot ao divulgar o projeto. Detalhes em `docs/LICENCA.md`.
- **CI simplificado:** o workflow de backend deixa de rodar em duas edições
  (`community`/`full`) e passa a rodar só no modo Community, com um guard que
  remove `enterprise/` caso alguém o reintroduza por engano.
- **README** ganha a seção **Comunidade e contribuição** (Discussions, issues,
  código de conduta) e a descrição do repositório reflete o produto.

### Corrigido

- **Vulnerabilidades de dependências:** de 138 para 49 alertas no GitHub, com
  **zero vulnerabilidades em dependências de produção** (`pnpm audit --prod`).
  Inclui `vue-i18n` 9 → 11, `dompurify`, `markdown-it`, `js-cookie`, `vite`
  6.4.5, `vitest` 3.2.6 e ~40 overrides de transitivas. Ver
  `docs/OPENSOURCE.md`.

## [0.7.2] — 2026-12-13

Fechamento de resíduos da marca original em links que ainda apareciam para o
usuário, e licença explicada para quem distribui.

### Corrigido

- **Botão de upgrade de atribuição:** em instalação self-hosted, abria a página
  de planos do Chatwoot. Agora aponta para o repositório do EIXO.
- **Ajuda do SDK de identidade (chat do site):** o link "ver documentação"
  abria o portal do Chatwoot. Agora aponta para a documentação do EIXO.

### Alterado

- **URL de documentação do Copilot (Super Admin):** o rótulo e a descrição
  deixam de citar o Chatwoot.
- **Licença no README:** nova seção explica, em linguagem direta, o que a
  licença MIT cobre e o que a `enterprise/` (licença comercial do Chatwoot)
  exige de quem usa em produção ou distribui.

## [0.7.1] — 2026-12-13

Cobertura de testes para o cartão de negociação da 0.7.0 e alinhamento da
vitrine pública à marca EIXO.

### Adicionado

- **Testes do cartão de negociação:** o cartão mostrava o próximo passo, o
  aviso de "sem próximo passo", o tempo na etapa, a marcação de parada na etapa
  e a data de fechamento vencida, mas só os cálculos estavam cobertos. Agora o
  próprio cartão é testado em cada um desses estados.

### Corrigido

- **Vitrine sem resíduos da marca original:** `SECURITY.md`, o código de
  conduta, os modelos de issue e o `app.json` deixam de citar o Chatwoot e
  passam ao EIXO, em português.
- **Versão no README:** passa a apontar a versão atual (antes travada em 0.3.0).
- **O que a interface promete:** README e landing deixam claro que o WhatsApp é
  por QR Code via Evolution API (a API oficial da Meta não é suportada) e que a
  baixa automática de Pix exige as credenciais de um provedor (PSP).

## [0.7.0] — 2026-12-13

CRM mais visual e útil no dia a dia, e caixas de entrada que explicam o que
falta para cada canal funcionar.

### Adicionado

- **Modelos prontos de funil:** ao abrir o CRM pela primeira vez, escolha
  Vendas, Serviços, Varejo ou Agendamentos e o funil já vem com as etapas.
- **Cartões de negociação com o próximo passo:** próxima tarefa (vermelha se
  atrasada, amarela se é hoje), aviso de "sem próximo passo", dias parados na
  etapa e data de fechamento vencida.
- **Visão geral do CRM:** atalhos de período (hoje, 7 dias, mês, trimestre),
  números principais em destaque e a lista de negociações que precisam de
  atenção (tarefa atrasada, fechamento vencido, sem próximo passo, parada há
  mais de 14 dias).
- **Passo a passo para ligar Facebook, Instagram e TikTok**
  (docs/CONECTAR_META.md).

### Alterado

- Facebook, Instagram e TikTok, quando ainda não ligados no servidor, explicam
  o motivo e onde ligar, em vez de só aparecerem apagados.
- WhatsApp: a conexão por QR Code vem primeiro e cada opção diz para quem é.

### Corrigido

- Erros de token do Telegram e de credenciais do WhatsApp agora aparecem em
  português e dizem o que conferir.
- No assistente de nova caixa, a lista de agentes não abre mais sozinha por
  cima do botão "Adicionar agentes".
- Seletor de funil ficava em branco logo depois de criar um funil.
- O resumo do CRM considera o fuso horário da conta ao filtrar por período.

## [0.6.0] — 2026-12-12

Página Inicial, configuração guiada e o agente de IA que responde os clientes
no WhatsApp com os dados da empresa.

### Adicionado

- **Agente de IA (Configurações > Agente de IA):** responde os clientes de um
  canal (normalmente o WhatsApp) com o que a empresa escreveu, o catálogo com
  preços e o horário de atendimento. Usa a chave da OpenAI da própria empresa.
  Responde 24h ou só fora do horário, para quando alguém da equipe assume e
  passa a conversa para a equipe (com uma nota do motivo) quando não sabe a
  resposta ou o cliente pede uma pessoa. Configuração em 5 passos com conversa
  de teste antes de ligar.
- **Convite para automatizar** ao terminar de conectar um WhatsApp, por
  qualquer método.
- **Página Inicial:** saudação, números do dia, o que precisa de atenção,
  conversas recentes, tarefas, funil, canais e o agente de IA.
- **Guia de configuração passo a passo**, com por que e como fazer cada etapa,
  e um aviso (não obrigatório) do que falta configurar.

### Corrigido

- Contato sem telefone não trava mais o salvar (código do país vazio em
  navegadores sem fuso do Brasil).

## [0.5.0] — 2026-12-12

Tudo em português e primeiras telas redesenhadas. A instalação na VPS passa a
ter scripts próprios para instalar, atualizar e fazer backup.

### Adicionado

- **Instalação na VPS (`deploy/app`):** `instalar.sh`, `atualizar.sh` e
  `backup.sh` sobem o EIXO e o WhatsApp (Evolution) como stacks do Swarm atrás
  do Traefik, com volumes próprios, migração e backup antes de cada atualização.
- **Backup diário** do banco e dos arquivos no `docker-compose.production.yaml`.
- **Testes ponta a ponta** do fluxo da secretária (API e telas) no CI.

### Alterado

- **100% em português:** traduções que faltavam no painel (Configurações,
  Conversas, Contatos, Relatórios, Integrações, Login), nas mensagens do
  servidor, nas regras de senha e em todos os e-mails do sistema.
- **Primeiro acesso:** tela de criação da conta em duas colunas, com o painel
  da marca e as regras de senha explicadas.
- **Sobre sua empresa:** campos com busca no lugar dos selects nativos que
  quebravam, opções traduzidas, idiomas e fusos horários em português (os do
  Brasil primeiro) e site opcional.
- **Relatório de vendas** sem o limite de 5.000 negociações.

### Corrigido

- Problemas apontados na revisão do CRM e permissão de execução dos scripts
  do container.

## [0.4.0] — 2026-12-11

Os módulos do EIXO passam a fazer parte do núcleo e ficam disponíveis em toda
instalação self-hosted: quem decide o que usar é o dono da instalação, ligando
ou desligando cada módulo por conta. É também a primeira versão com imagem
pronta no GHCR, para instalar em uma VPS de 2 GB sem compilar.

### Adicionado

- **Tarefas do CRM:** tarefas com prazo e responsável, ligadas a uma
  negociação, contato ou conversa. Nova tela *CRM › Tarefas* (atrasadas, hoje,
  próximas, concluídas; minhas ou de todos), aba *Tarefas* na negociação e
  contador no menu. Quem é responsável recebe um aviso na tela quando o prazo
  chega (verificado a cada 5 minutos, um aviso por tarefa).
- **Automação por etapa do funil:** regras de automação disparadas por
  negociação criada, mudança de etapa, ganha ou perdida, com condições por
  funil, etapa, responsável, valor e origem. Ações: atribuir responsável,
  adicionar etiqueta, enviar mensagem ou nota na conversa, criar tarefa, mover
  de etapa e enviar webhook. As regras de conversa ganham as ações *Criar
  negociação no CRM* (reaproveita a negociação aberta do contato no funil e
  vincula a conversa) e *Criar tarefa*.
- **Webhooks de negociação:** eventos `deal_created`, `deal_updated`,
  `deal_stage_changed`, `deal_won` e `deal_lost`, com dados da negociação,
  contato, funil, etapa e responsável.
- **Relatórios de vendas:** tela *CRM › Relatórios* com o funil do mês
  (quantas negociações chegaram a cada etapa, conversão entre etapas e tempo
  médio em cada uma), resultado por vendedor (criadas, ganhas, perdidas, valor
  e taxa de ganho) e progresso das metas.
- **Metas mensais:** metas de valor e de negociações ganhas para a equipe e
  por vendedor, configuradas em *CRM › Configurações*.
- **Teste de ponta a ponta do fluxo da secretária:** cobre a integração entre
  os módulos que os testes unitários não ligam — contato, negociação, proposta,
  aceite pelo link público, cobrança Pix, confirmação por webhook assinado e o
  lançamento automático no financeiro. Roda no CI
  (`.github/workflows/e2e-secretary.yml`) contra a imagem de produção, com as
  credenciais geradas por `bin/e2e-seed-token.rb` (um administrador de conta
  dedicado ao teste; em produção só roda com `E2E_SEED_ALLOWED=true`). O
  `docker-compose.test.yaml` passa a exigir `POSTGRES_PASSWORD` no `.env`: sem
  senha, o Postgres nem inicia.

### Alterado

- **Módulos no núcleo:** CRM/Funil, Catálogo, Rastreamento, Propostas, Pix,
  Financeiro, Agenda e Consultas saíram de `enterprise/` e foram para `app/`
  (models, controllers, policies, services, jobs, mailers e views), com os
  specs indo de `spec/enterprise/` para `spec/`. Eles funcionam com ou sem a
  pasta `enterprise/` (ou com `DISABLE_ENTERPRISE`). As rotas públicas de
  proposta, Pix, rastreamento e o callback do Google Agenda deixam de depender
  de `ChatwootApp.enterprise?`.
- **Deploy em VPS pequena:** o `docker-compose.production.yaml` passa a rodar
  a imagem do EIXO (antes subia `chatwoot/chatwoot:latest`, sem os módulos)
  e a stack mínima cabe em uma VPS de 2 GB. Logs com limite de tamanho,
  limites de memória por container, healthchecks, Sidekiq com 5 workers e o
  container `base` removido. Novo workflow `Publish Docker image` publica a
  imagem amd64/arm64 no GHCR (`EIXO_IMAGE`), para a VPS baixar em vez de
  compilar. Guia em [`docs/DEPLOY_VPS.md`](./docs/DEPLOY_VPS.md).
  **Ao atualizar:** a Evolution (WhatsApp) agora é o perfil `whatsapp`. Para
  mantê-la, adicione `COMPOSE_PROFILES=whatsapp` ao `.env`. O compose também
  passa a exigir `POSTGRES_PASSWORD` no `.env`.
- **CI:** novo workflow `Backend Lint & Test` com RuboCop (nos arquivos Ruby
  alterados, como pede o `AGENTS.md`), `bundle-audit` e a suíte RSpec completa
  em duas edições: `community` (sem `enterprise/`) e `full`.
- **Qualidade:** o código dos módulos passa no RuboCop. `Tracking::Overview`,
  `Tracking::Journeys` e `Tracking::Channel` foram divididos em métodos menores
  (com spec novo para a classificação de canais). `Pix::BrCode` recebe o
  recebedor como `Pix::BrCode::Receiver`. `CustomExceptions::Deal::InvalidOperation`
  foi para `lib/custom_exceptions/deal/invalid_operation.rb`.
- **Site (`public/landing`):** imagens em WebP e SVGs enxutos (de 549 KB para
  342 KB), fontes servidas pelo próprio site (sem Google Fonts) e imagem de
  compartilhamento com URL absoluta, para o LinkedIn e o WhatsApp mostrarem a
  prévia. Seletor de idioma PT/EN/ES.
- **Deploy do site:** `deploy/site` publica o site como o serviço `eixo_site`
  do Swarm atrás do Traefik. `publicar.sh` envia uma versão nova sem reiniciar
  nada, guarda as 5 últimas e volta para a anterior com `--voltar`.
- **Fim de linha dos scripts:** `.gitattributes` força LF em `*.sh`, `bin/*` e
  Dockerfiles. Um clone feito no Windows não quebra mais o container
  (`exec docker/entrypoints/rails.sh: no such file or directory`).
- **Processo de contribuição:** o [`CONTRIBUTING.md`](./CONTRIBUTING.md) passa a
  definir um PR por assunto, commits pequenos e com autoria real, e o que rodar
  antes de pedir revisão. A política de acompanhamento do Chatwoot original foi
  documentada em [`docs/upstream-sync.md`](./docs/upstream-sync.md) (ritmo
  trimestral, como trazer, o que se aceita e a questão de licenciamento ao
  remover `enterprise/`).

### Segurança

- **Dependências com vulnerabilidades apontadas pelo `bundle-audit`:**
  `addressable` 2.10.0, `oauth2` 2.1.0, `image_processing` 2.3.1 (o app usa
  libvips; o `mini_magick` sai) e `grpc` 1.86.0.

### Corrigido

- **Nova negociação pelo cabeçalho do funil:** o formulário abria sem etapa (e
  às vezes sem funil) e salvar dava 404. Agora usa o funil aberto e a primeira
  etapa dele, não deixa salvar sem etapa, e a API responde 422 com mensagem
  quando falta `pipeline_stage_id`.
- **Moeda padrão das negociações:** passa a ser BRL, não USD.
- **Consultas em dobro:** a mesma profissional não pode ter duas consultas
  agendadas no mesmo horário. Consultas canceladas ou concluídas liberam o
  horário.
- **Financeiro sem conta:** uma conta sem nenhuma conta financeira ganha um
  "Caixa" em BRL ao abrir o módulo. Antes, o formulário de lançamento não tinha
  conta para escolher.
- **Dica do campo de resposta:** dizia "Shift + enter para nova linha" mesmo
  quando o envio é com Ctrl/⌘ + Enter. Agora mostra o atalho de envio que está
  configurado.
- **Datas das mensagens em inglês:** horários como "Dec 10, 1:33 PM" agora
  aparecem como "10 de dez, 13:33" no painel em português.
- **Adicionar contato escondido:** virou um botão visível no cabeçalho de
  contatos. O menu ⋮ fica só com importar e exportar, e some para quem não tem
  essas permissões.
- **Erro 401 na página de agentes:** a página só busca papéis personalizados
  quando o recurso `custom_roles` está ativo na conta.
- **Funil do CRM com paywall:** `crm_pipeline` estava marcado como recurso
  premium. Em instalações sem plano pago, o painel mostrava a tela de upgrade no
  CRM e ignorava o administrador quando ele desligava o módulo. O módulo deixa
  de ser premium.
- **Módulos ocultos sem Enterprise:** a navegação e as rotas dos módulos só
  apareciam em instalações `cloud` ou `enterprise`. Agora aparecem em qualquer
  instalação, conforme a feature flag da conta e o papel do usuário.
- **Motivos de perda do CRM:** uma conta sem motivos cadastrados abria o diálogo
  de "marcar como perdida" sem opções. Agora recebe os motivos padrão no idioma
  da conta, e o administrador pode criar, renomear e remover motivos nas
  Configurações do funil. Motivos ainda usados por negociações não podem ser
  removidos.
- **Seletores de contato e empresa do CRM:** com a busca vazia, a API devolvia
  422 e a lista ficava vazia. Agora a lista mostra a primeira página.
- **Registros inexistentes:** regras de automação, políticas de SLA e papéis
  personalizados devolvem 404 em vez de erro ou de uma resposta vazia.
- **Macros:** atualizar só o nome de uma macro não apaga mais a visibilidade dela.
- **WhatsApp (Evolution):** a busca de perfil do contato tem timeout de 10s e
  não segura mais a mensagem recebida por até 60s quando a Evolution está lenta.
- **Super Admin:** o widget de suporte só é carregado em instalações registradas
  no hub.
- **Botão do relatório de agentes:** mostrava a chave
  `REPORT.DOWNLOAD_AGENT_REPORTS` em vez de "Baixar relatórios de agentes".
- **Relatório de SLA no menu:** aparecia mesmo sem o recurso SLA na conta e só
  recebia 401 da API. Agora segue a mesma regra da tela de configurações de SLA.
- **Horários das páginas públicas:** a cobrança Pix e a proposta mostravam
  "Gerado em" e "Expira em" em UTC. Passam a usar o fuso escolhido no
  onboarding (ou o dos relatórios).
- **Campo "Site" do onboarding:** o exemplo `www.example.com` parecia um valor já
  preenchido e o botão "Continuar" não avançava. O campo agora pede o site.

### Notas

- **Imagem pronta:** `ghcr.io/torresguilherme/eixo:0.4.0` (e `:latest`), para
  amd64 e arm64, pública. Em uma VPS de até 4 GB use `EIXO_IMAGE` e
  `docker compose pull` em vez de compilar (veja `docs/DEPLOY_VPS.md`).
- **Consumo medido em uma instalação nova:** rails ~450 MB, sidekiq ~430 MB,
  postgres ~60 MB e redis ~10 MB.

## [0.3.0] — 2026-12-04

O runtime do EIXO passa do Rails 8.0.5.2 para o **Rails 8.1.4.1**, uma série com
suporte de segurança até outubro de 2027. As dependências acompanham o novo
framework, a reconfirmação de e-mail volta a funcionar e nada dos formatos
persistidos, das integrações ou dos defaults de framework (seguem em 7.0) muda.

### Alterado

- **Rails:** `rails` e os gems do framework passam para **8.1.4.1**. As
  dependências acompanham: `acts-as-taggable-on` 13, `bullet` 8.3.1 (dev),
  `devise-two-factor` 6.4.1, `devise_token_auth` 1.3.0, `rails-i18n` 8.1.2,
  `responders` 3.2.1 e `action_text-trix` 2.1.19. O `sidekiq` permanece em 7.3.10
  (`~> 7.3.10`) com `connection_pool` 2.5.5 (`< 3`), e o `administrate` continua
  em 1.0.0.
- **Schema:** o dump passa a se declarar `ActiveRecord::Schema[8.1]`; nenhuma
  tabela, coluna, índice ou dado é alterado.

### Corrigido

- **Reconfirmação de e-mail:** o `devise_token_auth` 1.3.0 renomeou o gancho que
  força a checagem de mudança de e-mail para `devise_will_save_change_to_email?`.
  Sem tratá-lo, a troca de e-mail passava a ser gravada na hora, sem preencher
  `unconfirmed_email` nem enviar o link de confirmação. O modelo `User` volta a
  reportar a mudança real nos dois nomes.
- **Pix:** uma cobrança cancelada ou expirada não pode mais ser confirmada por um
  webhook atrasado ou reenviado (evita receita fantasma); o webhook de confirmação
  passa a ter limite de tentativas por IP e o token por cobrança deixa de ser
  exposto na listagem.
- **Propostas:** um link público já vencido encerra a proposta como expirada e não
  aceita mais uma decisão fora do prazo de validade.
- **Consultas:** o contato precisa pertencer à mesma conta da consulta.
- **Financeiro:** contas sem moeda definida são tratadas como BRL ao escolher a
  conta de destino do Pix e a moeda dominante do resumo.
- **Agenda:** o lembrete é marcado como enviado de forma atômica, evitando e-mails
  duplicados em execuções concorrentes.
- **Catálogo:** estoque e estoque mínimo não aceitam valores negativos, e os
  valores de moeda e data seguem o idioma do usuário.

### Notas

- Os defaults de framework continuam em `config.load_defaults 7.0`; a ativação
  acumulada dos defaults 7.1, 7.2, 8.0 e 8.1 permanece um trabalho separado.
- Rollback é apenas de código para a versão anterior (Rails 8.0.5.2); os formatos
  persistidos são compatíveis.
- Guia de migração: `docs/rails_upgrades/8_1.md`.

## [0.2.2] — 2026-12-04

Fechamento das pendências abertas no 0.2.1: a instância deixa de enviar telemetria
e consultas de versão ao hub do Chatwoot por padrão, e o SDK do widget passa a ser
gerado também no ambiente de desenvolvimento.

### Alterado

- **Telemetria:** o envio de métricas, registro e eventos ao hub do Chatwoot passa
  a ser **opt-in** (`ENABLE_CHATWOOT_TELEMETRY`); `DISABLE_TELEMETRY` continua
  forçando o desligamento. Sem telemetria, a checagem diária de versão, o registro
  da instância e os eventos de instância não são enviados; uma atualização de
  cobrança explícita no Super Administrador segue disponível, sem as métricas.
- **Desenvolvimento:** o `Procfile.dev` passou a reconstruir o SDK do widget
  (`/packs/js/sdk.js`) em modo watch, evitando o 404 do snippet de instalação em
  desenvolvimento.

### Notas

- Com a telemetria desligada, o plano e o status de assinatura deixam de ser
  sincronizados automaticamente pelo hub. Em instalações self-hosted o plano é
  definido localmente (`INSTALLATION_PRICING_PLAN`), e o botão de atualização do
  Super Administrador segue disponível para sincronizar sob demanda.

## [0.2.1] — 2026-12-04

Rodada de acabamento e confiabilidade do console e dos módulos: o console de
Super Administrador fica **integralmente em português**, ganha a página
**Primeiros passos** (com verificação automática dos recursos Premium) e afina a
configuração da instalação; o WhatsApp (Evolution) passa a preencher o **nome
salvo e a foto** do contato; e entram envio por e-mail de propostas e lembretes
de agenda, além de uma rodada de correções de marca e idioma.

### Adicionado — Super Administrador

- Console de Super Administrador (e tela de login) **integralmente em pt-BR**,
  com página **Sobre** e destaque ao autor Guilherme Torres.
- Página **Primeiros passos** (`/super_admin/getting_started`) com checklist
  conferido contra o estado real da instalação e atalhos de configuração.
- **Verificação automática dos recursos Premium** (Enterprise) na página de
  primeiros passos, com resumo e atalho de configuração.
- Campo **`support_email` editável por conta** no formulário do Super Admin,
  lendo o valor **armazenado** da conta.
- Tela global de **SMTP** no Super Admin.
- Guia de configuração dos módulos do EIXO para instalações novas, com os passos
  pendentes levando direto ao fluxo de criação.

### Adicionado — negócio e atendimento

- **Envio de proposta por e-mail** com PDF anexo.
- **Lembretes de eventos da agenda** por e-mail para os contatos.
- **Pix da proposta** e lançamento automático do recebimento quando o Pix é pago.
- Módulos do EIXO **habilitados por padrão** para contas novas.

### Corrigido

- **WhatsApp (Evolution):** o adapter passou a consultar
  `POST /chat/fetchProfile/{instance}` e a preencher o **nome salvo** (apenas
  enquanto ainda for o telefone) e a **foto** do contato via
  `Avatar::AvatarFromUrlJob`, com limite de uma consulta por contato a cada
  10 minutos.
- **Idioma:** `DEFAULT_LOCALE` passa a definir o `I18n.default_locale` de fato;
  e-mails e jobs em segundo plano seguem o idioma da instalação.
- **WhatsApp:** leitura do texto de mensagens de template e de container do
  Evolution.
- **Agenda:** sincronização de eventos serializada, evitando cópias duplicadas no
  Google Calendar.
- **Dashboard:** cache, datas, limites e textos de demonstração revisados.
- **Inbox:** aba de configuração do **Evolution WhatsApp** exposta.
- **Permissões:** ações de estado vazio restritas a administradores em CRM e
  Catálogo.
- **Marca:** remoção dos resíduos do nome Chatwoot na interface, mailers e avisos
  de integração; favicons e ícones de app regerados com cache atualizado.
- **Rastreamento:** páginas de erro do redirecionamento público localizadas.

## [0.2.0] — 2026-12-03

Segunda versão do fork e o primeiro grande salto de produto: o EIXO deixa de ser
apenas uma plataforma de atendimento e passa a reunir **CRM, atendimento,
automação e IA** com os módulos de negócio próprios, tudo em português.

### Adicionado — módulos de negócio

- **Catálogo e estoque** — cadastro de produtos, categorias, variações e
  controle de estoque com componentes.
- **Rastreamento e atribuição** — jornadas do visitante até a venda, com
  relatórios de origem.
- **Propostas e documentos** — proposta comercial com itens, desconto, validade
  e link público; o cliente **aprova ou recusa** direto na página e há **PDF**
  para download.
- **Pix** — cobranças com **BR Code**, **QR Code** na página pública,
  **confirmação automática por webhook** e **expiração** de cobranças vencidas.
- **Financeiro** — contas, categorias e lançamentos, com totais consistentes por
  moeda.
- **Agenda** — compromissos com **sincronização bidirecional com o Google
  Calendar**.
- **Consultas** — agendamento de consultas por profissional.
- **Envio pela conversa** — proposta e cobrança Pix podem ser enviadas direto do
  compositor de mensagens, com link público gerado na hora.

### Adicionado — WhatsApp (Evolution API)

- Provedor **Evolution API** integrado como inbox oficial, com pareamento por
  nome da inbox e QR Code.
- Envio e recebimento de **mídia (base64)**, eventos de **exclusão de mensagem**
  e **status de entrega**, e página de configuração de WhatsApp adaptada.
- **Evolution API embutida** nos composes Docker de desenvolvimento, teste e
  produção.

### Adicionado — plataforma, marca e idioma

- **100% em português (pt-BR)**, que passa a ser o idioma padrão da instalação.
- **Nova identidade EIXO** — paleta própria, tela de login redesenhada, páginas
  públicas com marca e **nova logo** (o feixe que converge para um eixo), com
  favicons e ícones de app regerados.
- **Landing page** oficial versionada no repositório.
- **Gating do menu lateral** por feature flag, alinhado às rotas dos módulos.
- **Copilot** com suporte a modelos self-hosted.

### Corrigido (destaques)

- **Pix**: validação do formulário, marcador de uso único, formatação do valor em
  pt-BR e colisão de `txid` em branco.
- **Catálogo**: escrita de estoque serializada e tolerância a componentes órfãos.
- **Financeiro**: categorias, moeda e `paid_at` consistentes; moedas separadas
  nos totais.
- **CRM**: reordenação de negócios e métricas do funil; totais por moeda.
- **Agenda**: callback OAuth para o dashboard e mover/remover o evento do Google.
- **Propostas**: rejeição de produtos de outra conta, pré-visualização de
  desconto limitada, badge de status localizado e posição em branco tratada.
- **WhatsApp/Evolution**: pareamento (patch baileys), URL do webhook separada da
  URL pública, mídia em base64, leitura de eventos de exclusão e status.
- **Segurança e políticas**: exclusão de registros de negócio exige
  administrador.
- **API**: filtros com valores inválidos passam a responder **422**.
- **Rastreamento**: página de jornadas não quebra mais com mensagens agrupadas.

### Notas

- Baseado no **Chatwoot 4.20.2**, sob a licença MIT.

## [0.1.0] — 2026-12-01

- Versão inicial do fork do EIXO sobre o Chatwoot: atendimento omnichannel,
  caixa de entrada unificada, relatórios e Help Center, com a primeira
  configuração de marca e idioma.

[0.7.2]: https://github.com/torresguilherme/eixo/releases/tag/v0.7.2
[0.7.1]: https://github.com/torresguilherme/eixo/releases/tag/v0.7.1
[0.4.0]: https://github.com/torresguilherme/eixo/releases/tag/v0.4.0
[0.3.0]: https://github.com/torresguilherme/eixo/releases/tag/v0.3.0
[0.2.2]: https://github.com/torresguilherme/eixo/releases/tag/v0.2.2
[0.2.1]: https://github.com/torresguilherme/eixo/releases/tag/v0.2.1
[0.2.0]: https://github.com/torresguilherme/eixo/releases/tag/v0.2.0
[0.1.0]: https://github.com/torresguilherme/eixo/releases/tag/v0.1.0
