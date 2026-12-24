# Telas de acesso e uso responsável do WhatsApp

**Situação em 24/12/2026:** pronto no branch `feat/login-e-whatsapp-responsavel`, em PR de rascunho. Não
está em produção. A versão no ar continua sendo a 0.8.0-beta.21, com a IA em pausa.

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
sem conta. O cadastro com um e-mail já usado responde como um novo e envia ao dono um link para criar uma
nova senha. A recuperação já se comportava assim, e o texto da tela agora também.

## O que mudou no WhatsApp

Uso e regras: [CONECTAR_WHATSAPP_QR_CODE.md](CONECTAR_WHATSAPP_QR_CODE.md) e
[WHATSAPP_CONSENTIMENTO_E_CONTROLES.md](WHATSAPP_CONSENTIMENTO_E_CONTROLES.md).

| Peça | Onde |
|---|---|
| Portão de toda mensagem | `Outreach::MessageGate`, chamado em `SendReplyJob` |
| Portão das campanhas | `Outreach::CampaignGate` |
| Limites, com trava por canal | `Outreach::ChannelRules` |
| Falhas seguidas e alertas | `Outreach::DeliveryMonitor`, `Outreach::Alert`, `Outreach::ConnectionAlertJob` |
| Consentimento | `Contacts::ConsentRecorder` (única forma de mudar), `Contacts::OptOutDetector` |
| Tabelas | `inbox_outreach_policies`, `outreach_dispatches`, `contact_communication_preferences`, `contact_consent_events` |

![Estado da conexão, com dados fictícios](media/login-whatsapp/estado-da-conexao.jpg)

**Decisões**

- Os padrões não mudam o que já funciona: sem limites, sem horário e sem exigir consentimento. A única
  regra ligada é a pausa após cinco falhas seguidas.
- Não há disfarce de automação, espera "humana", aquecimento de número nem nota de risco.
- Com acesso recusado (403), o EIXO pausa e orienta. Ele não oferece ler o QR Code de novo.

## Limites conhecidos

- Nada foi testado com número real. Os testes usam provedores simulados.
- As credenciais dos canais ficam em texto no banco, como já era. Cifrá-las exige uma migração própria.
- A pesquisa de satisfação por modelo aprovado não entra nas contagens.
- O tempo de resposta do login ainda pode variar entre e-mail com e sem conta, como antes.

## Plano de publicação

Depende de autorização. Segue [PUBLICACAO.md](PUBLICACAO.md).

1. Revisar e aprovar o PR com a CI verde.
2. Escolher a versão. As betas 22, 23 e 24 estão em PRs separados; se uma delas entrar antes, atualizar este
   branch e repetir os testes. As duas migrações só criam tabelas e não conflitam.
3. Backup do banco e ensaio da migração em uma cópia. Ela só cria quatro tabelas vazias.
4. Conferir se o SMTP envia, para os alertas chegarem.
5. Publicar a imagem e rodar a migração.
6. Conferir: entrar e recuperar senha; aba **Conexão e envios** de um canal; um contato fictício com recusa
   não recebe automação; um atendente responde normalmente.
7. **Volta atrás:** retornar à imagem anterior. As tabelas novas podem ficar; a versão anterior as ignora.
8. Depois de no ar, rodar `deploy/encerrar-publicacao.sh` e só então publicar
   [a página do site](rascunhos/site-boas-praticas-whatsapp.md).
