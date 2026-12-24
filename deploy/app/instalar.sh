#!/usr/bin/env bash
# Instala o app EIXO na VPS (Docker Swarm + Traefik), ou muda o domínio dele.
#
#   ./deploy/app/instalar.sh app.seudominio.com                 só o EIXO
#   ./deploy/app/instalar.sh app.seudominio.com --whatsapp      com o WhatsApp não oficial
#   ./deploy/app/instalar.sh app.seudominio.com --versao 0.4.0  uma versão específica
#
# Pode rodar de novo sem medo: as senhas geradas na primeira vez são mantidas.
# O DNS do domínio precisa apontar para a VPS antes, para o HTTPS funcionar.
# Para atualizar a versão depois de instalado, use o atualizar.sh.
set -euo pipefail

AQUI="$(cd "$(dirname "$0")" && pwd)"
RAIZ="$(cd "$AQUI/../.." && pwd)"
# shellcheck source=comum.sh
. "$AQUI/comum.sh"

DOMINIO=""; WHATSAPP="nao"; VERSAO="latest"; FORCAR="nao"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --whatsapp) WHATSAPP="sim" ;;
    --versao) VERSAO="${2:?--versao precisa de um valor, ex.: 0.4.0}"; shift ;;
    --forcar) FORCAR="sim" ;;
    -*) echo "Opção desconhecida: $1"; exit 1 ;;
    *) DOMINIO="$1" ;;
  esac
  shift
done
[[ -n "$DOMINIO" ]] || { sed -n '2,10p' "$0"; exit 1; }

echo "Instalando o EIXO em https://$DOMINIO (versão $VERSAO, WhatsApp: $WHATSAPP)"

# 1. Memória: o EIXO usa ~1 GB em repouso, e a Evolution mais ~300 MB. Sem
# folga, o servidor inteiro (e as outras aplicações dele) pode travar.
PRECISA_MB=1500; [[ "$WHATSAPP" == "sim" ]] && PRECISA_MB=1900
LIVRE_MB="$("${SSH[@]}" "awk '/MemAvailable/ {print int(\$2/1024)}' /proc/meminfo")"
JA_RODA="$("${SSH[@]}" "docker service ls -q -f name=${STACK}_eixo-rails" || true)"
if [[ -z "$JA_RODA" && "$LIVRE_MB" -lt "$PRECISA_MB" && "$FORCAR" != "sim" ]]; then
  echo "A VPS tem só ${LIVRE_MB} MB de memória disponível e o EIXO precisa de ~${PRECISA_MB} MB."
  echo "Libere memória (pare serviços sem uso) ou aumente a VPS. Para instalar mesmo assim: --forcar"
  exit 1
fi

# 2. Arquivos de configuração e senhas (geradas uma vez, na própria VPS).
"${SSH[@]}" "mkdir -p $CONF && chmod 700 $CONF"
tr -d '\r' < "$AQUI/eixo-app.yml" | "${SSH[@]}" "cat > $CONF/eixo-app.yml"
tr -d '\r' < "$AQUI/eixo-whatsapp.yml" | "${SSH[@]}" "cat > $CONF/eixo-whatsapp.yml"

"${SSH[@]}" bash -s -- "$DOMINIO" "$VERSAO" "$WHATSAPP" "$IMAGEM_BASE" <<EOF
$FUNCOES_VPS
DOMINIO="\$1"; VERSAO="\$2"; WHATSAPP="\$3"; IMAGEM="\$4"
senha() { openssl rand -hex "\${1:-24}"; }

if [[ ! -f \$CONF/.env ]]; then
  REDIS_SENHA="\$(senha)"
  cat > \$CONF/.env <<ENV
# Configuração do EIXO. Gerado pelo deploy/app/instalar.sh; edite à vontade e
# rode o atualizar.sh para aplicar. Veja as demais opções no .env.example do repositório.
SECRET_KEY_BASE=\$(senha 64)
# Chaves que protegem as credenciais dos canais. Guarde uma cópia fora da VPS (criptografar.sh --copiar-chaves).
ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY=\$(senha 32)
ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY=\$(senha 32)
ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT=\$(senha 32)
ENCRYPT_CHANNEL_CREDENTIALS=true
FRONTEND_URL=https://\$DOMINIO
DEFAULT_LOCALE=pt_BR
ENABLE_ACCOUNT_SIGNUP=false
FORCE_SSL=false
RAILS_ENV=production
NODE_ENV=production
INSTALLATION_ENV=docker
RAILS_LOG_TO_STDOUT=true
LOG_LEVEL=info
RAILS_MAX_THREADS=5
WEB_CONCURRENCY=0
SIDEKIQ_CONCURRENCY=5

