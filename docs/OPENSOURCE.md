# Deixar o EIXO público com segurança

Levantamento do que já protege o repositório, do que foi ajustado e do que
depende de uma ação manual no GitHub ou de uma decisão jurídica. Atualizado em
2026-12-13.

## Situação

O EIXO é um fork do Chatwoot sob MIT (com a exceção de `enterprise/`, licença
comercial do Chatwoot). O código **pode** ser publicado. As verificações abaixo
confirmam que o repositório não carrega segredos nem dados internos que
impeçam a abertura.

## O que já está protegido

| Risco | Estado |
| --- | --- |
| `.env` real no Git | Nunca versionado (só `.env.example` e `.env.sample`). |
| `SECRET_KEY_BASE` real | Não aparece em arquivo versionado nem no histórico; existe só como placeholder e em scripts que geram a chave em runtime (`openssl rand`). |
| Chaves AWS (`AKIA…`), OpenAI (`sk-…`) e chaves privadas | Nenhuma no conteúdo versionado. |
| `backups/`, `storage/`, `*.dump`, `master.key`, `config/*.enc` | Ignorados pelo `.gitignore`. |
| Credenciais do teste E2E (`tests/playwright/.env.e2e`) | Ignoradas por `tests/playwright/.gitignore`. |
| Caminhos pessoais (`C:\Users\…`, `/home/…`) e IPs internos | Nenhum em arquivo versionado. |
| Capturas de tela/evidências | Fora do versionamento (ficam em artefato de CI). |

## Verificação do `SECRET_KEY_BASE` local (2026-12-13)

O `.env` deste ambiente de desenvolvimento carrega um `SECRET_KEY_BASE` real,
que **não** está sob a versão do Git. Foi checado se essa chave já vazou em
algum ponto do repositório. O resultado é **negativo em todas as frentes**: a
chave existe apenas no arquivo `.env` local e nunca foi versionada.

| Verificação | Ferramenta | Resultado |
| --- | --- | --- |
| Valor completo no conteúdo versionado | `git grep` | Não encontrado |
| Valor completo no histórico de todos os refs | `git log --all -S "<valor>"` | Não encontrado |
| Prefixo curto (pega cópias truncadas) | `git log --all -S "<prefixo>"` | Não encontrado |
| Projeto inteiro (`*.env*`, `*.yml`, `*.json`, `*.sh`, `*.md`) | busca em arquivos | Só aparece no `.env` local (ignorado) |
| Stash e reflog | `git stash list`, `git reflog` | Nenhuma menção |
| Conteúdo compactado do histórico | varredura binária nos `.pack` de `.git/objects` | Nenhum pacote contém a string |

**Conclusão:** a chave **não está comprometida** e **pode ser mantida como
está**; não é preciso rotacioná-la. A varredura binária dos pacotes é a prova
mais forte: ela lê o conteúdo comprimido de cada objeto do histórico, então
confirma que a chave nunca esteve em um commit, branch ou tag.

**Ressalva:** ela só é segura de manter porque nunca foi publicada. Se o `.env`
for copiado para um servidor, backup compartilhado, chat ou paste público,
rotacione-a (`openssl rand -hex 64`). Trocar a chave invalida as sessões ativas,
o que é esperado. Manter ativados *Secret scanning* e *Push protection* no
GitHub (ver "Ações manuais") impede vazamento futuro.

## Ajustes feitos nesta rodada

- **Community Edition (2026-12-14): a pasta `enterprise/` deixou de ser
  versionada** (assim como `spec/enterprise/`). Decisão de licença: a
  `enterprise/LICENSE` da Chatwoot proíbe publicar/distribuir esse código sem
  assinatura válida, e o repositório é público. O código do núcleo não referencia
  `Enterprise::` (a integração é por `ChatwootApp.enterprise?`, que só é
  verdadeira quando a pasta existe), então o produto roda como **Community
  Edition (MIT)**. As pastas seguem no ambiente local (fora do git) para
  desenvolvimento. Detalhes em [`docs/LICENCA.md`](./LICENCA.md). O workflow
  `backend.yml` foi simplificado para rodar só nesse modo, com um guard que
  remove `enterprise/` caso alguém o reintroduza por engano.
