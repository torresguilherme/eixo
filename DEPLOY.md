# EIXOOT — Guia de deploy (VPS com Docker)

Este documento descreve como publicar o EIXOOT em um servidor (VPS) usando Docker e Docker Compose, com domínio próprio e HTTPS.

> O EIXOOT é construído sobre o **Chatwoot**. Usamos uma **imagem própria** (`eixoot/eixoot`), construída a partir deste repositório, em vez da imagem oficial `chatwoot/chatwoot`. O arquivo **`docker-compose.eixoot.yaml`** já traz tudo pronto: Rails + Sidekiq + PostgreSQL (pgvector) + Redis + **Evolution API** (WhatsApp).

---

## 1. Requisitos do servidor

| Recurso | Mínimo | Recomendado |
| --- | --- | --- |
| CPU | 2 vCPU | 4 vCPU |
| RAM | 4 GB | 8 GB |
| Disco | 40 GB SSD | 80 GB SSD |
| Sistema | Ubuntu 22.04/24.04 LTS + Docker + Docker Compose v2 | — |

Também são necessários:

- Um **domínio** (ou subdomínio) apontando para o IP da VPS, por exemplo `app.suaempresa.com`.
- Portas **80** e **443** liberadas.

---

## 2. Preparar o servidor

```bash
sudo apt-get update && sudo apt-get upgrade -y
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker "$USER"   # faça logout/login depois
docker --version && docker compose version
```

---

## 3. Obter o código

```bash
git clone https://github.com/torresguilherme/eixoot.git
cd eixoot
```

---

## 4. Configurar variáveis de ambiente

```bash
cp .env.example .env
```

Edite o `.env` e defina **no mínimo**:

| Variável | Descrição |
| --- | --- |
| `SECRET_KEY_BASE` | Chave das sessões. Gere com `openssl rand -hex 64`. |
| `FRONTEND_URL` | URL pública, ex.: `https://app.suaempresa.com`. |
| `POSTGRES_PASSWORD` | Senha do banco. |
| `REDIS_PASSWORD` | Senha do Redis. |
| `ACTIVE_RECORD_ENCRYPTION_*` | Necessário para MFA/2FA. Gere com `rails db:encryption:init`. |
| `EVOLUTION_API_KEY` | Chave global da Evolution API (WhatsApp). |
| `EVOLUTION_SERVER_URL` | URL pública da Evolution, ex.: `https://evolution.suaempresa.com`. |
| `EVOLUTION_DATABASE_PASSWORD` | Senha do Postgres próprio da Evolution. |

> Para o e-mail transacional, configure `SMTP_*` e troque `MAILER_SENDER_EMAIL` (o padrão ainda é `Chatwoot <accounts@chatwoot.com>`).

> ⚠️ **Nunca** faça commit do `.env`. Ele já está no `.gitignore`.

---

## 5. Construir e subir

```bash
# 1) Construir a imagem EIXOOT (Rails + assets de produção)
docker compose -f docker-compose.eixoot.yaml build

# 2) Subir banco e cache primeiro
docker compose -f docker-compose.eixoot.yaml up -d postgres redis

# 3) Preparar o banco (cria/migra)
docker compose -f docker-compose.eixoot.yaml run --rm rails bundle exec rails db:prepare

# 4) Subir tudo (Rails, Sidekiq, Evolution API e suas dependências)
docker compose -f docker-compose.eixoot.yaml up -d
```

Acompanhe os logs:

```bash
docker compose -f docker-compose.eixoot.yaml logs -f rails
```

Acesse `http://<IP_DO_SERVIDOR>:3000` (ou pelo domínio, após o passo 6) e crie o **primeiro usuário** em `/app/login` — o primeiro cadastro vira administrador da conta.

> Para atualizar a imagem quando o código mudar: `EIXOOT_VERSION=0.1.1 docker compose -f docker-compose.eixoot.yaml build` (a tag vem da variável `EIXOOT_VERSION`, padrão `latest`).

---

## 6. Domínio + HTTPS (Nginx)

```nginx
upstream eixoot_app { server 127.0.0.1:3000; }
upstream eixoot_evolution { server 127.0.0.1:8080; }

server {
    listen 443 ssl;
    server_name app.suaempresa.com;

    ssl_certificate     /etc/letsencrypt/live/app.suaempresa.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/app.suaempresa.com/privkey.pem;

    client_max_body_size 100M;

    location / {
        proxy_pass http://eixoot_app;
        proxy_set_header Host              $host;
        proxy_set_header X-Real-IP         $remote_addr;
        proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # WebSocket (ActionCable)
    location /cable {
        proxy_pass http://eixoot_app;
        proxy_http_version 1.1;
        proxy_set_header Upgrade    $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host       $host;
    }
}

# Evolution API (opcional: exponha só se for usar o WhatsApp não oficial)
server {
    listen 443 ssl;
    server_name evolution.suaempresa.com;

    ssl_certificate     /etc/letsencrypt/live/evolution.suaempresa.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/evolution.suaempresa.com/privkey.pem;

    location / {
        proxy_pass http://eixoot_evolution;
        proxy_set_header Host              $host;
        proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

```bash
sudo certbot --nginx -d app.suaempresa.com -d evolution.suaempresa.com
```

Ajuste `FRONTEND_URL=https://app.suaempresa.com` e `EVOLUTION_SERVER_URL=https://evolution.suaempresa.com` no `.env` e recrie os containers:

```bash
docker compose -f docker-compose.eixoot.yaml up -d
```

---

## 7. Atualizações

```bash
git pull
docker compose -f docker-compose.eixoot.yaml build
docker compose -f docker-compose.eixoot.yaml run --rm rails bundle exec rails db:migrate
docker compose -f docker-compose.eixoot.yaml up -d
```

---

## 8. Backup

```bash
# Banco do Chatwoot
docker compose -f docker-compose.eixoot.yaml exec postgres \
  pg_dump -U "${POSTGRES_USERNAME:-chatwoot}" "${POSTGRES_DATABASE:-chatwoot_production}" \
  > backup-db-$(date +%F).sql

# Arquivos enviados (storage)
docker run --rm -v eixoot_storage_data:/data -v "$PWD":/backup alpine \
  tar czf /backup/storage-$(date +%F).tar.gz -C /data .
```

Guarde os backups fora do servidor e teste a restauração periodicamente.

---

## 9. Marca (opcional)

Após o primeiro login, ajuste a identidade no painel de **Super Admin** (ou em `config/installation_config.yml`):

- `INSTALLATION_NAME`, `BRAND_NAME` → `EIXOOT`
- `LOGO`, `LOGO_DARK`, `LOGO_THUMBNAIL` → `brand-assets/*.svg`
- `BRAND_URL`, `TERMS_URL`, `PRIVACY_URL` → URLs próprias

---

## Referência

- Variáveis de ambiente: veja os comentários em [`.env.example`](./.env.example).
- Arquitetura e visão do produto: [`PROJECT.md`](./PROJECT.md).
- Integração WhatsApp via Evolution: [`docs/WHATSAPP_EVOLUTION_INTEGRATION.md`](./docs/WHATSAPP_EVOLUTION_INTEGRATION.md).
- Canais Meta (WhatsApp oficial / Instagram / Facebook): [`docs/meta_channels_setup.md`](./docs/meta_channels_setup.md).
