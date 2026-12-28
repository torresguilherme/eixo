# Partes usadas por instalar.sh, atualizar.sh e backup.sh. Não rode direto.

VPS_HOST="${VPS_HOST:-root@66.94.114.136}"
VPS_CHAVE="${VPS_CHAVE:-$HOME/.ssh/eixo_vps}"
IMAGEM_BASE="${IMAGEM_BASE:-ghcr.io/torresguilherme/eixo}"
CONF="/opt/eixo-app/conf"
STACK="eixoapp"
# VPS_PORTA muda a porta do SSH; VPS_SSH_OPCOES acrescenta opções ao ssh.
# shellcheck disable=SC2206
SSH=(ssh -i "$VPS_CHAVE" -p "${VPS_PORTA:-22}" -o BatchMode=yes ${VPS_SSH_OPCOES:-} "$VPS_HOST")

# Funções que rodam na VPS. Cada script manda estas definições junto com os
# comandos dele para um "bash -s" remoto.
read -r -d '' FUNCOES_VPS <<'FIM' || true
set -euo pipefail
CONF=/opt/eixo-app/conf
STACK=eixoapp

# Lê uma chave do stack.conf (DOMINIO, VERSAO, VERSAO_ANTERIOR, WHATSAPP).
conf() { grep -m1 "^$1=" "$CONF/stack.conf" 2>/dev/null | cut -d= -f2- || true; }

grava_conf() {
  local chave="$1" valor="$2"
  touch "$CONF/stack.conf"
  sed -i "/^$chave=/d" "$CONF/stack.conf"
  echo "$chave=$valor" >> "$CONF/stack.conf"
}

# Sobe (ou atualiza) as stacks com o domínio e a versão gravados.
implanta() {
  cd "$CONF"
  local resolver=letsencryptresolver versao="${1:-$(conf VERSAO)}"
  [[ "$(conf DOMINIO)" == *.invalid ]] && resolver=""
  DOMINIO="$(conf DOMINIO)" EIXO_IMAGE="$(conf IMAGEM):$versao" CERT_RESOLVER="$resolver" \
    docker stack deploy --with-registry-auth --detach=true -c eixo-app.yml "$STACK"
  if [[ "$(conf WHATSAPP)" == "sim" ]]; then
    docker stack deploy --resolve-image never --detach=true -c eixo-whatsapp.yml eixowhatsapp
  fi
}

# Roda as migrações do banco num container avulso, com a imagem da versão
# gravada. O entrypoint espera o Postgres responder antes de começar.
migra() {
  local versao="${1:-$(conf VERSAO)}"
  echo "Migrando o banco para a versão $versao..."
  timeout 900 docker run --rm --network eixo_interno --env-file "$CONF/.env" \
    --entrypoint sh "$(conf IMAGEM):$versao" docker/entrypoints/rails.sh \
    bundle exec rails db:chatwoot_prepare >/tmp/eixo-migracao.log 2>&1 \
    || { tail -n 40 /tmp/eixo-migracao.log; echo "A migração falhou (log completo em /tmp/eixo-migracao.log)."; exit 1; }
  echo "Banco em dia."
}

# Cópia do banco em /opt/eixo-app/backups, guardando as 7 mais recentes.
backup() {
  local id
  id="$(docker ps -q -f name=${STACK}_eixo-postgres | head -n1)"
  [[ -n "$id" ]] || { echo "O Postgres do EIXO não está rodando; sem backup."; return 1; }
  mkdir -p /opt/eixo-app/backups
  local arq="/opt/eixo-app/backups/eixo-$(date +%Y%m%d-%H%M%S).dump"
  docker exec "$id" pg_dump -U postgres -Fc chatwoot > "$arq"
  chmod 600 "$arq"
  ls -1 /opt/eixo-app/backups/eixo-*.dump | sort | head -n -7 | xargs -r rm -f
  echo "Backup: $arq ($(du -h "$arq" | cut -f1))"
}

# Lê e grava uma variável do .env do EIXO.
env_eixo() { grep -m1 "^$1=" "$CONF/.env" 2>/dev/null | cut -d= -f2- || true; }

grava_env() {
  sed -i "/^$1=/d" "$CONF/.env"
  echo "$1=$2" >> "$CONF/.env"
}

# Roda uma tarefa de credenciais num container avulso: credenciais <tarefa> [versão]
credenciais() {
  timeout 900 docker run --rm --network eixo_interno --env-file "$CONF/.env" -e "EXIGIR=${EXIGIR:-}" \
    --entrypoint sh "$(conf IMAGEM):${2:-$(conf VERSAO)}" docker/entrypoints/rails.sh \
    bundle exec rails "credentials:$1" >/tmp/eixo-credenciais.log 2>&1 \
    || { tail -n 30 /tmp/eixo-credenciais.log; echo "Falhou: credentials:$1 (log em /tmp/eixo-credenciais.log)."; return 1; }
  grep -E 'records|sealed=' /tmp/eixo-credenciais.log || true
}

# "0.8.0-beta.21" vem antes de "0.8.0-beta.25", que vem antes de "0.8.0".
mais_antiga() {
  [[ "$1" != "$2" && "$(printf '%s\n%s\n' "${1//-/\~}" "${2//-/\~}" | sort -V | head -n1)" == "${1//-/\~}" ]]
}

reinicia() {
  docker service update --force --detach=true ${STACK}_eixo-rails >/dev/null
  docker service update --force --detach=true ${STACK}_eixo-sidekiq >/dev/null
}

# /health sinaliza liveness ao Swarm. A liberação da versão exige Postgres e Redis.
rails_pronto() {
  docker exec "$1" wget -q -T 4 -O - http://127.0.0.1:3000/api |
    docker exec -i "$1" ruby -rjson -e '
      health = JSON.parse(STDIN.read)
      dependencies_ready = health.values_at("data_services", "queue_services") == ["ok", "ok"]
      expected_version = ARGV.fetch(0)
      exit(dependencies_ready && (expected_version == "latest" || health["version"] == expected_version))
    ' "$2" 2>/dev/null
}

# Espera o Rails da versão desejada ficar pronto para o teste de fumaça.
espera_rails() {
  local versao="${1:-$(conf VERSAO)}"
  echo -n "Esperando o EIXO responder"
  for _ in $(seq 1 60); do
    local id estado
    # Enquanto o Swarm troca o container, o antigo ainda responde: espera a troca.
    estado="$(docker service inspect ${STACK}_eixo-rails --format '{{if .UpdateStatus}}{{.UpdateStatus.State}}{{end}}')"
    if [[ "$estado" == "updating" || "$estado" == "rollback_started" ]]; then echo -n "."; sleep 10; continue; fi
    if [[ "$estado" == "rollback_completed" || "$estado" == "paused" ]]; then
      echo; echo "A atualização do rails falhou e o Swarm voltou o container anterior ($estado)."
      echo "Veja: docker service logs ${STACK}_eixo-rails --tail 100"; return 1
    fi
    id="$(docker ps -q -f "label=com.docker.swarm.service.name=${STACK}_eixo-rails" \
      -f "ancestor=$(conf IMAGEM):$versao" -f health=healthy | head -n1 || true)"
    if [[ -n "$id" ]] && rails_pronto "$id" "$versao"; then echo " ok."; return 0; fi
    echo -n "."; sleep 10
  done
  echo; echo "O Rails da versão esperada não ficou pronto em 10 minutos (HTTP, Postgres e Redis). Veja: docker service logs ${STACK}_eixo-rails --tail 100"
  return 1
}
FIM
