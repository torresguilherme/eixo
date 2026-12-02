# Evolution API with the Baileys device-pairing fix.
#
# WhatsApp changed the companion device registration flow (~2026-07-28) to send a
# `companion_reg_refresh` notification. Baileys acknowledges it and discards it,
# so `pair-success` is never emitted and QR pairing silently fails: the phone
# shows "couldn't link device / nao foi possivel conectar no momento" for every
# number, and the QR reference pool drains. No published Evolution (up to 2.3.8
# and 2.4.0) or Baileys (up to 7.0.0-rc14) release contains the handler; the fix
# only exists in the unmerged upstream pull requests:
#   - https://github.com/WhiskeySockets/Baileys/pull/2765
#   - https://github.com/evolution-foundation/evolution-api/pull/2727
#
# This image pins Baileys 7.0.0-rc14 and applies the upstream fix through the
# patch-package mechanism that Evolution itself uses. Once Baileys ships the fix
# in a release, drop this override and point the composes back at the plain
# `evoapicloud/evolution-api` image.
FROM evoapicloud/evolution-api:v2.3.7

WORKDIR /evolution

# `patches/baileys+7.0.0-rc14.patch` is the audited diff from the upstream PR.
# Scripts are skipped so the image's `husky` prepare hook does not run here.
COPY patches/ /evolution/patches/
RUN npm install --no-audit --no-fund --ignore-scripts baileys@7.0.0-rc14 patch-package \
 && npx patch-package \
 && rm -rf /root/.npm

# Fail the build if the pairing fix did not actually land, instead of shipping a
# silently broken pairing flow.
RUN grep -rl "companion_reg_refresh" /evolution/node_modules/baileys/lib >/dev/null \
 || (echo "error: Baileys companion_reg_refresh fix is missing" >&2; exit 1)
