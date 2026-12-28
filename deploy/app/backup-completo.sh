#!/usr/bin/env bash
# Executar no host Docker com as escritas do EIXO já suspensas.
set -euo pipefail
umask 077

usage() {
  echo "Uso: $0 criar PG_CONTAINER BANCO VOLUME_STORAGE DIRETORIO_CONF NOVO_DIRETORIO" >&2
  echo "     $0 verificar DIRETORIO_BACKUP PG_CONTAINER" >&2
  exit 2
}

checksums() {
  (cd -- "$1" && sha256sum banco.dump anexos.tar configuracao.tar)
}

verify() {
  local source="$1" postgres="$2"
  if ! checksums "$source" | cmp -s -- "$source/SHA256SUMS" -; then
    echo "Checksum ausente ou divergente." >&2
    return 1
  fi
  docker exec -i "$postgres" pg_restore --list < "$source/banco.dump" >/dev/null
  tar -tf "$source/anexos.tar" >/dev/null
  tar -tf "$source/configuracao.tar" >/dev/null
}

create() (
  postgres="$1" database="$2" volume="$3" config="$4" destination="$5"
  files=(.env stack.conf eixo-app.yml)

  [[ ! -e "$destination" && ! -L "$destination" ]] || {
    echo "O destino já existe." >&2
    return 1
  }
  parent="$(dirname -- "$destination")"
  docker volume inspect "$volume" >/dev/null
  image="$(docker inspect --type container --format '{{.Image}}' "$postgres")"
  staging="$(mktemp -d -- "$parent/.eixo-backup.XXXXXXXX")"
  trap 'rm -f -- "$staging"/{banco.dump,anexos.tar,configuracao.tar,SHA256SUMS}; rmdir -- "$staging"' EXIT

  docker exec "$postgres" pg_dump -U postgres -Fc "$database" > "$staging/banco.dump"
  docker run --rm --network none --mount "type=volume,source=$volume,target=/backup-storage,readonly" \
    --entrypoint tar "$image" -C /backup-storage -cf - . > "$staging/anexos.tar"
  tar -C "$config" -cf "$staging/configuracao.tar" -- "${files[@]}"
  checksums "$staging" > "$staging/SHA256SUMS"
  verify "$staging" "$postgres"
  # Uma segunda execução concorrente também deve falhar caso o destino já exista.
  mv -T --no-clobber -- "$staging" "$destination"
  [[ ! -d "$staging" ]] || { echo "O destino foi ocupado durante o backup." >&2; return 1; }
  trap - EXIT
  echo "Backup verificado em $destination"
)

case "${1:-}" in
  criar) [[ $# -eq 6 ]] || usage; create "$2" "$3" "$4" "$5" "$6" ;;
  verificar) [[ $# -eq 3 ]] || usage; verify "$2" "$3" ;;
  *) usage ;;
esac
