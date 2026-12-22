# Aceite do copiloto por teclado e com o Narrador

Use um atendimento de homologação com dados fictícios e provedor simulado.
O responsável prepara conversas para pedir e editar uma sugestão, descartar
outra, simular a chegada de nova mensagem durante a revisão e observar um
bloqueio de geração. Faça o roteiro com uma
pessoa sem perfil técnico. Os rótulos em inglês são os do cenário de teste.

1. **Pedir e entender.** Sem o mouse, use Tab até **Request suggestion** e
   pressione Enter. Observe se fica claro quando a resposta está sendo
   preparada. Quando ficar pronta, explique o que o sistema ofereceu e se
   você esperaria que o cliente já tivesse recebido uma mensagem.
2. **Revisar e aprovar.** Pressione Enter em **Edit**, altere uma palavra e
   confirme se consegue chegar a **Send reply** com Tab. Envie pelo teclado.
   Confira uma única mensagem no atendimento e uma confirmação de envio.
   Use Shift+Tab e Tab para verificar se o foco continua utilizável.
3. **Descartar uma sugestão.** Em outro atendimento, use Tab até **Discard**
   e pressione Enter. Confira se a sugestão deixa de estar disponível para
   envio, se nenhuma mensagem saiu e se consegue pedir outra sugestão ou
   continuar no compositor normal pelo teclado.
4. **Entender um conflito.** Em outro atendimento, comece a revisar. Peça
   ao responsável para simular uma nova mensagem antes da aprovação. Tente
   enviar. Confira se a sugestão antiga fica indisponível, se a mensagem
   não sai e se Tab alcança **Request new suggestion**. Diga com suas
   palavras por que o envio foi bloqueado e o que faria a seguir.
5. **Entender um bloqueio.** Na conversa preparada para este caso, peça
   uma sugestão e aguarde o estado de bloqueio. Explique o que faria a
   seguir e verifique se consegue digitar no compositor normal.
6. **Ouvir com o Narrador do Windows.** Ligue-o com **Windows + Ctrl +
   Enter**. Repita os passos de aprovação e conflito. Anote as palavras
   que ouviu, quantas vezes a mensagem de conflito foi anunciada e onde
   ficou o foco. Use o mesmo atalho para desligar o Narrador quando terminar.

O aceite pede que a pessoa entenda quando a resposta está em preparação,
quando só está pronta para revisão, se foi enviada e como recuperar um
rascunho obsoleto ou continuar manualmente. Um acionamento de aprovação
produz um envio. O descarte e o conflito produzem zero. O teclado deve permitir concluir
os fluxos e sair do painel. No teste auditivo, registre se a instrução de
pedir nova sugestão foi ouvida uma vez e se a confirmação foi perceptível.

**Registro da sessão**

Anote a data, o código da pessoa avaliadora e o navegador usado. Marque
cada passo como concluído, não concluído ou não executado. Registre as
palavras que a pessoa usou para explicar o estado e, no teste com Narrador,
a frase ouvida, o número de anúncios e onde o foco ficou. Entregue a tabela
ao responsável pela homologação.

| Passo | Consegui concluir? | Entendi o estado ou a ação? | O que vi ou ouvi? |
| --- | --- | --- | --- |
| Pedir e entender | | | |
| Revisar e aprovar | | | |
| Descartar | | | |
| Entender um conflito | | | |
| Entender um bloqueio | | | |
| Narrador | | | |

O responsável pode reproduzir sucesso e conflito no componente local
isolado gravado em `tmp/p1-final-evidence/a11y-dist`, servido via HTTP
local com `?mode=sent` e `?mode=stale`. Para geração, bloqueio e edição no
contexto do atendimento, use a conta de homologação com transporte simulado.
