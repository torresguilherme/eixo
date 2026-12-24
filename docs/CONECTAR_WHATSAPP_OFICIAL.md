# Ligar o WhatsApp oficial (API Cloud da Meta) no EIXO

O EIXO recomenda a API oficial para operações comerciais. A conexão por QR Code é uma alternativa não
oficial, com riscos descritos em [CONECTAR_WHATSAPP_QR_CODE.md](CONECTAR_WHATSAPP_QR_CODE.md):

| | Evolution API (QR Code) | API oficial da Meta (Cloud API) |
| --- | --- | --- |
| Como liga | Lê o QR Code com o celular | Cadastro na Meta, sem celular |
| Risco de bloqueio | Existe: a conexão não é oficial | Menor, mas a Meta também restringe quem descumpre as políticas |
| Custo | Só o servidor | Tarifa da Meta por conversa iniciada pela empresa |
| Mensagem depois de 24 h sem resposta | Envia texto livre | Só com **modelo aprovado** (HSM) |
| Botões no Salesbot | Depende da versão do WhatsApp do cliente | Botões e listas nativos |

> **Situação:** a integração oficial vem do Chatwoot e está pronta no EIXO, mas
> **ainda não foi validada com um número real**. Na primeira conexão, siga este
> roteiro e anote o que for diferente.

Endereço usado nos exemplos: `https://app.eixocrm.cv`. Troque pelo seu.

## 1. O que preparar na Meta

1. Um **portfólio empresarial** (Business Manager) verificado, em
   <https://business.facebook.com>.
2. Em <https://developers.facebook.com/apps>, **Criar aplicativo** › tipo
   **Empresa** › adicionar o produto **WhatsApp**.
3. Em **WhatsApp › Configuração da API**:
   - adicione o número da empresa (ele **não pode** estar em uso no aplicativo
     WhatsApp comum ao mesmo tempo, a não ser no modo "coexistência");
   - anote o **ID do número de telefone** (Phone Number ID) e o **ID da conta do
     WhatsApp Business** (WABA ID).
4. Gere um **token permanente**: em **Configurações do negócio › Usuários do
   sistema**, crie um usuário do sistema *Administrador*, atribua a ele o
   aplicativo e a conta do WhatsApp, e gere o token com as permissões
   `whatsapp_business_messaging` e `whatsapp_business_management`.
   O token temporário da tela de testes expira em 24 h: não use em produção.
5. Em **Configurações do app › Básico**, anote a **Chave secreta do aplicativo**
   (App Secret). O EIXO usa essa chave para conferir que cada webhook veio
   mesmo da Meta.

## 2. Cadastro com um clique (opcional)

O cadastro manual abaixo basta. O cadastro com um clique (*Embedded Signup*),
em que o cliente conecta o próprio número pela janela da Meta, exige aprovação
adicional da Meta e é configurado em Super Admin › **Configurações** ›
**WhatsApp Embedded** (App ID, App Secret e Configuration ID).

## 3. Criar a caixa de entrada

**Configurações › Caixas de entrada › Adicionar › WhatsApp › WhatsApp Cloud**:

| Campo | O que colocar |
| --- | --- |
| Número de telefone | O número com DDI, por exemplo `+5561999998888` |
| Phone Number ID | Passo 1.3 |
| Business Account ID | WABA ID, passo 1.3 |
| Chave da API | O token permanente do passo 1.4 |
| App Secret | A chave secreta do aplicativo, passo 1.5 (confere a assinatura dos webhooks) |

Ao salvar, o EIXO confere o token na Meta (se o token ou os IDs estiverem
errados, aparece o erro na hora) e tenta assinar o webhook sozinho.

## 4. Webhook (se a assinatura automática não funcionar)

A tela final da criação, e depois **Configurações da caixa › Configuração**,
mostram a **URL do webhook** e o **token de verificação**. No painel da Meta,
**WhatsApp › Configuração › Webhook**:

- URL de callback: `https://app.eixocrm.cv/webhooks/whatsapp/+5561999998888`
  (o número da caixa, com `+`);
- Token de verificação: o que o EIXO mostrou;
- Assine o campo `messages`.

## 5. Modelos de mensagem (HSM)

A Meta só deixa a empresa escrever primeiro, ou depois de 24 h sem resposta do
cliente, com um **modelo aprovado**. Crie os modelos no **Gerenciador do
WhatsApp** da Meta; o EIXO sincroniza a lista sozinho (a cada poucos minutos) e
eles aparecem:

- no envio de mensagem da conversa (botão de modelos);
- nas **automações**, pela ação "Enviar modelo do WhatsApp".

Dentro da janela de 24 h, o Salesbot e os atendentes mandam texto livre,
botões e listas normalmente.

## 6. Salesbot no WhatsApp oficial

- Botões: até **3** opções viram botões; com mais de 3 (ou com descrição), viram
  uma **lista**. O título do botão é cortado em 20 caracteres e o da lista em
  24; escreva opções curtas ("Até R$ 1.000").
- A resposta do cliente volta como o título do botão; o EIXO converte para o
  **valor** configurado na opção, então o "se" do fluxo funciona igual ao do
  chat do site. O cliente também pode responder com o número da opção.
- Botão com link não existe no WhatsApp: o EIXO coloca o link no texto da
  mensagem e deixa só os botões de resposta.

## Problemas comuns

| Sintoma | Causa provável |
| --- | --- |
| Erro ao salvar a caixa | Token temporário vencido, ou Phone Number ID de outra WABA |
| Mensagens do cliente não chegam | Webhook não assinado em `messages`, ou URL com o número errado |
| Webhook rejeitado (401) | App Secret da caixa diferente do aplicativo que envia o webhook |
| "Re-engagement message" / erro 131047 | Passaram 24 h: use um modelo aprovado |
| Erro 131009 em botões | Opção com texto longo demais (o EIXO já corta; confira modelos antigos) |
