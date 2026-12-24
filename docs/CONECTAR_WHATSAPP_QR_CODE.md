# WhatsApp por QR Code (conexão não oficial)

O EIXO recomenda a utilização da API oficial do WhatsApp Business Platform para operações comerciais. Conexões não oficiais podem apresentar instabilidades, desconexões e suspensão do número. Nenhuma configuração elimina completamente esses riscos.

Para a conexão oficial, veja [CONECTAR_WHATSAPP_OFICIAL.md](CONECTAR_WHATSAPP_OFICIAL.md).

## Tipos de conexão no EIXO

| No EIXO | Tipo | Quem fornece |
|---|---|---|
| API oficial da Meta | Oficial | Meta (WhatsApp Cloud API) |
| Twilio e 360dialog | Oficial, por parceiro | Parceiros da Meta. A 360dialog aparece só em canais antigos |
| WhatsApp por QR Code | **Não oficial** | Evolution API, um serviço externo que usa o WhatsApp Web |

A Meta não homologa a conexão por QR Code. O tipo aparece na escolha da conexão e na aba
**Conexão e envios** de cada canal.

![Escolha da conexão, com dados fictícios](media/login-whatsapp/escolha-da-conexao.jpg)

## Riscos

- O WhatsApp pode bloquear ou suspender o número. Não há garantia contra isso.
- A conexão depende do servidor da Evolution e do aparelho. Ela pode cair ou ficar instável.
- O uso pode contrariar os termos do WhatsApp.
- As conversas passam pelo servidor da conexão. Confira se isso atende às regras de privacidade
  da empresa.

## Conectar

1. Em **Configurações → Caixas de entrada → Adicionar → WhatsApp**, escolha **WhatsApp por QR Code**.
2. Leia o aviso, dê um nome ao canal e marque a confirmação. O EIXO guarda quem confirmou e quando.
3. No celular, abra **WhatsApp → Dispositivos conectados** e leia o código.

O endereço e a chave da Evolution ficam no servidor e nunca chegam ao navegador.

## Se a conexão cair

| Estado | O que fazer |
|---|---|
| Reconectando | Aguarde. A conexão tenta voltar sozinha |
| Desconectado | Confira se o celular está ligado e com internet. Se não voltar, leia o QR Code de novo |
| Precisa conectar novamente | Leia o QR Code de novo |
| Acesso recusado pelo WhatsApp | Leia o aviso no aplicativo e peça a análise por lá. Não troque de número nem insista em reconectar |

Os administradores recebem um e-mail quando a conexão fica fora do ar por mais de cinco minutos,
quando a sessão é encerrada e quando o acesso é recusado.

## Boas práticas para conexões não oficiais do WhatsApp

1. **Utilize uma infraestrutura segura.** Mantenha suas conexões em ambientes confiáveis, com credenciais protegidas e acesso restrito às pessoas autorizadas.
2. **Utilize números empresariais legítimos.** Mantenha um número destinado ao atendimento da sua empresa, com informações comerciais verdadeiras e atualizadas.
3. **Identifique sua empresa.** Configure o perfil comercial com nome, fotografia ou logotipo, descrição e informações de contato.
4. **Priorize o atendimento receptivo.** Dê preferência ao atendimento de pessoas que entraram em contato com sua empresa ou solicitaram receber comunicações.
5. **Evite disparos em massa.** Não utilize listas compradas, contatos coletados sem autorização ou mensagens comerciais não solicitadas.
6. **Controle o volume de mensagens.** Configure limites operacionais adequados à capacidade de atendimento da sua equipe. Não existe um volume diário universal que garanta a ausência de bloqueios.
7. **Envie comunicações relevantes.** Utilize mensagens claras, contextualizadas e relacionadas às necessidades do cliente. Identifique comunicações automatizadas quando apropriado.
8. **Respeite a decisão do cliente.** Ofereça uma maneira simples de interromper o recebimento de mensagens comerciais. Respeite imediatamente as solicitações de descadastro.
9. **Organize seus departamentos.** Quando necessário, utilize canais separados para vendas, suporte e financeiro, facilitando a organização do atendimento.
10. **Monitore a conexão.** Acompanhe falhas de envio, desconexões e notificações do provedor. Caso ocorram restrições, suspenda os envios afetados e siga os procedimentos legítimos de recuperação da plataforma.

**Aviso importante.** A utilização de uma conexão não oficial envolve riscos adicionais e pode contrariar os termos do WhatsApp. Os controles operacionais do EIXO ajudam a organizar e monitorar as comunicações, mas não garantem que um número não será bloqueado. Para empresas que dependem do WhatsApp como canal comercial crítico, recomendamos a API oficial.
