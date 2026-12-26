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

## Cadastro e privacidade da resposta

O cadastro web agora usa a mesma resposta sem sessão para e-mails novos e já cadastrados, inclusive quando a capitalização muda. Ambos passam pelo trabalho de derivação de senha e validam os campos enviados. Um endereço novo recebe a confirmação. Um endereço existente recebe instruções para recuperar o acesso. Essa equivalência de trabalho cobre a derivação de senha. O cadastro e a recuperação ainda executam gravações e enfileiramentos distintos, por isso falta uma medida representativa da latência de ponta a ponta antes de abrir o cadastro.

O cadastro anônimo no endpoint v2 ficou restrito a instalações com modo API-only explícito. Usuários autenticados e instalações que já usam modo API-only mantêm o fluxo de criação. O caminho especial Shopify valida a autorização de instalação antes de processar o endereço informado.

O ensaio de e-mail não habilitou o cadastro público hospedado nem usou SMTP externo.
