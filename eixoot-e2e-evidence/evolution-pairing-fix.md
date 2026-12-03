# Correção do pareamento Evolution (WhatsApp não oficial)

Instância testada: `eixoot_modtest`, Evolution em `http://localhost:8280`, inbox 179
("Aurora WhatsApp"), conta 1.

## Sintoma
Ao escanear o QR no celular, o WhatsApp responde **"Não é possível conectar novos
dispositivos no momento. Tente novamente mais tarde."** — igualmente para
**os dois números** (61 99187 0277 e 61 98549582). A instância fica `connecting`
e o número nunca é detectado.

## Causa raiz (externa ao app)
É um bug de protocolo do Baileys, não um bloqueio do número:

- Desde ~28/07/2026 o WhatsApp passou a enviar uma etapa nova no registro de
  dispositivo companheiro: `<notification type='companion_reg_refresh'>` após a
  leitura do QR.
- O Baileys **dá ack e descarta** essa notificação, então `pair-success` nunca é
  emitido e o pareamento falha em silêncio (o reservatório de refs do QR seca).
- Isso afeta **todo cliente aberto** (reproduzido também no whatsmeow).
- A imagem `evoapicloud/evolution-api:v2.3.7` (e a `v2.3.8`, `latest` e `homolog`
  2.4.0) usa Baileys `7.0.0-rc.9`, que **não trata** `companion_reg_refresh`.

Referências: WhiskeySockets/Baileys#2737 e #2765;
evolution-foundation/evolution-api#2727.

## Evidência na instalação
- `GET /instance/fetchInstances` → `connectionStatus: "connecting"`, `number: null`
  em todas as tentativas.
- `grep -rl companion_reg_refresh /evolution/node_modules/baileys/lib` na imagem
  oficial → **0 arquivos**.
- Imagens oficiais mais novas (`v2.3.8`, `latest`, `homolog`) → também **0**.
- Lado do Chatwoot íntegro: webhook `/webhooks/evolution/<instance>?webhook_token=`
  responde **HTTP 200**; a Evolution gera e entrega `QRCODE_UPDATED`.

## Correção
Imagem derivada `docker/evolution/Dockerfile` (base `evoapicloud/evolution-api:v2.3.7`):

- Instala `baileys@7.0.0-rc14` (registry npm oficial) e aplica via `patch-package`
  o diff `patches/baileys+7.0.0-rc14.patch` — o patch auditável do PR upstream
  #2727, que só toca `node_modules/baileys/lib/{Socket/messages-recv.js,
  Socket/socket.js, Utils/companion-reg-client-utils.{js,d.ts}}`.
- O build **falha** se o handler não estiver presente (verificação explícita), para
  não publicar um pareamento silenciosamente quebrado.
- Os composes (`docker-compose.yaml`, `.production.yaml`, `.test.yaml` e o
  `docker-compose.modtest.yaml`) agora fazem `build: ./docker/evolution` com a
  imagem `eixoot/evolution-api:2.3.7-baileys-pairing`.

Verificação pós-build:
- Imagem em uso: Evolution `2.3.7` + Baileys `7.0.0-rc14`.
- `grep -rl companion_reg_refresh /evolution/node_modules/baileys/lib` → **3 arquivos**.
- `npx patch-package` → `baileys@7.0.0-rc14 ✔`.

## Notas
- Trocar a tag da imagem oficial **não** resolve: nenhuma versão publicada até
  02/12/2026 (2.3.8 / latest / homolog 2.4.0) traz o fix.
- Quando o Baileys lançar o fix em release, remover a imagem derivada e voltar
  para `evoapicloud/evolution-api`.
- Baileys é WhatsApp Web não oficial: viola os Termos de Uso e pode banir o
  número. Use um número dedicado.
