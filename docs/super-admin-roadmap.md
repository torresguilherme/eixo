# Roadmap — Console de Super Administrador (EIXO)

Documento de referência da evolução do console de Super Administrador do EIXO.
O console é a área de administração da instalação, acessada em `/super_admin`, e
reúne diagnóstico, configuração de canais e integrações, além da verificação dos
recursos Premium.

## Objetivo

Tornar o console de Super Administrador **em português, claro e intuitivo para a
instalação**, dando destaque ao autor do projeto (Guilherme Torres) e removendo
referências desnecessárias à marca original. O console deve permitir que uma
pessoa instale e valide o EIXO sem depender de documentação em inglês.

## Idioma do console

A instalação é pt-BR por padrão (definido em `config/environments/`), então o
console de Super Administrador — login, menus, formulários e mensagens — abre em
português. Ainda é possível ajustar:

- `DEFAULT_LOCALE` (variável de ambiente) tem prioridade e troca o idioma padrão
  de toda a instalação; o `.env.example` do EIXO sugere `DEFAULT_LOCALE=pt_BR`.
- `?locale=pt_BR` (ou outro idioma disponível) força o idioma em um link específico.

## Fases

### Agora — em andamento

Console de Super Administrador em português, página "Sobre" com destaque ao autor
e configuração guiada.

### Próximo — em andamento

Primeiros passos entregues em `/super_admin/getting_started` (checklist
verificado contra o estado real da instalação e atalhos de configuração). Falta
a verificação automática dos recursos Premium.

### Depois — futuro

Painel de status da instância com alertas, gestão multi-conta e auditoria.

## Entregas concluídas

- [x] Navegação "Sobre" no grupo **Instância** e nova página em `/super_admin/about`.
- [x] Página "Sobre" com destaque ao autor **Guilherme Torres** e link para o GitHub.
- [x] Console (e tela de login) seguindo o idioma padrão da instalação.
- [x] Títulos e descrições dos formulários de configuração traduzidos
      (`super_admin.app_configs.*`).
- [x] Nomes e descrições de recursos e canais traduzidos
      (`super_admin.features.items.*`).
- [x] Rótulos dos recursos de conta (Regular e Premium) traduzidos na aba
      **Funcionalidades** da conta (`super_admin.features.items.*`).
- [x] Rótulos do Monitor traduzidos (`super_admin.instance_status.metrics.*`).
- [x] Formulário de conta em pt-BR: Status (Ativa/Suspensa), nomes de idioma e Limites.
- [x] Remoção de referências à marca Chatwoot na interface (mantida apenas a
      atribuição de licença).
- [x] Crédito de autoria no rodapé do console.
- [x] Rótulo da barra lateral do console ajustado para não transbordar em pt-BR.
- [x] Paginação, barra de comandos ("Criar …"), erros de validação e títulos de
      detalhe localizados (evidências em
      `eixo-e2e-evidence/round23-superadmin-full-validation.md`).
- [x] Roadmap publicado em `docs/super-admin-roadmap.md`; o link "Ver o roadmap
      no GitHub" na página **Sobre** está ativo.
- [x] Página **Primeiros passos** (`/super_admin/getting_started`) com checklist
      verificado contra o estado real da instalação e atalhos de configuração
      (evidências em `eixo-e2e-evidence/round24-getting-started.md`).

## Verificação dos recursos Premium

Os recursos Premium (Enterprise) ficam em `app/helpers/super_admin/features.yml`
com a marcação `enterprise: true` e aparecem em **Configurações** quando a
instalação tem a edição correspondente. A disponibilidade depende de
`ChatwootApp.enterprise?` ou `ChatwootHub.pricing_plan != 'community'`.

| Recurso | Identificador | Onde aparece | Estado |
| --- | --- | --- | --- |
| SAML SSO | `saml` | Configurações → Produto → SAML | Verificado |
| Marca personalizada | `custom_branding` | Configurações → Produto → Marca personalizada | Verificado |
| Capacidade do agente | `agent_capacity` | Configurações → Produto (recurso de conta) | Verificado |
| Registros de auditoria | `audit_logs` | Configurações → Produto (recurso de conta) | Verificado |
| Remover marca | `disable_branding` | Configurações → Produto (recurso de conta) | Verificado |
| Chamadas de voz | `voice_calls` | Configurações → Produto (recurso de conta) | Verificado |

> **Estado desta rodada:** a verificação funcional foi concluída numa instalação
> Enterprise em execução (`eixoot_modtest`, edição `enterprise`). Os seis recursos
> responderam com sucesso a operações reais (criação/leitura de política de
> capacidade, consulta de registros de auditoria, `disable_branding` no widget,
> `global_config` de marca, rota de chamadas de voz e salvamento das configurações
> de SAML). As evidências e os passos de validação estão em
> `eixo-e2e-evidence/round22-premium-features-e2e.md`.

### Como verificar

1. Suba a instalação com a edição Enterprise habilitada (`ChatwootApp.enterprise?`
   verdadeiro ou `INSTALLATION_PRICING_PLAN` diferente de `community`).
2. Acesse `/super_admin/settings` e confirme que os recursos acima aparecem no
   grupo **Produto**.
3. Abra cada recurso, salve uma configuração de teste e confirme que a alteração
   reflete na conta correspondente.
4. Registre as evidências em `eixo-e2e-evidence/`.

## Pendências conhecidas

- Fluxo de instalação assistido (primeiros passos) para novas instalações.
- Revisão de eventuais textos técnicos remanescentes no Monitor e no Diagnóstico
  do Usuário.
- Asserções de spec ainda fixadas em inglês para telas do console (o CI roda em
  `en`, então não bloqueiam; ver `eixo-e2e-evidence/round22-premium-features-e2e.md`).
