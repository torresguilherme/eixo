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

## Ajustes feitos nesta rodada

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

## O que depende de você (ações manuais)

1. **Visibilidade do repositório.** Trocar para público em
   *Settings → General → Danger Zone → Change visibility*. Só faça depois de
   conferir os itens abaixo.
2. **`SECRET_KEY_BASE` da `.env` local.** A `.env` do seu disco ainda carrega um
   valor real (não versionado, então sem vazamento). Se essa mesma chave já foi
   usada em uma instalação em produção, gere uma nova (`openssl rand -hex 64`) —
   trocar a chave **invalida as sessões** ativas, o que é esperado.
3. **Avisos de segurança do GitHub.** Ative *Settings → Code security* →
   *Dependabot alerts*, *Secret scanning* e *Push protection*, para o GitHub
   barrar segredo no futuro.
4. **Revisão jurídica.** Antes de **vender ou distribuir** com a pasta
   `enterprise/` presente, confirme com um advogado a sua situação. O EIXO é um
   projeto independente; o registro técnico do código próprio está em
   `docs/LICENCA.md`.
5. **Domínio e nome de compartilhamento.** A landing usa `https://eixocrm.cv/`
   nas metatags (OG/canonical). Confirme que é o domínio oficial do projeto.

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
