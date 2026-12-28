# Acesso e SMTP da candidata beta.26

O SMTP continua bloqueando a entrada de empresas piloto. O registro da beta.25 informa ausência de SMTP na instância hospedada. O ensaio abaixo usou somente uma rede Docker interna com PostgreSQL, Redis, Rails, worker Sidekiq e um servidor de captura. Os destinatários eram fictícios, em domínios reservados `.test`.

## Resultados de laboratório

| Fluxo | Resultado observado |
| --- | --- |
| Instalação em base nova | O formulário criou a titular e a empresa fictícia. O navegador chegou ao login. |
| Cadastro web | Com a opção ligada só nesta base, o Chromium mostrou a confirmação genérica. O worker entregou a mensagem de confirmação à captura e o link abriu a conta fictícia. |
| Convite e aceite | O artefato local `invite-acceptance-result.json` registra convite capturado e aceito. `invitation-result.json` registra o primeiro login com senha. A entrega foi na captura isolada. |
| Primeiro login com senha | O login abriu o onboarding da empresa e a tela exibiu o e-mail verificado. [Captura](capturas/acesso-beta26/primeiro-login-1260.png). |
| Recuperação e redefinição | O formulário entregou a mensagem por Sidekiq, o link abriu a tela de nova senha e a redefinição abriu a sessão. [Captura](capturas/acesso-beta26/redefinicao-390.png). |
| Alerta administrativo | A chamada de laboratório à rotina de pausa entregou o aviso sobre a caixa fictícia. |
| Notificação operacional | A notificação de atribuição entregou uma mensagem ao responsável fictício. |
| Termos e privacidade | A configuração padrão levou os dois links ao repositório. Os dois endereços de publicação indicados abaixo responderam com HTTP 200. A instalação hospedada ainda precisa apontar para os documentos. |

As capturas mostram telas após a navegação. Relatórios omitiram conteúdos brutos de e-mails e links temporários. Expiração de sessão, reenvio de confirmação, entrega externa e autenticação real do servidor SMTP continuam pendentes.

## Configuração para homologação do piloto

Rails usa as variáveis `SMTP_*` da instalação ou os valores de Super Admin → Configurações → SMTP. Com o servidor definido no Super Admin, os ajustes salvos têm precedência sobre a configuração de ambiente na preparação de cada e-mail. A tela de primeiros passos e o reenvio de avisos de exportação agora usam a mesma resolução de SMTP dos mailers.

1. Identificar se o proprietário já dispõe de relay SMTP no provedor de e-mail do domínio, no serviço da VPS ou em um relay administrado autorizado. Usar a opção sem custo adicional que já permita o remetente do projeto. São necessários host, porta, modo TLS e um endereço de remetente autorizado. Obter domínio HELO e credencial dedicada somente quando o servidor exigir. Se o provedor exigir validação de DNS, pedir ao proprietário os registros exatos e autorização de alteração para o domínio escolhido.
2. Configurar `MAILER_SENDER_EMAIL`, `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_DOMAIN`, `SMTP_ENABLE_STARTTLS_AUTO` e `SMTP_OPENSSL_VERIFY_MODE` conforme o provedor. Configurar `SMTP_USERNAME`, `SMTP_PASSWORD` e `SMTP_AUTHENTICATION` se houver autenticação. Para TLS implícito, revisar também `SMTP_SSL` e `SMTP_TLS` na configuração de ambiente. Usar verificação de certificado e colocar as credenciais no ambiente protegido dos serviços web e worker enquanto a etapa 2 estiver desligada. Conferir que valores anteriormente gravados no Super Admin não sobrescrevem a configuração pretendida.
3. Conferir `FRONTEND_URL` e `ENABLE_ACCOUNT_SIGNUP=false` na configuração efetiva. Na instalação hospedada, definir `TERMS_URL` para `https://eixocrm.cv/termos/` e `PRIVACY_URL` para `https://eixocrm.cv/privacidade/`. Instalações próprias devem configurar seus documentos aplicáveis.
4. Depois de autorizados o ambiente do piloto e a caixa controlada pelo proprietário, verificar o recebimento e os links de confirmação, convite, recuperação e redefinição. Simular um alerta administrativo e uma notificação operacional. Correlacionar os envios reais de teste com Sidekiq, classificação da caixa de destino e resposta do provedor. Conferir erros, devoluções e destino dos links. O primeiro cadastro de cliente só pode ocorrer depois desse aceite.

