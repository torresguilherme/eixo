#!/usr/bin/env bash
# Criptografa no banco as credenciais dos canais e das integrações do EIXO.
#
#   ./deploy/app/criptografar.sh                         cria as chaves (se faltarem) e criptografa
#   ./deploy/app/criptografar.sh --situacao              só conta o que está cifrado e o que está em texto
#   ./deploy/app/criptografar.sh --copiar-chaves ARQUIVO traz uma cópia das chaves para este computador
#   ./deploy/app/criptografar.sh --trocar-chave          cria uma chave nova e cifra tudo de novo com ela
#
# Precisa da versão 0.8.0-beta.25 ou mais nova no ar. Faz um backup antes de mudar qualquer coisa.
# Sem as chaves, um backup do banco não serve para reconectar os canais: guarde a cópia delas em
# outro lugar que não a VPS. Detalhes: docs/CRIPTOGRAFIA_CREDENCIAIS.md
set -euo pipefail

AQUI="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=comum.sh
. "$AQUI/comum.sh"

ACAO="${1:-}"

if [[ "$ACAO" == "--copiar-chaves" ]]; then
  ARQUIVO="${2:?Diga em que arquivo guardar as chaves}"
  [[ -e "$ARQUIVO" ]] && { echo "$ARQUIVO já existe. Escolha outro nome."; exit 1; }
  (umask 077; "${SSH[@]}" "grep -E '^ACTIVE_RECORD_ENCRYPTION_' $CONF/.env" > "$ARQUIVO") \
    || { rm -f "$ARQUIVO"; echo "Esta instalação ainda não tem chaves."; exit 1; }
  echo "Chaves guardadas em $ARQUIVO. Leve este arquivo para um cofre de senhas."
  exit 0
fi

"${SSH[@]}" bash -s -- "$ACAO" <<EOF
$FUNCOES_VPS
ACAO="\${1:-}"
[[ -f \$CONF/stack.conf ]] || { echo "O EIXO não está instalado nesta VPS."; exit 1; }
P=ACTIVE_RECORD_ENCRYPTION

if [[ "\$ACAO" == "--situacao" ]]; then credenciais status; exit; fi
[[ -z "\$ACAO" || "\$ACAO" == "--trocar-chave" ]] || { echo "Opção desconhecida: \$ACAO"; exit 1; }

# Para aqui se a versão no ar não tiver a tarefa, ou se houver algo que as chaves atuais não leem.
credenciais status
backup
cp -p \$CONF/.env \$CONF/.env.antes-da-criptografia

if [[ "\$ACAO" == "--trocar-chave" ]]; then
  [[ "\$(env_eixo ENCRYPT_CHANNEL_CREDENTIALS)" == "true" ]] || { echo "Criptografe primeiro, sem opções."; exit 1; }
  ANTERIORES="\$(env_eixo \${P}_PREVIOUS_PRIMARY_KEYS)"
  grava_env \${P}_PREVIOUS_PRIMARY_KEYS "\${ANTERIORES:+\$ANTERIORES,}\$(env_eixo \${P}_PRIMARY_KEY)"
  grava_env \${P}_PRIMARY_KEY "\$(openssl rand -hex 32)"
else
  for CHAVE in PRIMARY_KEY DETERMINISTIC_KEY KEY_DERIVATION_SALT; do
    [[ -n "\$(env_eixo \${P}_\$CHAVE)" ]] || grava_env \${P}_\$CHAVE "\$(openssl rand -hex 32)"
  done
  grava_env ENCRYPT_CHANNEL_CREDENTIALS true
fi

# O app precisa conhecer as chaves antes de existir algo cifrado com elas.
implanta
reinicia
espera_rails
[[ "\$ACAO" == "--trocar-chave" ]] && credenciais rotate || credenciais encrypt
EXIGIR=sim credenciais status
echo "Credenciais criptografadas."
EOF

echo "Agora guarde uma cópia das chaves fora da VPS:"
echo "  ./deploy/app/criptografar.sh --copiar-chaves chaves-eixo.txt"