POSTGRES_HOST=eixo-postgres
POSTGRES_PORT=5432
POSTGRES_USERNAME=postgres
POSTGRES_DATABASE=chatwoot
POSTGRES_PASSWORD=\$(senha)
REDIS_PASSWORD=\$REDIS_SENHA
REDIS_URL=redis://:\$REDIS_SENHA@eixo-redis:6379

ACTIVE_STORAGE_SERVICE=local

# E-mail (convites, redefinição de senha). Sem SMTP o EIXO funciona, mas não envia e-mails.
MAILER_SENDER_EMAIL=EIXO <no-reply@\$DOMINIO>
SMTP_ADDRESS=
SMTP_PORT=587
SMTP_USERNAME=
SMTP_PASSWORD=
SMTP_AUTHENTICATION=login
SMTP_ENABLE_STARTTLS_AUTO=true

EVOLUTION_API_URL=http://eixo-evolution:8080
EVOLUTION_WEBHOOK_URL=http://eixo-rails:3000
EVOLUTION_API_KEY=\$(senha 32)
ENV
  chmod 600 \$CONF/.env
  echo "Criado \$CONF/.env com senhas novas."
else
  sed -i "s#^FRONTEND_URL=.*#FRONTEND_URL=https://\$DOMINIO#" \$CONF/.env
  echo "Mantido o \$CONF/.env que já existia (domínio atualizado)."
fi

if [[ "\$WHATSAPP" == "sim" && ! -f \$CONF/evolution.env ]]; then
  CHAVE="\$(grep -m1 '^EVOLUTION_API_KEY=' \$CONF/.env | cut -d= -f2-)"
  BANCO="\$(senha)"
  cat > \$CONF/evolution.env <<ENV
AUTHENTICATION_API_KEY=\$CHAVE
POSTGRES_PASSWORD=\$BANCO
DATABASE_CONNECTION_URI=postgresql://evolution:\$BANCO@eixo-evolution-postgres:5432/evolution?schema=public
ENV
  chmod 600 \$CONF/evolution.env
fi

grava_conf DOMINIO "\$DOMINIO"
grava_conf IMAGEM "\$IMAGEM"
grava_conf VERSAO "\$VERSAO"
grava_conf WHATSAPP "\$WHATSAPP"

docker network inspect eixo_interno >/dev/null 2>&1 \
  || docker network create --driver overlay --attachable eixo_interno >/dev/null
EOF

# 3. Imagem da Evolution com a correção de pareamento, construída na VPS.
if [[ "$WHATSAPP" == "sim" ]]; then
  echo "Construindo a imagem da Evolution na VPS..."
  tar -C "$RAIZ/docker/evolution" -czf - . | "${SSH[@]}" "set -e
    rm -rf /tmp/eixo-evolution && mkdir -p /tmp/eixo-evolution
    tar -xzf - -C /tmp/eixo-evolution
    docker build -q -t eixo-evolution:2.3.7-baileys-pairing /tmp/eixo-evolution >/dev/null
    rm -rf /tmp/eixo-evolution"
fi

# 4. Baixa a imagem, sobe Postgres/Redis, prepara o banco e reinicia o app.
"${SSH[@]}" bash -s <<EOF
$FUNCOES_VPS
echo "Baixando \$(conf IMAGEM):\$(conf VERSAO)..."
docker pull -q "\$(conf IMAGEM):\$(conf VERSAO)" >/dev/null
implanta
migra
docker service update --force --detach=true \${STACK}_eixo-rails >/dev/null
docker service update --force --detach=true \${STACK}_eixo-sidekiq >/dev/null
espera_rails
EOF

echo
echo "Pronto: https://$DOMINIO"
echo "Na primeira visita, o EIXO pede para criar a conta de administrador."
