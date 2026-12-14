#!/bin/sh
# Daily backup of the EIXO database and uploaded files (docs/DEPLOY_VPS.md).
#
#   backup.sh       wait for BACKUP_HOUR every day and back up
#   backup.sh now   back up once and exit
#
# Each run writes chatwoot_<stamp>.dump (pg_dump custom format) and
# storage_<stamp>.tar.gz to /backups, then deletes copies older than
# BACKUP_KEEP_DAYS. Files are written as .part and renamed when complete, so a
# half-written copy is never mistaken for a good one.
set -eu

BACKUP_HOUR="${BACKUP_HOUR:-3}"
BACKUP_KEEP_DAYS="${BACKUP_KEEP_DAYS:-7}"
DIR=/backups
export PGHOST="${POSTGRES_HOST:?POSTGRES_HOST is required}"
export PGPORT="${POSTGRES_PORT:?POSTGRES_PORT is required}"
export PGUSER="${POSTGRES_USERNAME:?POSTGRES_USERNAME is required}"
export PGPASSWORD="${POSTGRES_PASSWORD:?POSTGRES_PASSWORD is required}"
database="${DATABASE_URL:-${POSTGRES_DATABASE:?POSTGRES_DATABASE is required}}"

run_backup() {
  if [ "$(psql --dbname="$database" -XAt -v ON_ERROR_STOP=1 -c "SELECT to_regclass('accounts') IS NOT NULL")" != t ]; then
    echo "EIXO backup failed: the configured database does not contain the accounts table" >&2
    return 1
  fi

  stamp=$(date +%Y-%m-%d_%H%M%S)
  pg_dump --dbname="$database" -Fc -f "$DIR/chatwoot_$stamp.dump.part" || return 1
  tar -czf "$DIR/storage_$stamp.tar.gz.part" -C /storage . || return 1
  mv "$DIR/chatwoot_$stamp.dump.part" "$DIR/chatwoot_$stamp.dump" || return 1
  mv "$DIR/storage_$stamp.tar.gz.part" "$DIR/storage_$stamp.tar.gz" || return 1
  touch "$DIR/.last-successful-backup" || return 1
  find "$DIR" -maxdepth 1 \( -name 'chatwoot_*.dump' -o -name 'storage_*.tar.gz' \) \
    -mtime +"$((BACKUP_KEEP_DAYS - 1))" -delete
  find "$DIR" -maxdepth 1 -name '*.part' -mmin +720 -delete
  echo "$(date -Is) backup $stamp ok"
}

if [ "${1:-}" = now ]; then
  run_backup
  exit
fi

echo "$(date -Is) backups every day at ${BACKUP_HOUR}:00, keeping ${BACKUP_KEEP_DAYS} days"
while true; do
  target=$(date -d "today ${BACKUP_HOUR}:00" +%s)
  [ "$target" -gt "$(date +%s)" ] || target=$(date -d "tomorrow ${BACKUP_HOUR}:00" +%s)
  sleep $((target - $(date +%s)))
  run_backup || echo "$(date -Is) backup failed" >&2
done
