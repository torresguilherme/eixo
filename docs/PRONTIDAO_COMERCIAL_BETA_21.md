# Prontidão comercial da beta.21

Situação em 23/12/2026. Candidata **0.8.0-beta.21**, no
[PR #62](https://github.com/torresguilherme/eixo/pull/62). Sem merge, tag,
publicação ou acesso à VPS. A IA continua desligada em produção.

## Resposta curta

CRM, Financeiro e Salesbot podem ir para um piloto acompanhado. **O agente de
IA não pode responder sozinho a clientes**: falta medir o comportamento com um
modelo real. Canais, Pix automático e integrações de terceiros precisam de um
teste com contas reais.

## Classificação

| Área | Estado | Por quê |
|---|---|---|
| CRM | **Pronto para piloto** | Jornadas de venda e continuidade passam no navegador; isolamento entre empresas conferido |
| Atendimento | **Pronto com ressalvas** | Conversas, filtros e isolamento conferidos. WhatsApp e Instagram não foram testados nesta versão com número real |
| Financeiro | **Pronto para piloto** | Permissões no servidor, histórico, estorno e migração testados. Agentes perdem o acesso até alguém conceder: avisar antes |
| Pix | **Pronto com ressalvas** | Cobrança e baixa manual prontas. A baixa automática **depende de validação externa** com um banco |
| Salesbot | **Pronto com ressalvas** | O desenho é o que executa. Não há rascunho: salvar um fluxo ativo vale na hora |
| IA, modo sugestão | **Dependente de validação externa** | Uma pessoa revisa cada texto, mas a qualidade com modelo real não foi medida |
| IA, modo automático | **Não pronto** | Falta a avaliação real. O filtro de texto barrou 44 de 60 frases indevidas |
| Integrações | **Pronto com ressalvas** | Webhooks, n8n, API e planilhas prontos. As demais dependem de credenciais reais |
| Administração | **Pronto com ressalvas** | Contas, suspensão e permissões prontas. Ações do superadministrador só no log, sem tela |

## Os 18 pontos

| # | Ponto | Situação |
|---|---|---|
| 1 | Candidata | Branch `feat/homologacao-comercial-f5-8`, PR em rascunho |
| 2 | CI remota | Ver [CI](#ci) |
| 3 | Permissões financeiras | Cinco permissões por agente, aplicadas no servidor |
| 4 | Isolamento das conversas | Todas as rotas de conversa testadas como agente de fora e como outra empresa |
| 5 | Telas pendentes | Percorridas. Faltam as que exigem WhatsApp conectado e o detalhe de uma exportação concluída |
| 6 | Salesbot | Editor, execução, 60 blocos, pausa e intervenção humana conferidos |
| 7 | Integrações | [Situação por integração](FASE_5_8_HOMOLOGACAO_COMERCIAL.md#situação-por-integração) |
| 8 | Painel administrativo | [O que foi exercitado](FASE_5_8_HOMOLOGACAO_COMERCIAL.md#painel-o-que-foi-exercitado) |
| 9 | Avaliação real da IA | **Não executada**: não há chave válida. Preparada e ensaiada com respostas simuladas |
| 10 | Custo real | US$ 0,00 |
| 11 | Falhas críticas abertas | Nenhuma conhecida fora da IA, que não foi medida |
| 12 | Correções | D82 a D92 em [FASE_5_8](FASE_5_8_HOMOLOGACAO_COMERCIAL.md) |
| 13 | Vulnerabilidades | Nenhuma sem tratamento. Uma exceção, a do JWT, com revisão até 21/01/2027 |
| 14 | Migrações | Cinco, só de acréscimo; retomam depois de uma falha no meio |
| 15 | Volta à beta.20 | Trocar a imagem, mantendo o banco. Desfazer as migrações é recusado quando há histórico financeiro |
| 16 | Limitações | Ver abaixo |
| 17 | Pendências externas | Chave da DeepSeek, número de WhatsApp, conta Instagram, banco para o Pix, Google e SMTP |
| 18 | Recomendação | Ver o fim |

## CI

Situação de cada verificação: página do PR #62. O PR roda RSpec completo em oito
grupos, Vitest, ESLint, RuboCop, auditoria de dependências, versão das
migrações, montagem da imagem em duas arquiteturas e as jornadas E2E.

Falhas encontradas na primeira execução e corrigidas na causa:

| Verificação | Causa | Correção |
|---|---|---|
| Versão das migrações | Três números arredondados, que podem colidir entre branches | Renumeradas; atualização e volta testadas de novo |
| Auditoria | Avisos novos em `bootsnap` e `rdoc` | Atualizados para 1.27.1 e 8.2.0 |
| Lint | Alinhamento em quatro views | Corrigido |

As 10 falhas que apareciam só no laboratório (8 por falta de internet, 2 por
falta de `bash`) **passam na CI**: eram mesmo do ambiente.

## Limitações

- O endereço de um anexo abre sem login para quem o tiver.
- Um webhook que estoura o tempo não é repetido, para não duplicar automações.
- Limites por conta exigem a edição Enterprise.
- Leitor de tela e aparelho físico não foram testados.

## Recomendação

1. Fazer a avaliação da IA com a chave do responsável, até US$ 2.
2. Com a CI verde, decidir sobre o merge e a publicação da beta.21 com a IA
   desligada.
3. Antes de publicar, avisar as empresas sobre a mudança nas permissões do
   Financeiro.
4. Validar WhatsApp, Instagram e Pix com uma empresa piloto.
5. Decidir sobre a IA só depois do resultado, começando pelo modo sugestão.
