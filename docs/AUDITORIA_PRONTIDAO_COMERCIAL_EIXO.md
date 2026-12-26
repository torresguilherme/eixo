# Auditoria de prontidão comercial do EIXO

**Parecer em 26/12/2026.** A beta.25 já demonstra valor para equipes pequenas que precisam transformar atendimento em proposta e recebimento. Uma empresa ainda não consegue descobrir o produto, começar a operá-lo e recuperar o próprio acesso com confiança na instância hospedada. Demonstração guiada com dados fictícios está aprovada com restrições. Corrija as informações públicas antes de divulgar e prepare a operação de acesso antes de admitir empresas com dados reais.

## Decisão por nível

| Nível | Decisão na versão publicada | Evidência e condição |
| --- | --- | --- |
| 1. Divulgação institucional | **Reprovado no estado público observado** | A política anuncia cifragem que o registro do deploy indica estar desativada. Site, README e Releases confundem a versão disponível. A proposta de valor sustenta divulgação após publicar e verificar a correção factual. Aprovação editorial e publicação são externas a esta auditoria. |
| 2. Demonstração comercial | **Aprovado com restrições** | A jornada fictícia gerou proposta, aceite, dois Pix simulados, baixa manual e saldo correto. Usar ambiente isolado, declarar beta e deixar fora da demonstração a ativação de IA, WhatsApp real, baixa automática por banco e onboarding com envio real. Registrar a inconsistência de situação da proposta. |
| 3. Piloto acompanhado | **Reprovado hoje para dados reais** | Exige política publicada fiel ao serviço, recuperação/convites funcionais, regras de escrita do financeiro testadas no servidor para os papéis do piloto e ensaio de retomada dos serviços com a amostra de dados restaurada. Depois, 2–3 PMEs com acompanhamento, Pix manual e canal de contingência. Pix automático precisa de validação adicional da redação de logs e do provedor. |
| 4. Cadastro público e uso autônomo | **Reprovado** | Cadastro fechado. SMTP de produção ausente no registro. Convite, primeiro canal, ajuda operacional e recuperação na configuração oferecida ainda exigem assistência ou evidência. Finanças, permissões e operação ainda têm cenários críticos pendentes. |
| 5. Estável 1.0 | **Reprovado** | Falta evidência repetível em isolamento, restauração completa e rollback, integrações, concorrência financeira e jornadas de ponta a ponta nos segmentos-alvo. IA automática não é condição para uma versão estável do CRM, desde que fique fora do produto oferecido. |

## Versão e alcance

A aplicação pública informou **0.8.0-beta.25**. A revisão `b0744f152f9f64fba565c04aed9ea53f6ad0f44c` corresponde à main remota, à tag e ao build OCI. O PR que registra o deploy associa essa revisão à produção desde 25/12 às 4h26. O SHA não foi lido diretamente do processo na VPS. A Release pública mais recente observada foi a beta.21, enquanto a estável anunciada é 0.7.3. A main local estava atrasada e o checkout original tinha duas alterações do usuário, ambas preservadas. Os PRs #63, #65 e #66 continuam experimentais. O PR #70 ainda constava aberto. [Build](https://github.com/torresguilherme/eixo/actions/runs/51696797877) · [Registro do deploy](https://github.com/torresguilherme/eixo/pull/70) · [Releases](https://github.com/torresguilherme/eixo/releases).

O laboratório usou a imagem CE amd64 pelo digest do deploy, com Postgres, Redis, Rails em production e Sidekiq; bancos novos, egress do aplicativo bloqueado e nenhum uso de dados reais. Em produção houve apenas leitura pública. O registro do deploy declara IA pausada, gravação cifrada desativada, WhatsApp Evolution conectado, token Instagram aceito numa leitura e cadastro fechado. Sem verificação de configuração em tempo real da VPS, a auditoria não estende esses fatos para entrega de mensagens nem declara criptografia universal. [Método, revisão e fontes](auditoria-prontidao-comercial/METODO_E_EVIDENCIAS.md).

A equipe usou **três subagentes independentes e uma coordenação**, com oito papéis fictícios. Proprietário e avaliador comercial tiveram um contexto; atendente, vendedor e financeiro tiveram outro; segurança trabalhou separadamente; coordenação fez administração e UX. Os perfis de usuário descobriram o produto pela UI antes de qualquer investigação de código. Comparações, ações técnicas e testes existentes aparecem identificados nos relatórios. São simulações de IA, sem pesquisa humana. Quatro empresas fictícias foram provisionadas. Casa Ipê completou a trilha principal por baixa manual; Barbearia fez a maior parte do primeiro uso; Studio cadastrou, remarcou e cancelou agenda e consulta, mas não demonstrou recorrência. Norte teve cobertura parcial de perfis, módulos e uso em volume.

## Cobertura e pontuação

A [matriz](auditoria-prontidao-comercial/MATRIZ.csv) tem **170 ações inventariadas**. Destas, **85** receberam resultado (47 aprovadas, 30 com ressalvas e 8 reprovadas). Das restantes, 74 estão não testadas, 10 dependem de integração externa e uma é experimental. A cobertura contabiliza apenas as linhas inventariadas e não equivale a todos os botões, estados e funcionalidades do produto. Os testes existentes incluíram as regressões “Secretaria”, “Continuidade comercial” e “Vendedor”. Não se atribuiu resultado de perfil humano à automação.

