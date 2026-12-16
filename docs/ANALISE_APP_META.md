# Análise de App da Meta: o que enviar

Para que qualquer pessoa (e não só administradores e testadores) converse com o
EIXO pelo Instagram e pelo Messenger, o app **EIXO CRM** (ID `1693056672312114`)
precisa de **acesso avançado** às permissões abaixo e depois ser **publicado**.

## Já pronto

| Item | Onde |
|---|---|
| Política de Privacidade | https://eixocrm.cv/privacidade/ |
| Termos de Uso | https://eixocrm.cv/termos/ |
| Instruções de exclusão de dados | https://eixocrm.cv/exclusao-de-dados/ |
| Categoria | Negócio e Páginas |
| Domínio do app | app.eixocrm.cv |
| Ícone 1024×1024 | `docs/meta/eixo-icone-1024.png` (arraste em **Configurações do app › Básico › Ícone do app**) |
| Webhooks | Instagram e Página verificados e assinados |

## Falta fazer (só o dono da conta pode)

1. **Verificar a empresa** no Business Suite: **Configurações › Central de
   segurança › Verificação da empresa** (portfólio EIXO). A Meta pede nome
   jurídico, endereço, telefone, site (`eixocrm.cv`) e um documento da empresa.
2. **Tornar-se Provedor de Tecnologia**: no **Painel** do app, clique em
   **Torne-se um Provedor de Tecnologia**. A Meta exige isso de apps que atendem
   outras empresas, como o EIXO, e só libera depois da verificação da empresa.
   Envolve aceitar termos da Meta.
3. **Gravar o vídeo** de cada permissão (roteiro abaixo).
4. **Enviar a análise**: no painel do app, **Análise do app › Permissões e
   recursos**, clique em **Solicitar acesso avançado** em cada permissão,
   cole o texto da seção correspondente e anexe o vídeo.
5. Quando aprovado, **Publicar** o app (menu lateral **Publicar**).

## Texto para cada permissão

Copie e cole no campo "Descreva como seu app usa esta permissão".

### instagram_manage_messages

> O EIXO é um CRM de atendimento. Empresas conectam o próprio perfil profissional
> do Instagram ao EIXO para que seus atendentes leiam e respondam, dentro do
> EIXO, as mensagens diretas que clientes enviam ao perfil. Usamos esta
> permissão apenas para receber essas mensagens (via webhook) e enviar as
> respostas escritas pelo atendente. Nenhuma mensagem é enviada sem ação de um
> atendente ou de uma automação configurada pela própria empresa, e os dados não
> são usados para outra finalidade.

### instagram_basic

> Usamos esta permissão para obter o nome de usuário e o identificador do perfil
> profissional do Instagram que a empresa escolhe conectar, exibindo-o na lista
> de caixas de entrada do EIXO e identificando de qual perfil vem cada conversa.

### pages_messaging

> Empresas conectam suas Páginas do Facebook ao EIXO para atender clientes pelo
> Messenger. Usamos esta permissão para receber as mensagens enviadas à Página e
> enviar as respostas escritas pelos atendentes dentro do EIXO, respeitando a
> janela de 24 horas e as tags de mensagem permitidas.

### pages_manage_metadata

> Usamos esta permissão para inscrever o app nos webhooks da Página conectada
> (mensagens, entregas, leituras e postbacks), de modo que as conversas cheguem
> ao EIXO em tempo real.

### pages_show_list

> Após o login, mostramos ao usuário a lista de Páginas que ele administra para
> que ele escolha qual conectar ao EIXO.

### business_management

> O login usa o Login do Facebook para Empresas. Esta permissão permite listar as
> Páginas e contas do Instagram atribuídas ao portfólio empresarial do usuário,
> para que ele escolha quais ativos conectar ao EIXO.

## Roteiro do vídeo (gravação de tela, 1 a 3 minutos)

Grave em inglês ou com legendas em inglês, se possível. Mostre a tela inteira,
sem cortes no meio do fluxo.

1. Abra `https://app.eixocrm.cv` e entre no EIXO.
2. Vá em **Configurações › Caixas de Entrada › Adicionar caixa de entrada ›
   Instagram** e clique em **Continuar com o Instagram**.
3. Mostre a janela da Meta: login, escolha do perfil e a tela de permissões
   (deixe visíveis os nomes das permissões) e conclua.
4. Mostre a caixa de entrada criada no EIXO.
5. Do celular (com outro perfil), mande uma DM ao perfil conectado. Mostre a
   mensagem aparecendo no EIXO.
6. Responda pelo EIXO e mostre a resposta chegando no Instagram.
7. Repita os passos 2 a 6 com **Facebook** (Página + Messenger) para o vídeo de
   `pages_messaging`, `pages_manage_metadata` e `pages_show_list`.

O mesmo vídeo pode ser anexado em mais de uma permissão.

## Dicas para não ser reprovado

- O revisor precisa conseguir testar: em **Análise do app › Instruções de
  teste**, informe um usuário e senha **de teste do EIXO** (crie um usuário só
  para isso, com acesso à caixa conectada) e diga que as mensagens chegam em
  **Caixa de Entrada**.
- Peça só as permissões da lista acima. Permissões a mais atrasam a análise.
- A Política de Privacidade precisa abrir sem login: confira o link antes de enviar.
