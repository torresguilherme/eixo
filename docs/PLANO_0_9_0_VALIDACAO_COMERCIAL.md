# Plano da 0.9.0 — validação comercial

Este é um plano, não uma implementação (Plano A). Ele parte da beta.21 e
organiza a primeira validação do EIXO com empresas reais. Nada daqui
começa sem aprovação do responsável. O P2 do Agente de IA continua fora
do escopo.

## Objetivo

Descobrir, com uso real e acompanhado, se o EIXO ajuda pequenas empresas
brasileiras a sair do atendimento até o dinheiro recebido: conversa,
negociação, proposta, Pix e Financeiro. E descobrir o que as impede de
usar o produto sozinhas.

A Fase 5 foi avaliada só por heurística, com empresas fictícias. A 0.9.0
existe para substituir essas notas por evidência de uso.

## O que mudou com a beta.21

- **Financeiro:** no onboarding, o administrador define quem vê, cria, confirma e
  corrige lançamentos. Sem isso, os agentes não têm acesso.
- **Valores:** mostrar logo no começo que o campo preenche pelos centavos. Contar
  quantas pessoas erram na primeira semana.
- **Webhooks e n8n:** a tela mostra a última entrega e o motivo da falha; usar no
  suporte e no monitoramento.
- **Agente de IA:** só modo sugestão, numa empresa por vez e com decisão explícita.
  O automático segue o [Plano B](PLANO_CONFIABILIDADE_IA.md).
- **Indicadores novos:** lançamentos corrigidos depois de confirmados, estornos e,
  onde houver IA, sugestões enviadas sem edição.

## 1. Perfil das primeiras empresas

- **Quantidade:** de 3 a 5 empresas, para que cada uma tenha
  acompanhamento próximo.
- **Porte:** de 1 a 10 pessoas usando o sistema. Pelo menos uma deve ser
  de uma pessoa só (autônomo) e uma de 4 a 10 pessoas, para exercitar
  equipes e permissões.
- **Segmentos:** ao menos dois dos pacotes que já existem: serviços
  (agência, consultoria), varejo ou comércio com catálogo, e clínica ou
  estética com Consultas.
- **Requisitos mínimos:**
  - vender por conversa (WhatsApp ou Instagram);
  - emitir propostas;
  - receber por Pix;
  - ter uma pessoa responsável pelo piloto, disponível para uma conversa
    por semana.
- **Fora do primeiro grupo:**
  - empresas que dependem de integração ainda não validada em produção,
    como Messenger ou um banco específico;
  - empresas que exigem o Agente de IA respondendo sozinho;
  - empresas com mais de 10 usuários.

## 2. Onboarding

- Uma sessão guiada de 45 minutos por empresa, gravada só com
  autorização.
- A empresa faz o caminho sozinha, e a equipe do EIXO apenas observa e
  anota onde ela trava.
- Roteiro, seguindo o guia que já existe no produto:
  1. Criar a conta.
  2. Escolher o segmento.
  3. Conectar um canal.
  4. Cadastrar o primeiro contato.
  5. Abrir uma negociação.
  6. Enviar uma proposta.
  7. Gerar uma cobrança Pix.
  8. Ver o lançamento no Financeiro.
- Ao fim da sessão, registrar:
  - o tempo até a primeira negociação, até a primeira proposta e até a
    primeira cobrança;
  - cada ponto em que foi preciso ajuda.

## 3. Configuração inicial

Fica com a equipe do EIXO, porque depende de credenciais da empresa:

- domínio e e-mail de envio;
- conexão do WhatsApp ou do Instagram, feita pela própria empresa com a
  conta dela, na presença da equipe;
- chave Pix e dados do recebedor;
- importação de contatos (CSV), se a empresa tiver base;
- usuários, papéis (administrador ou agente) e visibilidade "cada agente
  vê as suas".

Pré-requisitos antes da primeira empresa:

- a política de backup da produção revista, com teste de restauração
  documentado;
- um termo de uso e de privacidade do piloto (LGPD) aprovado pelo
  responsável;
- o Agente de IA segue pausado, salvo decisão explícita por empresa.

## 4. Suporte

- **Canal único de suporte:** um grupo ou número dedicado por empresa,
  com resposta em até 4 horas úteis no piloto.
- **Registro:** cada pedido vira um item com empresa, tela, o que a
  pessoa tentou, o que aconteceu, gravidade (P0 a P3) e se foi dúvida,
  defeito ou pedido de funcionalidade.
- **Defeitos graves:**
  - P0 (perda de dado, cobrança errada ou acesso indevido): resposta
    imediata, correção ou rollback no mesmo dia;
  - P1: correção na versão seguinte.
- **Sem acesso aos dados reais da empresa** sem pedido e registro. A
  equipe usa a conta da empresa só com ela presente ou com autorização
  escrita.

