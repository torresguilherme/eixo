#!/usr/bin/env bash
# Encerra uma publicação: deixa GitHub e site contando a versão que está no ar.
#
#   ./deploy/encerrar-publicacao.sh
#   ./deploy/encerrar-publicacao.sh --preflight SHA_EM_EXECUCAO
#
# Rode depois de o app novo passar nos testes de fumaça, ou depois de um rollback.
# O atualizar.sh já chama este script. A versão vem de app.eixocrm.cv/api: não há
# como anunciar uma versão que não está rodando. Rodar de novo não duplica nada.
#
# Precisa do gh autenticado, do Node e da chave da VPS (só para o site).
set -euo pipefail
cd "$(dirname "$0")/.."

REPO="torresguilherme/eixo"
FLUXO="informacoes-publicas.yml"

VERSAO="$(node script/publico/sincronizar.mjs --mostrar)"
echo "Em produção: $VERSAO"

PREFLIGHT=nao
if [[ "${1:-}" == "--preflight" && $# == 2 && "$2" =~ ^[a-f0-9]{40}$ ]]; then
  PREFLIGHT=sim
  TAG="refs/tags/v$VERSAO"
  REFS="$(git ls-remote --exit-code origin "$TAG" "$TAG^{}")"
  SHA_TAG="$(awk -v tag="$TAG" '$2 == tag { direto = $1 } $2 == tag "^{}" { anotado = $1 } END { print anotado ? anotado : direto }' <<<"$REFS")"
  [[ "$SHA_TAG" == "$2" ]] || { echo "A revisão informada não corresponde à tag v$VERSAO."; exit 1; }
  echo "Tag v$VERSAO conferida com a revisão em execução."
elif [[ $# != 0 ]]; then
  echo "Uso: $0 [--preflight SHA_EM_EXECUCAO]" >&2
  exit 2
fi

git fetch -q origin main

# Verifica os insumos antes de criar a release. Um roteiro de deploy separado
# precisa deixá-los na main antes do corte.
git show origin/main:CHANGELOG.md | node --input-type=module -e '
  import { readFileSync } from "node:fs";
  import { secoesDoChangelog } from "./script/publico/publico.mjs";
  const changelog = readFileSync(0, "utf8");
  process.exitCode = secoesDoChangelog(changelog).some(secao => secao.versao === process.argv[1]) ? 0 : 1;
' "$VERSAO" || {
  echo "Falta uma seção datada para $VERSAO no CHANGELOG.md da main."
  exit 1
}

if [[ "$PREFLIGHT" == sim ]]; then
  git cat-file -e "origin/main:docs/release-notes/v$VERSAO.md" || {
    echo "Faltam as notas de v$VERSAO na main." >&2
    exit 1
  }
  echo "Changelog datado e notas da versão presentes na main."
  exit 0
fi

# 1. Release. As notas vêm da main; versão com hífen é sempre pré-release.
if ! gh release view "v$VERSAO" -R "$REPO" >/dev/null 2>&1; then
  NOTAS="$(mktemp)"
  trap 'rm -f "$NOTAS"' EXIT
  git show "origin/main:docs/release-notes/v$VERSAO.md" > "$NOTAS" || {
    echo "Faltam as notas em docs/release-notes/v$VERSAO.md, na main."
    exit 1
  }
  TIPO=(--latest)
  [[ "$VERSAO" == *-* ]] && TIPO=(--prerelease)
  gh release create "v$VERSAO" -R "$REPO" --verify-tag --title "EIXO $VERSAO" --notes-file "$NOTAS" "${TIPO[@]}"
  rm -f "$NOTAS"
fi

# 2. README e arquivos do site, gravados na main pelo GitHub Actions.
ANTES="$(gh run list -R "$REPO" --workflow "$FLUXO" --event workflow_dispatch --limit 1 --json databaseId -q '.[0].databaseId // 0')"
gh workflow run "$FLUXO" -R "$REPO" --ref main
for _ in $(seq 1 20); do
  sleep 3
  RODADA="$(gh run list -R "$REPO" --workflow "$FLUXO" --event workflow_dispatch --limit 1 --json databaseId -q '.[0].databaseId // 0')"
  [[ "$RODADA" != "$ANTES" ]] && break
done
[[ "$RODADA" != "$ANTES" ]] || { echo "O GitHub não iniciou a atualização."; exit 1; }
gh run watch "$RODADA" -R "$REPO" --exit-status --interval 5 >/dev/null || {
  echo "A atualização no GitHub falhou: https://github.com/$REPO/actions/runs/$RODADA"
  exit 1
}

# 3. Site: exatamente o que está na main, não o que está nesta pasta.
git fetch -q origin main
PASTA="$(mktemp -d)"
trap 'rm -rf "$PASTA"' EXIT
git archive origin/main public/landing | tar -x -C "$PASTA"
EIXO_SITE_ORIGEM="$PASTA/public/landing" ./deploy/site/publicar.sh

# 4. Confere produção, GitHub, site e links.
node script/publico/conferir.mjs "$VERSAO"
echo "Publicação da $VERSAO encerrada."