- **`NOTICE`** (novo): declara a origem do fork, a divisão MIT × Enterprise e
  que o EIXO **não é afiliado, patrocinado ou endossado pela Chatwoot Inc.**
- **`.github/FUNDING.yml`**: doava para o Open Collective e o GitHub **do
  Chatwoot**. Passou a não apontar para canal de doação (o botão "Sponsor" não
  envia dinheiro para o Chatwoot).
- **`.github/CODEOWNERS`**: apontava um mantenedor do Chatwoot (`@sojan-official`)
  como dono de `/enterprise/*`. Agora aponta para o mantenedor do EIXO.
- **`.github/dependabot.yml`** (novo): formato atual, com os ecossistemas
  Ruby, npm, GitHub Actions e Docker, revisores do EIXO e alertas de segurança.
  O antigo `.dependabot/config.yml` (formato `version: 1`, ignorado pelo GitHub,
  com revisores do Chatwoot) foi removido.
- **Resíduos de marca** em vários arquivos voltados ao público (ver os commits
  de vitrine das releases 0.7.1 e 0.7.2).
- **Histórico enxuto** (2026-12-13). O repositório carregava binários pesados
  herdados do fork. Foi feita uma reescrita do histórico com `git filter-repo`
  (`--invert-paths`) removendo, de **toda** a história:
  - `vendor/db/sentiment-analysis.onnx` (67 MB, modelo do Captain sem uso);
  - `brand/*.png`, `brand/*.mp4` (filme e frames de produção de marca);
  - `eixo-e2e-evidence/**/*.png` (capturas das rodadas de validação em GUI).
  Foram preservados os assets que o produto e os testes usam
  (`public/videos/whatsapp/manual-setup/*.mp4`, `spec/assets/*`) e os relatórios
  `.md` de `eixo-e2e-evidence/`. Também foram removidas as ~180 tags e ~900 refs
  de branches do Chatwoot herdadas pelo fork, deixando só as tags do EIXO
  (`v0.1.0`–`v0.7.2`) — o repositório tem hoje cerca de 280 MB.
  Observação: por ser uma reescrita de histórico, os hashes de commit mudaram;
  quem já tinha o repositório clonado precisa refazer o clone (ou
  `git fetch --all && git reset --hard origin/main`).

## Correções de segurança de dependências (2026-12-14)

Depois de ativar o *Dependabot security updates*, o GitHub passou a reportar
**138 vulnerabilidades** no frontend (5 críticas, 69 altas; a maioria em
dependências transitivas de ferramentas de desenvolvimento). Foi feita uma
atualização dirigida:

- **Diretas de produção**: `vue-i18n` 9.14.5 → 11.5.0 (a linha 9.x tinha
  vulnerabilidades altas **sem correção** disponível — o upgrade para a v11 é
  obrigatório; a API de composição usada pelo EIXO é estável e o *Legacy API
  mode*, único ponto depreciado, não é usado no código), `dompurify` 3.4.16 →
  3.5.1, `markdown-it` 14.3.2 → 14.3.3, `js-cookie` 3.0.5 → 3.0.8.
- **Overrides em `package.json`** (`pnpm.overrides`) para as transitivas
  vulneráveis: `brace-expansion`, `cross-spawn`, `fast-uri`, `glob`, `js-yaml`,
  `prosemirror-view`/`prosemirror-model`, `terser`, `ws`, `@xmldom/xmldom`,
  `follow-redirects`, `postcss-selector-parser`, `browserslist`,
  `@babel/runtime`, `flatted`, `launch-editor`, `minimatch`, `linkify-it`,
  `lodash`, `source-map-js`, `@intlify/core-base`, `@vue/server-renderer`, entre
  outras. O `vite` e o `vitest` também foram subidos para as versões corrigidas
  dentro do *major* atual (`vite` 6.4.2 → **6.4.5**, `vitest` 3.0.5 → 3.2.6).
  O `markdown-it` transitivo (que vinha do `histoire` em 12.3.2) foi forçado a
  **14.3.3** por override, então a mesma versão corrigida serve para o projeto e
  para as ferramentas.
  Um override **global** em `prosemirror-model` foi necessário para unificar a
  versão que o `prosemirror-view` moderno puxa, evitando o erro clássico
  *"multiple versions of prosemirror-model were loaded"*.