## 5. Coleta de feedback

- Uma conversa semanal de 30 minutos com o responsável de cada empresa.
- Questionário curto quinzenal:
  - nota de 0 a 10 para "o quanto o EIXO ajudou a vender e a receber";
  - "o que você quase desistiu de fazer";
  - "o que você faz fora do EIXO que deveria estar nele".
- Observação de uso: uma sessão de 20 minutos por mês em que a pessoa
  usa o sistema no próprio trabalho e narra o que faz.
- Tudo é registrado separando o que a pessoa disse do que foi observado.

## 6. Indicadores de adoção

Medidos por empresa e por semana, a partir dos próprios registros do
sistema e sem ferramenta externa paga:

- **Ativação:** a primeira negociação, a primeira proposta enviada e o
  primeiro Pix gerado em até 7 dias.
- **Uso:** dias por semana com pelo menos um login de cada pessoa;
  conversas respondidas pelo EIXO; negociações criadas e movidas.
- **Valor:**
  - propostas aceitas;
  - Pix pagos e o valor recebido pelo EIXO;
  - lançamentos no Financeiro sem planilha paralela, segundo a própria
    empresa.
- **Retenção:** a empresa ainda usa o sistema na 4ª e na 8ª semana.
- **Esforço:** pedidos de suporte por empresa por semana e a parcela que
  é dúvida (sinal de interface pouco clara).

## 7. Monitoramento de erros

- Revisar diariamente os logs do Rails e do Sidekiq da produção:
  respostas 5xx, jobs que falharam, fila de retentativas e fila de
  descartados.
- Conferir a saúde dos serviços, a memória e a swap da VPS antes e
  depois de cada publicação, como na beta.20.
- Avaliar uma ferramenta de captura de erros do navegador. Usar uma
  gratuita ou auto-hospedada só se o responsável aprovar; nada pago sem
  aprovação.
- Alerta manual: qualquer cobrança Pix com estado inconsistente ou
  webhook recusado vira P0 na hora.

## 8. Identificação de dificuldades

- Cruzar três fontes por semana: suporte, conversa semanal e
  indicadores.
- Uma dificuldade entra na lista quando aparece em pelo menos duas
  empresas ou quando impede a venda ou o recebimento.
- Para cada uma, registrar: tela, tarefa, quantas empresas, frequência,
  se há contorno e o efeito no dinheiro.
- As notas heurísticas da Fase 5 serão comparadas com o que for
  observado, indicando onde a avaliação interna errou.

## 9. Priorização de correções

1. **P0, imediato:** perda ou vazamento de dado, valor ou cobrança
   errados, acesso indevido, sistema fora do ar.
2. **P1, próxima versão:** impede vender, propor ou receber, sem
   contorno.
3. **P2, ciclo seguinte:** atrapalha uma tarefa diária, com contorno.
4. **P3, lista de melhorias:** clareza, visual, conveniência.

Dentro de cada nível, vem primeiro o que afeta mais empresas e o que está
mais perto do dinheiro. Pedidos de funcionalidade nova só entram se
aparecerem em mais de uma empresa e não puderem ser resolvidos com o que
já existe.

Itens técnicos conhecidos que entram nessa fila, sem urgência:

- a atualização do `jwt` 3.3.1 com as gems de integração, que remove a
  exceção temporária até 21/01/2027;
- a paginação por etapa do Funil, hoje em cerca de 2,3 s com 1.500
  negociações no laboratório.

## 10. Critérios para a versão 1.0

A 1.0 só é proposta quando todas as condições abaixo forem verdadeiras:

- pelo menos 3 empresas usaram o EIXO por 8 semanas seguidas no trabalho
  real, com pelo menos uma delas acima de 4 usuários;
- nenhum P0 em aberto e nenhum P0 novo nas últimas 4 semanas;
- nenhum P1 em aberto;
- pelo menos 2 empresas receberam Pix pelo EIXO todas as semanas nas
  últimas 4 semanas;
- a ativação (primeira proposta em até 7 dias) aconteceu sem ajuda da
  equipe em pelo menos 2 empresas;
- o backup e a restauração da produção testados no último mês, e o
  rollback documentado e ensaiado;
- nenhuma exceção de segurança vencida no `.bundler-audit.yml`, e
  nenhum alerta crítico ou alto aberto no `main`;
- os canais usados pelas empresas (WhatsApp e Instagram) validados em
  produção;
- leitor de tela e aparelho físico testados ao menos nos fluxos de
  venda e recebimento, com o resultado registrado.

## Fora do escopo da 0.9.0

- Implementação de funcionalidades novas sem demanda do piloto.
- P2 do Agente de IA e reativação da IA em produção sem decisão por
  empresa.
- Configuração da Meta fora do que cada empresa precisar, sempre com a
  conta dela.
- Contratação de serviços externos ou chamadas pagas sem aprovação.
