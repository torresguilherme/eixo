#!/usr/bin/env bash
# Publica o site (public/landing) na VPS.
#
#   ./deploy/site/publicar.sh            envia a versão atual da pasta public/landing
#   ./deploy/site/publicar.sh --voltar   volta para a versão publicada antes desta
#
# Envia a pasta como está neste computador. Depois de publicar uma versão do app,
# use o deploy/encerrar-publicacao.sh, que envia o que está na main.
#
# Precisa só de acesso SSH por chave à VPS (configure VPS_HOST e VPS_CHAVE se mudar).
set -euo pipefail

VPS_HOST="${VPS_HOST:-root@66.94.114.136}"
VPS_CHAVE="${VPS_CHAVE:-$HOME/.ssh/eixo_vps}"
DESTINO="/opt/eixo-site"
MANTER=5

AQUI="$(cd "$(dirname "$0")" && pwd)"
ORIGEM="$(cd "${EIXO_SITE_ORIGEM:-$AQUI/../../public/landing}" && pwd)"
SSH=(ssh -i "$VPS_CHAVE" -o BatchMode=yes "$VPS_HOST")

if [[ "${1:-}" == "--voltar" ]]; then
  "${SSH[@]}" "set -e; cd $DESTINO
    atual=\$(readlink atual)
    anterior=\$(ls -1d releases/* | sort | grep -B1 -x \"\$atual\" | head -n1)
    if [[ -z \"\$anterior\" || \"\$anterior\" == \"\$atual\" ]]; then echo 'Não há versão anterior.'; exit 1; fi
    ln -sfn \"\$anterior\" atual.tmp && mv -T atual.tmp atual
    echo \"No ar agora: \$anterior\""
  exit 0
fi

[[ -f "$ORIGEM/index.html" ]] || { echo "Não achei $ORIGEM/index.html"; exit 1; }
VERSAO="$(date +%Y%m%d-%H%M%S)"
echo "Enviando $ORIGEM -> $VPS_HOST:$DESTINO/releases/$VERSAO"

# Empacota a pasta e descompacta direto na VPS, numa pasta nova. Os rascunhos de
# tela (_mockups) ficam fora: não são parte do site.
tar -C "$ORIGEM" --exclude='./_mockups' -czf - . | "${SSH[@]}" "set -e
  mkdir -p $DESTINO/releases/$VERSAO
  tar -xzf - -C $DESTINO/releases/$VERSAO
  test -f $DESTINO/releases/$VERSAO/index.html
  find $DESTINO/releases/$VERSAO -type d -exec chmod 755 {} +
  find $DESTINO/releases/$VERSAO -type f -exec chmod 644 {} +
  cd $DESTINO
  ln -sfn releases/$VERSAO atual.tmp && mv -T atual.tmp atual
  ls -1d releases/* | sort | head -n -$MANTER | xargs -r rm -rf"

echo "Pronto: versão $VERSAO no ar."
