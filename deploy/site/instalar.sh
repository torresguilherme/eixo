#!/usr/bin/env bash
# Instala (ou atualiza) o serviço do site na VPS: envia o nginx.conf e a stack
# e roda o docker stack deploy. Só é preciso rodar de novo se mudar o domínio,
# o nginx.conf ou a stack. Para atualizar o conteúdo do site use o publicar.sh.
#
#   ./deploy/site/instalar.sh seudominio.com
set -euo pipefail

DOMINIO="${1:?Uso: instalar.sh seudominio.com}"
VPS_HOST="${VPS_HOST:-root@66.94.114.136}"
VPS_CHAVE="${VPS_CHAVE:-$HOME/.ssh/eixo_vps}"
AQUI="$(cd "$(dirname "$0")" && pwd)"
SSH=(ssh -i "$VPS_CHAVE" -o BatchMode=yes "$VPS_HOST")

# O domínio principal e o www respondem pelo mesmo site.
REGRA="Host(\`$DOMINIO\`) || Host(\`www.$DOMINIO\`)"
RESOLVER="letsencryptresolver"
[[ "$DOMINIO" == *.invalid ]] && RESOLVER=""   # teste local, sem certificado

"${SSH[@]}" "mkdir -p /opt/eixo-site/conf /opt/eixo-site/releases"
"${SSH[@]}" "cat > /opt/eixo-site/conf/nginx.conf" < "$AQUI/nginx.conf"
"${SSH[@]}" "cat > /opt/eixo-site/conf/eixo-site.yml" < "$AQUI/eixo-site.yml"
"${SSH[@]}" "cd /opt/eixo-site/conf && REGRA_HOST='$REGRA' CERT_RESOLVER='$RESOLVER' docker stack deploy -c eixo-site.yml eixo"
echo "Serviço eixo_site configurado para $DOMINIO."