| Dimensão | Peso | Nota da versão publicada | Base |
| --- | ---: | ---: | --- |
| Qualidade funcional | 20% | 6,5 | Continuidade provada na Casa Ipê; situação de envio diverge e faltam variantes de operação. |
| Segurança e privacidade | 15% | 5,0 | Restauração e leitura por tenant conferidas de forma parcial. Divergência pública, token Pix no log e cifragem fora de operação. |
| UX/UI | 15% | 6,5 | Identidade e estrutura coerentes. Primeiro uso, modais e contraste precisam de correção. |
| Confiabilidade financeira | 15% | 7,5 | Valores, estorno, duplicidade de clique e CSV conferidos; fronteira de autorização e concorrência ainda abertas. |
| Onboarding | 10% | 4,0 | A conta provisionada avançou bem, mas cadastro está fechado e a entrega de e-mail está descoberta em produção. |
| Desempenho | 10% | 6,0 | Telas simples responderam em cerca de 0,4–1 s na mediana; funil maior levou 4,28 s. |
| Integrações | 5% | 4,0 | Webhook fictício confirmado. Provedores externos e banco real com cobertura pendente. |
| Documentação e suporte | 5% | 6,0 | Guia e limites existem; instalação completa pela documentação e atendimento de suporte não demonstrados. |
| Apresentação comercial | 5% | 5,0 | Página proveitosa para desenvolvedores e proposta clara, com divergências públicas e sem percurso explícito ao piloto. |
| **Total ponderado** | **100%** | **5,9/10** | Nota de evidência, não licença para ignorar um bloqueador. |

## Evidências que mudam a decisão

- **A Casa Ipê consegue mostrar continuidade comercial.** A negociação reaproveitou o contato da conversa, a proposta aproveitou a negociação, o Pix aproveitou o valor e as duas baixas registraram receita e fecharam o negócio. A trilha passou por R$ 18.000,00 de proposta, Pix de R$ 5.000,00 e R$ 13.000,00, saldo de R$ 17.650,10 após uma despesa de R$ 349,90 e de R$ 17.750,10 após estorno de R$ 100,00. O estado Rascunho depois do envio continua ambíguo. [Resultados e cálculos](auditoria-prontidao-comercial/JORNADAS.md).
- **Proprietária e avaliador comercial divergem do financeiro.** A proprietária configurou um canal e criou contato, serviço e negociação em celular emulado, mas precisou entender rótulos e desvios. O avaliador comercial achou a proposta e os limites no GitHub e ficou sem percurso para demo ou piloto. O financeiro considera o trilho manual consistente na amostra, mas depende do admin para marcar Pix como pago. Segurança recomenda demonstração isolada e exige condições adicionais para dados reais. [Pareceres](auditoria-prontidao-comercial/agentes).
- **Os principais problemas são operacionais e de confiança.** E-mail de recuperação anunciado sem SMTP configurado, política pública incompatível com a cifra desligada e exposição de tokens fictícios de callback nos logs da beta.25. Não houve P0 demonstrado. Cobertura incompleta de concorrência, isolamento e restauração impede qualquer garantia de que não haja P0. [Achados e reprodução](auditoria-prontidao-comercial/ACHADOS.md) · [Segurança](auditoria-prontidao-comercial/SEGURANCA.md).
- **Desempenho e UX têm limites localizados.** O produto sustenta telas simples e tem estética consistente. O funil foi de 705 ms para 4.275 ms na mediana, com máximo de 7.606 ms na maior conta de teste. A auditagem móvel encontrou menu sobre o conteúdo, dropdowns sobre ações e linguagem de criação misturada com edição. [Desempenho](auditoria-prontidao-comercial/DESEMPENHO.md) · [UX e comparações](auditoria-prontidao-comercial/UX_E_COMPARACAO.md).

## Correções locais e reavaliação

| Achado | Antes | Depois no worktree |
| --- | --- | --- |
| C01. Privacidade | Site diz que tokens de canais são cifrados no banco. A fonte da main dizia “em implantação”. | A página local informa explicitamente que a cifragem do banco está desativada na instância hospedada. Chromium confirmou o novo texto em 390 px. A página pública continua com o texto anterior. |
| C03. Log do Pix | Betas publicadas registraram o segmento do token em linhas de início de requisição no laboratório. | Redação do segmento nas três variantes de callback no Rails, com respostas de controle 404/401/401 e zero tokens fictícios literais. O fluxo autorizado de “Secretaria” passou de novo. O ingress e os logs históricos exigem revisão própria. |

A pontuação da instância pública permanece **5,9/10**. Correções locais não mudam seu estado. A rodada de reexecução e as limitações de validação constam no [registro de regressões](auditoria-prontidao-comercial/REAVALIACAO.md).

## Próximo passo

Preparar um piloto controlado sem IA e sem baixa bancária automática. Primeiro, alinhar com aprovação a política e a versão divulgada e comprovar convite e recuperação por e-mail em uma configuração apta ao piloto. Em paralelo, fixar uma demonstração repetível da Casa Ipê e os critérios de autorização do Financeiro. Depois de atender aos critérios, escolher inicialmente duas ou três empresas com vendas consultivas simples ou atendimentos recorrentes sem dependência de integrações críticas. Escalar divulgação só após observar adoção com usuários humanos e fechar os bloqueadores sobre os dados usados.

Assuntos que podem ir para depois do lançamento institucional corrigido: refinamento de texto, densidade, métricas de jornada e ajuste visual dos estados vazios. Questões de UI que impedem completar o fluxo, recuperação, inconsistência financeira ou autorização devem ser tratadas antes de ampliar uso. [Checklist e plano de piloto](auditoria-prontidao-comercial/CHECKLISTS.md).
