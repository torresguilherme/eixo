#!/usr/bin/env bash
# Atualiza o app EIXO na VPS para outra versão da imagem publicada no GHCR.
#
#   ./deploy/app/atualizar.sh 0.5.0     vai para a versão 0.5.0 (sem o "v")
#   ./deploy/app/atualizar.sh           baixa de novo a versão atual (ex.: latest)
#   ./deploy/app/atualizar.sh --voltar  volta para a versão anterior
#
# Antes de migrar o banco, faz um backup em /opt/eixo-app/backups. Também serve
# para aplicar mudanças feitas no /opt/eixo-app/conf/.env da VPS.
set -euo pipefail

AQUI="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=comum.sh
. "$AQUI/comum.sh"

ALVO="${1:-}"

# A stack pode ter mudado no repositório: envia a versão atual dela.
tr -d '\r' < "$AQUI/eixo-app.yml" | "${SSH[@]}" "cat > $CONF/eixo-app.yml"
tr -d '\r' < "$AQUI/eixo-whatsapp.yml" | "${SSH[@]}" "cat > $CONF/eixo-whatsapp.yml"

"${SSH[@]}" bash -s -- "$ALVO" <<EOF
$FUNCOES_VPS
ALVO="\${1:-}"
[[ -f \$CONF/stack.conf ]] || { echo "O EIXO não está instalado nesta VPS. Use o instalar.sh."; exit 1; }

ATUAL="\$(conf VERSAO)"
if [[ "\$ALVO" == "--voltar" ]]; then
  ALVO="\$(conf VERSAO_ANTERIOR)"
  [[ -n "\$ALVO" ]] || { echo "Não há versão anterior registrada."; exit 1; }
  echo "Voltando de \$ATUAL para \$ALVO."
  echo "Atenção: migrações de banco não são desfeitas. Se a versão nova mudou o banco,"
  echo "restaure o backup feito antes da atualização (veja o README)."
fi
ALVO="\${ALVO:-\$ATUAL}"
ALVO="\${ALVO#v}"

echo "Baixando \$(conf IMAGEM):\$ALVO..."
docker pull -q "\$(conf IMAGEM):\$ALVO" >/dev/null

backup
[[ "\$ALVO" != "\$ATUAL" ]] && grava_conf VERSAO_ANTERIOR "\$ATUAL"
grava_conf VERSAO "\$ALVO"
migra
implanta
# Com a mesma tag (latest, ou só uma mudança no .env), força os containers novos.
if [[ "\$ALVO" == "\$ATUAL" ]]; then
  docker service update --force --detach=true \${STACK}_eixo-rails >/dev/null
  docker service update --force --detach=true \${STACK}_eixo-sidekiq >/dev/null
fi
espera_rails
echo "EIXO na versão \$ALVO."
EOF

# Só a instalação oficial tem site e releases para atualizar.
if [[ "$("${SSH[@]}" "sed -n 's/^DOMINIO=//p' $CONF/stack.conf")" == "app.eixocrm.cv" ]]; then
  "$AQUI/../encerrar-publicacao.sh" || {
    echo "O app está no ar, mas as informações públicas ficaram desatualizadas."
    echo "Corrija o motivo acima e rode: ./deploy/encerrar-publicacao.sh"
    exit 1
  }
fi