Resultado: **de 138 para 49 alertas** no GitHub (a análise do Dependabot é
assíncrona e ainda reconcilia parte dos antigos), com **zero vulnerabilidades em
dependências de produção** (`pnpm audit --prod` reporta
`{info:0, low:0, moderate:0, high:0, critical:0}`). O que resta no painel são
alertas de **ferramentas de desenvolvimento** (lint, vitest, bundler) e da suíte
E2E separada (`tests/playwright/`), que não afetam o servidor.

### O que não foi subido de propósito

- **`vitest` 3 → 4.** É um *major* que faz **8 arquivos de teste falharem**
  (`useWhatsappCallSession`, `useExactTimestamp`, `useFileUpload`,
  `editorContentHelper`, `widget/api/endPoints`, `AnalyticsHelper`, `useDarkMode`
  e `widget store/conversation/actions`) — nenhum falha hoje. O único alerta que
  o vitest 4 resolve é *moderate* e **apenas em ferramenta de teste**, que não
  roda em produção. Trocar estabilidade de suíte por um advisory não explorável
  não se paga; fica no radar para quando o 4.x amadurecer.
- **`markdown-it` 12 → 15 (via lockfile).** Resolvido sem major arriscado: o
  12.3.2 era transitivo do `histoire` (docs de componentes, dev-only) e foi
  fixado em 14.3.3 por override.
- **PRs do Dependabot com salto de major** (`hashie` 6, `line-bot-api` 2,
  `wavesurfer` 8, Node 26, Ruby 4.0): fechados e documentados; revisitar de forma
  dirigida.

A suíte de testes do frontend foi comparada com o estado anterior —
**mesmas falhas pré-existentes, nenhuma regressão nova**. Para refazer:

```sh
pnpm audit                       # visão geral
pnpm audit --prod                # só produção (o que roda no servidor)
pnpm why <pacote>                # quem puxa a versão vulnerável
```

## O que depende de você (ações manuais)

1. **Visibilidade do repositório.** Está **público** (verificado em 2026-12-13).
   Confira os itens abaixo periodicamente.
2. **`SECRET_KEY_BASE` da `.env` local.** A `.env` do seu disco ainda carrega um
   valor real (não versionado, então sem vazamento). Se essa mesma chave já foi
   usada em uma instalação em produção, gere uma nova (`openssl rand -hex 64`) —
   trocar a chave **invalida as sessões** ativas, o que é esperado.
3. ~~**Avisos de segurança do GitHub.**~~ **Feito (2026-12-14):** *Secret scanning*,
   *Push protection* e *Dependabot security updates* estão **ativos**. As duas
   opções que ainda aparecem como desativadas (*Secret scanning* para padrões não
   suportados por provedor e *Validity checks*) exigem **GitHub Advanced
   Security** (recurso pago) e não são necessárias para o básico.
4. **Revisão jurídica.** Antes de **vender ou distribuir** com a pasta
   `enterprise/` presente, confirme com um advogado a sua situação. O EIXO é um
   projeto independente; o registro técnico do código próprio está em
   `docs/LICENCA.md`.
5. ~~**Domínio e nome de compartilhamento.**~~ **Confirmado (2026-12-14):**
   `https://eixocrm.cv/` responde HTTP 200 e serve o asset `eixo-og.png`
   referenciado nas metatags. O domínio está correto.

## Como refazer a verificação de vazamento

```sh
# Segredo real em algum arquivo versionado?
git grep -n "<valor>" -- .

# Segredo real no histórico?
git log --all -S "<valor>" --oneline

# Arquivos .env que já existiram
git log --all --pretty=format: --name-only | sort -u | grep -i "\.env"
```

Se algo aparecer, o valor precisa ser **rotacionado** (trocado no provedor):
remover do histórico (`git filter-repo`/BFG) não desfaz o vazamento.
