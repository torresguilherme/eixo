# Método e evidência

Data da rodada de base: 26/12/2026, horário de Brasília. Quatro empresas fictícias, sem importação de dados reais. O nome do perfil designa um papel simulado por IA. Nenhuma entrevista, teste moderado ou validação humana foi realizada.

- **O — observado:** ação realizada na interface por persona, ou resultado rechecado por Chromium. Medida visual e inspeção da árvore de acessibilidade usam a mesma página; tela renderizada não substitui ação.
- **R — regressão:** teste existente executado contra a imagem publicada. Quando prepara registros por fixture, chama API ou abre rota direta, isso fica identificado.
- **D — documentado:** evidência histórica, estado declarado no registro de publicação, contrato, código ou configuração. Não conta como ação homologada nesta rodada.
- **L — laboratório:** banco, filas, carga, credenciais e callbacks fictícios. Sem acesso de saída dos contêineres do aplicativo. Proxy fixo em loopback. A ausência de TLS e de provedores reais no laboratório limita extrapolações.
- **P — público:** somente navegação anônima e leituras usuais. Nenhum cadastro, recuperação submetida, mensagem, escrita ou teste de carga em produção.

A matriz trabalha por combinação de módulo, tela e ação. Um item pode ter evidência de descoberta visual e ainda ficar Não testada se a ação ou o resultado principal não foi exercitado. A matriz tem denominador explícito. As ações e variantes herdadas ainda não enumeradas impedem uma alegação de inventário exaustivo.

## Fontes e trilha de versão

- [Main e changelog](https://github.com/torresguilherme/eixo/tree/b0744f152f9f64fba565c04aed9ea53f6ad0f44c), [tag beta.25](https://github.com/torresguilherme/eixo/tree/v0.8.0-beta.25), [build OCI](https://github.com/torresguilherme/eixo/actions/runs/51696797877) e [registro de produção no PR #70](https://github.com/torresguilherme/eixo/pull/70). A resposta pública do app expõe APP_VERSION, o SHA da instalação vem do registro de publicação.
- [Lista pública de releases](https://github.com/torresguilherme/eixo/releases) e [site](https://eixocrm.cv/). Em 26/12, a entrada mais recente da lista era beta.21. A tag beta.25 existia, mas a API de GitHub Release para a tag devolvia 404.
- [Beta.25](../BETA_25_PUBLICACAO_CONTROLADA.md), [criptografia](../CRIPTOGRAFIA_CREDENCIAIS.md), [login e WhatsApp](../LOGIN_E_WHATSAPP_CONTINUIDADE.md), [prontidão beta.21](../PRONTIDAO_COMERCIAL_BETA_21.md), [homologação anterior](../FASE_5_8_HOMOLOGACAO_COMERCIAL.md), [continuidade](../FASE_2_CONTINUIDADE_COMERCIAL.md), [IA](../AGENTE_IA_P1.md), [modelo real na beta.21](../AVALIACAO_REAL_IA_BETA_21.md).
- [PR #63](https://github.com/torresguilherme/eixo/pull/63), [PR #65](https://github.com/torresguilherme/eixo/pull/65) e [PR #66](https://github.com/torresguilherme/eixo/pull/66) em rascunho. Os demais PRs abertos incluíam o registro de publicação e atualizações Dependabot. Nenhuma branch preexistente foi alterada.

## Ambiente

Imagem CE amd64 de produção recuperada por digest do registro: `sha256:b2afb3a50ed89e4da31df472aba8444ae9599e09b13337949bb9530c93325b9b`. Postgres 16 com pgvector, Redis 7, Rails em production, Sidekiq e storage local com volumes próprios. Inicialização com `db:chatwoot_prepare`, cadastro público fechado e gravação cifrada desativada, como no registro da VPS. Quatro empresas provisionadas com agentes e canal interno fictício. Os volumes de desempenho são bases sintéticas adicionais. O laboratório compartilhou CPU com outras tarefas locais, e não reproduz Traefik, HTTPS, banco externo, Evolution nem Meta ativos.

O checkout original estava em `feat/agente-ia-p1` com dois documentos modificados e preservados. A revisão auditada foi fixada em `b0744f152f9f64fba565c04aed9ea53f6ad0f44c` no worktree separado `eixo-auditoria-comercial`. A main local estava em `13e79caf119901335fdd5575063a0bdbc5869edc`, distinta da main remota.
