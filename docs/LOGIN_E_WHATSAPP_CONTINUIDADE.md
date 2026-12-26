# Telas de acesso e uso responsável do WhatsApp

**Situação verificada em 26/12/2026.** A API pública informa **0.8.0-beta.25**. A tag existe e a
Release correspondente ainda não aparece no GitHub. A beta.26 segue como candidata local.
O estado do serviço e o plano de divulgação estão no [relatório de fechamento](FECHAMENTO_PRONTIDAO_COMERCIAL_BETA_26.md).

As betas 22 (PR #63), 23 (PR #65) e 24 (PR #66) são da IA, seguem em rascunho e não fazem parte desta versão:
nenhum commit delas está aqui.

## O que mudou no acesso

![Antes e depois](media/login-whatsapp/login-antes-depois.jpg)

- **Composição dividida** a partir de 1024 px: o formulário fica direto na página e, ao lado, uma frase
  e uma tela real do produto com dados fictícios. A opção só com o formulário centralizado deixava a tela
  vazia no computador; ela é usada abaixo de 1024 px, onde o formulário é o que importa.
- Saíram o cartão com sombra, a lista de recursos com ícones, a marca-d'água e a foto do cadastro.
- Entrar, criar conta, recuperar senha, criar nova senha, confirmar e-mail, SSO e verificação em duas
  etapas usam a mesma estrutura (`v3/components/Layout/AuthLayout.vue`).
- Erros aparecem junto ao campo ou acima do botão, e o cursor vai para o primeiro campo com problema.
- Os campos informam ao gerenciador de senhas o que são, e o preenchimento automático é legível no escuro.
- Google, SSO e cadastro só aparecem quando configurados.

**Contas não reveladas.** Senha errada dá a mesma resposta para conta confirmada, conta pendente e e-mail
sem conta. O login sem conta também executa a verificação de senha. O cadastro com um e-mail já usado responde como um novo e envia ao dono um link para criar uma
nova senha. A recuperação já se comportava assim, e o texto da tela agora também.

**Link de confirmação.** Vale três dias. Vencido, trocado ou já usado, a tela diz o que houve e oferece o
próximo passo. Sem conexão, ela não culpa o link.

![Estados do link de confirmação](media/login-whatsapp/confirmacao-de-email.jpg)

## O que mudou no WhatsApp

Uso e regras: [CONECTAR_WHATSAPP_QR_CODE.md](CONECTAR_WHATSAPP_QR_CODE.md) e
[WHATSAPP_CONSENTIMENTO_E_CONTROLES.md](WHATSAPP_CONSENTIMENTO_E_CONTROLES.md).

| Peça | Onde |
|---|---|
| Portão de toda mensagem | `Outreach::MessageGate`, chamado em `SendReplyJob` |
| Portão das campanhas e da pesquisa por modelo | `Outreach::CampaignGate`, `CsatSurveyService` |
| Limites, com trava por canal | `Outreach::ChannelRules` |
| Resultado do envio e motivo da falha | `Outreach::Delivery`, `Outreach::FailureKind` |
| Falhas seguidas e alertas | `Outreach::DeliveryMonitor`, `Outreach::Alert`, `Outreach::ConnectionAlertJob` |
| Consentimento | `Contacts::ConsentRecorder` (única forma de mudar), `Contacts::OptOutDetector` |
| Tabelas | `inbox_outreach_policies`, `outreach_dispatches`, `contact_communication_preferences`, `contact_consent_events` |

![Estado da conexão, com dados fictícios](media/login-whatsapp/estado-da-conexao.jpg)

**Decisões**

- Os padrões não mudam o que já funciona: sem limites, sem horário e sem exigir consentimento. A única
  regra ligada é a pausa após cinco falhas seguidas.
- Não há disfarce de automação, espera "humana", aquecimento de número nem nota de risco.
- Com acesso recusado (403), o EIXO pausa e orienta. Ele não oferece ler o QR Code de novo.

## Credenciais

A cifra dos campos cobertos usa Active Record Encryption com as chaves fora do banco. A gravação cifrada
exige ativação separada e consta como desligada no registro do deploy da beta.25. As telas de configuração
recebem a máscara desses campos. [Escopo e ativação](CRIPTOGRAFIA_CREDENCIAIS.md).

## Guia de boas práticas

| Onde | Situação |
|---|---|
| Conexão por QR Code, aba **Conexão e envios** e menu do perfil | Pronto |
| [Documentação pública](CONECTAR_WHATSAPP_QR_CODE.md) | Pronto |
| Site | [Página](../public/landing/boas-praticas-whatsapp/index.html), publicada junto com a versão |
| Central de Ajuda | Não se aplica: no EIXO ela pertence a cada empresa e mostra os artigos dela aos clientes. Não existe uma central do próprio EIXO |

## Limites conhecidos

- Nada foi testado com número real. Os testes usam provedores simulados.
- Meta, Twilio e 360dialog não informam se a sessão está ativa. "Entregue" depende do aviso do provedor.
- Recuperar senha e reenviar confirmação levam de 4 a 6 ms a mais quando há conta. A diferença fica dentro da
  oscilação da rede, e cada endereço IP pode tentar cinco vezes a cada 30 minutos.
- Tokens de API das pessoas e o token do aviso de Pix continuam em texto no banco, porque a busca é feita
  por eles.
- O cadastro com e-mail já usado responde igual, mas mais rápido do que criar uma conta.
