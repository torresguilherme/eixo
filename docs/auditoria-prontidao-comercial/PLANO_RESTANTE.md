# Plano de correções restantes

| Ordem | Ação | Critério verificável |
| --- | --- | --- |
| 1 | Encerrar comunicação da beta.25 e corrigir a publicação da política | Site, README, versão estruturada, tag e release conferem. Política descreve a configuração ativa. Aprovação de publicação antes de qualquer mudança externa. |
| 2 | Operar convite, confirmação, recuperação e avisos | Caixa autorizada de teste recebe os quatro fluxos. Aplicação confirma e expira links adequadamente, e equipe sabe recuperar acesso. |
| 3 | Decidir política de credenciais e acessos antes de dados reais | Permissões para leitura, operações e exportações validadas no servidor em dois tenants. Escopo da cifra, tokens e backup descrito. Qualquer ativação de etapa 2 em produção requer autorização e ensaio. |
| 4 | Validar o processo do Financeiro do piloto | Admin e financeiro delegado sabem quem pode baixar, conciliar, corrigir e estornar. Duas operações simultâneas do mesmo registro preservam valores, histórico e idempotência. Estado da proposta corresponde ao envio. |
| 5 | Validar recuperação de serviço | Repetir a restauração de banco e arquivos com dados representativos, abrir anexos pelo navegador, processar filas e reexecutar os casos principais após reinício e rollback. |
| 6 | Completar jornada de canal exigida pelo segmento | Webhook Pix, Evolution, Meta ou Instagram só entram no piloto após teste autorizado do canal, pausa/consentimento e evidência que a configuração de ingress/APM não grava segredos. |
| 7 | Resolver atritos de primeiro uso e de mobile | CTA leva ao formulário, ajuda de operação encontrada, seletor com foco previsível, contraste AA e toque real. |
| 8 | Otimizar funil e aprofundar repertório de serviços e B2B | Implementar melhoria só após medir consultas, payload e renderização; reproduzir agenda/renovação e rotina da distribuidora com volume realista. |
| 9 | Validar IA em separado, se fizer parte da oferta | Exercitar configuração, pausa, handoff e permissões com provedor simulado. Métrica de modelo real só com autorização futura, sem comprometer o lançamento do CRM. |
