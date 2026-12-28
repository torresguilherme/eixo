# Segurança e operação

Parecer de Rafael Nunes, auditor fictício. Trilhas limitadas a inspeção de configuração, testes defensivos, uso normal e banco isolado. Nenhuma busca de vulnerabilidade por execução ofensiva. O registro do deploy é usado onde não havia verificação direta de configuração pública.

1. **Conseguiu realizar tarefas?** Confirmou a versão, registrou evidências de perfis, viu Super Admin, comparou logs, restaurou banco e ensaiou cifragem em uma cópia.
2. **Produto intuitivo?** A recuperação e menus de administrador são compreensíveis. O efeito do SMTP ausente não é visível no fluxo público.
3. **Dificuldades:** limite de cinco POSTs de login por IP, escopo de permissão mostrado no menu apenas, sem acesso autorizado a configuração de produção.
4. **Mais útil:** restauração do banco e granularidade das cinco permissões financeiras.
5. **Impedimentos:** entrega de e-mail em produção, exposição de token Pix em log na versão publicada e política pública com informação incompatível com a etapa de cifragem.
6. **Confiaria?** Para demonstração isolada, sim. Para uso autônomo, aguarda critérios abaixo.
7. **Recomendaria?** Uma demonstração fictícia ou piloto futuro com controles verificados.
8. **Mudanças:** [C01, C02, C03, C11 e C12](ACHADOS.md), ensaiar anexos/restauração de serviços e fechar lacunas de autorização.

## Resultados e limites

- Conta Studio e Norte mostraram clientes dos seus próprios registros. Administração viu Financeiro; agentes sem concessão viram Pix, sem Financeiro. Casa Ipê concedeu permissões ao perfil financeiro e verificou acesso após recarga. Identidade, menus e autorização funcional das ações testadas não cobrem isolamento de anexos e exportações, revogação, acesso a conversas fora da lista, todas as APIs nem expiração de sessão.
- O superadministrador autorizado entrou via formulário e encontrou Contas, Usuários, Agentes de bot, Aplicativos, Configurações, Monitor, diagnóstico e Sidekiq. Nenhum ajuste global foi feito. Não houve desafio MFA no laboratório sem as chaves e nenhuma confirmação do requisito em produção.
- Em HTTPS o cookie produzido na página anônima estava HttpOnly e SameSite=Lax, sem Secure, e não foi visto HSTS. A URL HTTP redirecionou com 308. Alcance sobre a sessão autenticada não verificado.
- Primeiro backup: `pg_dump -Fc` e `pg_restore --exit-on-error`, 688.733 bytes, 4 empresas, 21 usuários, 4 contatos, 4 conversas, 283 migrações. Segundo: 1.041.801 bytes, 8 empresas, 25 usuários, 13.105 contatos, 2.454 conversas, 283 migrações, 1 lançamento e 1 Pix no snapshot. Contagens iguais e dois registros financeiros comparados integralmente por resumos em memória. Rails da imagem publicada leu o segundo banco restaurado. Sem anexos na amostra; restauração do storage, continuidade de worker, Evolution, retenção externa, RPO e RTO não homologados.
- Em transação desfeita no banco restaurado, um HMAC fictício ficou legível em claro com a etapa desligada; ativar o migrador cifrou oito registros cobertos, preservou as leituras, reportou zero em texto/ilegíveis entre os campos cobertos e mudou zero na segunda passagem. A reversão restaurou o formato esperado pela versão antiga. A volta da imagem anterior e os scripts em VPS ficaram apoiados no histórico do PR #70, não foram reexecutados nesta rodada.
- A máscara na API é uma proteção de apresentação separada da cifra do banco. O registro da publicação indica fase 2 desligada e nenhuma conferência independente da flag do processo de produção foi feita. O mecanismo de algumas colunas Rails tem configuração própria. A cobertura do migrador não inclui tokens pessoais de API nem tokens Pix usados para busca. Tratar backups e chaves como segredos com rotação, retenção e acesso definidos.
- Comparamos tokens fictícios em memória, sem publicar valores. Na rodada inicial, nenhuma coincidência em log de 8 HMAC de canais ou 28 tokens pessoais. Em 7 linhas de início de requisição web houve coincidência com 3 dos 6 tokens Pix fictícios. HMAC separado continua obrigatório por cobrança; a ocorrência é exposição de identificador restrito, sem fraude demonstrada. A rota Bacen exige sua autorização própria. A correção testada mascara os caminhos Pix no Rails, sem cobrir ingress/APM ou o conteúdo de logs antigos.
- Integrações em produção, conforme registro: WhatsApp Evolution conectado, Instagram consultado com leitura aceita, nenhum webhook externo nem robô configurado. Os escopos atuais de entrega, campanhas, templates, limites, consentimento e pausa não foram atestados pela auditoria. Pix automático por banco real ainda depende de validação externa.

[Referência de implantação](https://github.com/torresguilherme/eixo/pull/70) · [Criptografia de credenciais](../CRIPTOGRAFIA_CREDENCIAIS.md) · [Achados e prioridade](ACHADOS.md).

## Verificações defensivas adicionais

- Em APIs normais de laboratório, com credenciais de perfis fictícios, admin do Studio leu o próprio financeiro com HTTP 200, vendedor do mesmo tenant sem concessão recebeu 401 e financeiro da Casa Ipê com concessão recebeu 200. O admin do Studio recebeu 401 tentando ler finanças, conversas e contatos de outra das empresas fictícias conhecidas. As consultas usaram permissões legítimas e tiveram escopo limitado aos caminhos enumerados. Mutação financeira não autorizada, anexos, exportações, revogação e toda a matriz de autorização permanecem pendentes.
- Um terceiro backup incluiu um arquivo de texto fictício associado a uma mensagem da Casa Ipê. Após `pg_dump`, `pg_restore` e restauração do storage por arquivo tar para um volume independente, Rails leu o anexo e confirmou SHA-256 e vínculo com o mesmo tenant. Sem verificação por navegador, tomada do serviço restaurado nem repetição com objetos remotos grandes.
