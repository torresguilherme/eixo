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
export PGPASSWORD="${POSTGRES_PASSWORD:?POSTGRES_PASSWORD is required}"

run_backup() {
  stamp=$(date +%Y-%m-%d_%H%M)
  pg_dump -h postgres -U postgres -d chatwoot -Fc -f "$DIR/chatwoot_$stamp.dump.part"
  mv "$DIR/chatwoot_$stamp.dump.part" "$DIR/chatwoot_$stamp.dump"
  tar -czf "$DIR/storage_$stamp.tar.gz.part" -C /storage .
  mv "$DIR/storage_$stamp.tar.gz.part" "$DIR/storage_$stamp.tar.gz"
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
