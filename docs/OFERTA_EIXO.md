# Demonstração e hospedagem do EIXO

## Disponibilidade e responsabilidades

| Opção | Licença | Infraestrutura e operação | Situação |
|---|---|---|---|
| Demonstração oficial | R$ 0 por 10 dias, a partir da ativação após confirmação do e-mail | EIXO, com limites do ambiente hospedado. Sem cartão ou cobrança automática. | Cadastro público fechado. Abertura depende de homologação. |
| Instalação própria | R$ 0, sem assinatura, limite por usuário ou expiração | Empresa ou prestador escolhido. Custos de infraestrutura e serviços externos dependem das escolhas da empresa. | Disponível pelo [guia Docker Compose](DEPLOY_VPS.md). |
| Hospedagem e manutenção | R$ 0 de licença | Infraestrutura, atualizações, monitoramento, backups, recuperação e suporte conforme proposta. | Oferta em preparação. Escopo e capacidade operacional pendentes de validação. |

Proposta inicial de um plano de serviços, sem cobrança por usuário. Medir tráfego, armazenamento ocupado e transferências, filas e tempo de suporte antes de definir limites e preço. Serviços externos como WhatsApp oficial, domínio, e-mail e IA podem ser contratados separadamente pela empresa.

## Custos e capacidade

| Indicador | Como obter | Situação |
|---|---|---|
| Infraestrutura fixa mensal | Faturas da VPS, banco, armazenamento, monitoramento e backup. Separar a parcela do EIXO em serviços compartilhados. | Pendente de evidências da VPS. |
| Capacidade segura | Medir CPU, RAM, disco, filas, crescimento do banco e latência com contas fictícias, exportações e restaurações concorrentes. Deduzir reserva de recuperação e consumo dos serviços compartilhados. | Pendente de medições representativas. |
| Custo variável por cliente | Medir tráfego, e-mail, crescimento de anexos, cópias de segurança e tempo de suporte e manutenção. | Pendente de medição e custo por unidade. |
| Margem operacional alvo | Aprovar a margem após estimar custos, reserva para incidentes e ocupação esperada. | Pendente de aprovação. |
| Preço por mês | Somar o custo fixo rateado pelo número conservador de clientes pagos ao custo variável médio. Dividir a soma por um menos a margem alvo. | Sem preço sugerido até validar os insumos. |
| Ponto de equilíbrio | Dividir o custo fixo total pela diferença entre o preço líquido e o custo variável por cliente. Arredondar para cima. | Pendente de preço e custos. |
| Escopo e limites | Usar as medições para definir armazenamento, retenção, suporte, recuperação e capacidade de cadastro. | Pendente de validação. |

Como referência de mercado, a Locaweb apresenta VPS Linux a partir de R$ 15,90/mês equivalentes no contrato de 24 meses, com renovação anunciada de R$ 23,92/mês para o plano de entrada. [Oferta de VPS da Locaweb](https://www.locaweb.com.br/servidor-vps/).

A Hostinger informa VPS autogerenciada a partir de R$ 29,99/mês equivalentes no contrato de 24 meses. Confirmar preço de renovação e condições no checkout. [Referência de VPS da Hostinger](https://www.hostinger.com/br/tutoriais/quanto-custa-hospedar-um-site/).

Esses valores são referências públicas de infraestrutura autogerenciada. A capacidade para o EIXO e as despesas operacionais precisam de evidência própria.

## Portabilidade, privacidade e publicação

- Distinguir exportação de consulta, pacote de migração por conta e backup operacional da instância. Antes da abertura pública, restaurar o pacote em uma instalação própria limpa, validar vínculos, anexos, valores e login, e confirmar que a conta restaurada funciona sem expiração.
- A proposta inclui um período configurável de sete dias para exportação após o vencimento. A comunicação pública deve aguardar aprovação do prazo de retenção e a validação da exclusão, inclusive o descarte das cópias de segurança.
- Verificar a configuração efetiva do Sentry, OpenTelemetry, logs e integrações antes de publicar compromissos sobre dados. Sentry é condicional a `SENTRY_DSN`, aceita transações quando configurado e requer conferir `DISABLE_SENTRY_PII`. As opções existentes são verificáveis em [Sentry](../config/initializers/sentry.rb) e [configuração da instalação](../config/installation_config.yml). A configuração da instância não foi comprovada nesta revisão do site.
- Revisar os textos de privacidade e retenção com os fluxos reais e a equipe responsável antes da publicação. [Lei Geral de Proteção de Dados](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm) · [Direitos dos titulares na ANPD](https://www.gov.br/anpd/pt-br/assuntos/titular-de-dados/direito-dos-titulares).
- O site e o README mantêm blocos de versão gerados por `script/publico/sincronizar.mjs`. A regularização precisa de release e imagem correspondentes à versão efetivamente publicada e verificação de links, site, README e changelog. Não publicar a revisão candidata como beta pública.
- Atualizar os botões para cadastro e o texto da demonstração somente após validar SMTP real, isolamento, exportações, restauração, exclusão e retenção, CI e rollback. Atualizar o escopo comercial após medir a capacidade, aprovar custos e definir responsabilidades.
