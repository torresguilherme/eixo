# Ligar Facebook, Instagram e TikTok no EIXO

Na tela **Configurações › Caixas de Entrada › Adicionar**, os canais Facebook,
Instagram e TikTok aparecem apagados, com o aviso "Ainda não disponível", até
que o administrador do servidor conecte um aplicativo de cada plataforma. Isso é
feito **uma vez só, para todo o EIXO**. Depois disso, cada empresa conecta a
própria página ou perfil com alguns cliques.

Por que não vem ligado: a Meta e o TikTok só entregam mensagens para
aplicativos cadastrados e aprovados por eles, em nome de quem opera o servidor.
Não existe um aplicativo "padrão" que funcione para todos.

Endereço usado nos exemplos: `https://app.eixocrm.cv`. Troque pelo seu.

## 1. Criar o aplicativo na Meta (Facebook e Instagram)

1. Entre em <https://developers.facebook.com/apps> com a conta que administra a
   página da empresa e clique em **Criar aplicativo**.
2. Tipo de uso: **Outro** › tipo **Empresa**. Vincule ao portfólio empresarial
   (Business Manager) da empresa.
3. No painel do aplicativo, adicione os produtos:
   - **Messenger** (para o Facebook);
   - **Instagram** › "API com login do Instagram" (para o Instagram).
4. Em **Configurações do app › Básico**:
   - Domínios do app: `app.eixocrm.cv`;
   - URL da Política de Privacidade e dos Termos (obrigatórias para publicar);
   - anote o **ID do aplicativo** e a **Chave secreta do aplicativo**.
5. Em **Login do Facebook › Configurações**, em "URIs de redirecionamento do
   OAuth válidos", coloque `https://app.eixocrm.cv/`.
6. No produto **Instagram**, em "Configurar login comercial do Instagram", use
   como URL de redirecionamento `https://app.eixocrm.cv/instagram/callback` e
   anote o **ID do app do Instagram** e a **chave secreta do Instagram**.

### Apps novos (tipo Empresa): Login do Facebook para Empresas

Apps criados hoje na Meta são do tipo **Empresa** e só aceitam o *Login do
Facebook para Empresas*. Sem a configuração abaixo, o botão "Continuar com
Facebook" do EIXO volta com "Algo deu errado, por favor, atualize a página".

1. **Login do Facebook para Empresas › Configurações**: ligue "Entrar com o SDK
   do JavaScript", coloque `https://app.eixocrm.cv/` em "URIs de
   redirecionamento do OAuth válidos" e em "Domínios permitidos para o SDK do
   JavaScript".
2. **Login do Facebook para Empresas › Configurações › Criar configuração**:
   variação *Geral*, token *Token de acesso do usuário*, permissões
   `business_management`, `pages_manage_metadata`, `pages_messaging` e
   `pages_show_list`. Anote a **identificação da configuração**.
3. No Super Admin, aba **Facebook**, preencha **ID de configuração do Login do
   Facebook para Empresas** com esse número.
4. **Instagram:** em **Casos de uso › Instagram › Configuração da API com login
   unificado**, registre `https://app.eixocrm.cv/instagram/callback` e crie a
   configuração sugerida. No Super Admin, aba **Instagram**, escolha
   "Login unificado" e preencha o ID do app, a chave secreta e o ID dessa
   configuração.

### Testar antes da aprovação da Meta

Enquanto o app está **em desenvolvimento**, a Meta só entrega ao EIXO mensagens
de contas com função no app. Para testar o Instagram:

1. Em **Funções do app › Funções › Adicionar pessoas**, escolha **Testador do
   Instagram** e informe o usuário que vai mandar a DM de teste.
2. Esse usuário aceita o convite em `https://www.instagram.com/accounts/manage_access/`,
   aba **Convites de testador**. Não chega notificação: é preciso abrir a tela.
3. Mande a DM desse perfil para a conta conectada. Ela aparece no EIXO em
   segundos, e a resposta enviada pelo EIXO chega no Instagram.

Para atender qualquer cliente, envie o app para a **Análise de App** pedindo
acesso avançado a `instagram_manage_messages` e `pages_messaging`, e publique-o.

## 2. Colocar as chaves no EIXO

Entre como Super Admin em `https://app.eixocrm.cv/super_admin` ›
**Configurações do app**.

Aba **Facebook**:

| Campo | O que colocar |
| --- | --- |
| Facebook App ID | ID do aplicativo (passo 1.4) |
| Facebook App Secret | Chave secreta do aplicativo (passo 1.4) |
| Facebook Verify Token | Uma senha longa inventada por você (guarde) |
| Instagram Verify Token | Outra senha longa inventada por você (guarde) |

Aba **Instagram**: Instagram App ID e Instagram App Secret (passo 1.6).

Salve. O aviso "Ainda não disponível" some na hora.

## 3. Avisar a Meta para onde mandar as mensagens (webhooks)

No painel do aplicativo da Meta:

- **Messenger › Webhooks**: URL `https://app.eixocrm.cv/bot`, token = o
  *Facebook Verify Token* do passo 2. Assine `messages`, `messaging_postbacks`,
  `message_deliveries`, `message_reads` e `message_echoes`.
- **Instagram › Webhooks**: URL `https://app.eixocrm.cv/webhooks/instagram`,
  token = o *Instagram Verify Token* do passo 2. Assine `messages`,
  `messaging_seen` e `message_reactions`.

A Meta testa o endereço na hora: se aparecer erro, confira se o token é
idêntico ao salvo no EIXO.

## 4. Testar e pedir aprovação

- Enquanto o aplicativo está em **modo de desenvolvimento**, só funciona com
  pessoas cadastradas como administradoras ou testadoras do aplicativo. Use esse
  período para conectar uma página de teste e trocar mensagens.
- Para atender qualquer cliente, envie o aplicativo para **Análise do app** pedindo
  as permissões `pages_messaging`, `pages_manage_metadata`,
  `pages_show_list`, `instagram_business_basic` e
  `instagram_business_manage_messages`. A Meta pede um vídeo curto mostrando a
  conexão e uma resposta enviada pelo EIXO. A análise costuma levar de alguns
  dias a duas semanas.
- A empresa precisa ter o portfólio empresarial **verificado** pela Meta.

Depois de aprovado, mude o aplicativo para **Ao vivo**.

## 5. TikTok (opcional)

Crie um aplicativo em <https://developers.tiktok.com>, com a URL de
redirecionamento `https://app.eixocrm.cv/tiktok/callback`, e preencha a aba
**TikTok** do Super Admin (TikTok App ID e App Secret). O TikTok também exige
análise antes de liberar mensagens de qualquer cliente.

## Problemas comuns

| Sintoma | Causa provável |
| --- | --- |
| Canal continua apagado | Chave salva na aba errada, ou página aberta antes de salvar (recarregue) |
| Janela da Meta fecha com erro de domínio | Falta `app.eixocrm.cv` em "Domínios do app" |
| Conecta, mas não chegam mensagens | Webhook não assinado, ou aplicativo ainda em desenvolvimento e o cliente não é testador |
| Mensagem do cliente chega, resposta não sai | Passaram mais de 24 h desde a última mensagem do cliente (regra da Meta) |