## Relay sem custo adicional

A primeira escolha é o relay transacional já incluído em uma conta da equipe, desde que autorize
o remetente e a autenticação do aplicativo. A VPS tem remetente, porta e STARTTLS configurados.
O host SMTP está ausente no web, no Sidekiq e no Super Admin. As consultas públicas não
encontraram MX, SPF ou DMARC nas localizações verificadas. O seletor DKIM depende do relay.

Se nenhuma conta existente atender, o Brevo Free é uma opção de até 300 envios diários,
incluindo transacionais. O remetente proposto é `notificacoes@eixocrm.cv`, sujeito à validação
do domínio e ao acesso a uma caixa controlada se o provedor solicitar. Perfil preparado:

```dotenv
FRONTEND_URL=https://app.eixocrm.cv
ENABLE_ACCOUNT_SIGNUP=false
MAILER_SENDER_EMAIL=EIXO CRM <notificacoes@eixocrm.cv>
SMTP_ADDRESS=smtp-relay.brevo.com
SMTP_PORT=465
SMTP_AUTHENTICATION=login
SMTP_USERNAME=<login SMTP do painel>
SMTP_PASSWORD=<chave SMTP do cofre>
SMTP_DOMAIN=eixocrm.cv
SMTP_TLS=true
SMTP_SSL=false
SMTP_ENABLE_STARTTLS_AUTO=false
SMTP_OPENSSL_VERIFY_MODE=peer
```

Aplicar o mesmo perfil no web e no Sidekiq pelo ambiente protegido. Para TLS implícito em 465,
conferir que o Super Admin está sem host salvo, pois a configuração salva tem precedência e
usa STARTTLS. Conferir certificado e SNI antes de autenticar. Depois de autorização, usar apenas
a caixa controlada para testar convite, confirmação, recuperação, redefinição e o primeiro login.
Conferir entrega, validade dos links e `Authentication-Results`.

No DNS em Hola.cv, usar os valores do painel para prova de domínio, seletores DKIM e um
único TXT `_dmarc.eixocrm.cv`, inicialmente em monitoramento (`p=none`). Validar alinhamento
DKIM/DMARC com From. O Brevo compartilhado trata SPF no próprio domínio de retorno. Se o
relay existente exigir SPF próprio, integrar a autorização indicada em um único registro
no domínio do envelope. MX serve ao recebimento e depende da estratégia da caixa controlada.

[Plano gratuito](https://help.brevo.com/hc/en-us/articles/208589409-About-Brevo-s-pricing-plans) ·
[SMTP](https://help.brevo.com/hc/en-us/articles/7924908994450-Send-transactional-emails-using-Brevo-SMTP) ·
[DKIM e DMARC](https://help.brevo.com/hc/en-us/articles/12163873383186-Authenticate-your-domain-with-Brevo-Brevo-code-DKIM-DMARC).

## Cadastro e privacidade da resposta

A revisão `9463951439` valida o formulário público e devolve a mesma resposta, sem sessão,
para e-mails novos e cadastrados. O HTTP publica o mesmo job, com conteúdo cifrado e validade
de 30 minutos, e o Sidekiq consulta o usuário, grava a conta ou enfileira recuperação. Os
caminhos autenticado, API-only explícito e Shopify autorizado seguem síncronos. A fumaça da
imagem confirmou cadastro sem sessão, confirmação capturada, login e recuperação de endereço
já cadastrado. A proteção remove a consulta de identidade e as gravações diferenciais da
requisição. Uma medição de latência sob carga representativa ainda integra o aceite de
eventual abertura. O cadastro público e a entrega externa seguem bloqueados na hospedagem.
