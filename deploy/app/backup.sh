#!/usr/bin/env bash
# Faz uma cópia do banco do EIXO na VPS e traz para este computador.
#
#   ./deploy/app/backup.sh               salva em ./backups/
#   ./deploy/app/backup.sh /outra/pasta
#
# Na VPS ficam as 7 cópias mais recentes, em /opt/eixo-app/backups.
set -euo pipefail

AQUI="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=comum.sh
. "$AQUI/comum.sh"

DESTINO="${1:-backups}"
mkdir -p "$DESTINO"

ARQ="$("${SSH[@]}" bash -s <<EOF | sed -n 's/^Backup: \([^ ]*\).*/\1/p'
$FUNCOES_VPS
backup
EOF
)"
[[ -n "$ARQ" ]] || { echo "O backup não foi feito na VPS."; exit 1; }
"${SSH[@]}" "cat '$ARQ'" > "$DESTINO/$(basename "$ARQ")"
echo "Backup salvo em $DESTINO/$(basename "$ARQ")"
