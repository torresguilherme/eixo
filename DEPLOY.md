# EIXOOT — Guia de deploy (VPS com Docker)

Este documento resume como publicar o EIXOOT em um servidor (VPS) usando Docker e Docker Compose, com domínio próprio e HTTPS.

> O EIXOOT é construído sobre o **Chatwoot**. O fluxo de instalação é o mesmo; a diferença é que usamos uma **imagem própria** (`eixoot`) construída a partir deste repositório, em vez da imagem oficial `chatwoot/chatwoot`.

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
# Atualizar o sistema
sudo apt-get update && sudo apt-get upgrade -y

# Instalar Docker + Compose (script oficial)
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker "$USER"   # faça logout/login depois
docker --version && docker compose version
```

---

## 3. Obter o código

```bash
git clone https://github.com/<SEU_USUARIO>/eixoot.git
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
| `SECRET_KEY_BASE` | Chave secreta das sessões. Gere com `openssl rand -hex 64`. |
| `FRONTEND_URL` | URL pública, ex.: `https://app.suaempresa.com`. |
| `POSTGRES_PASSWORD` | Senha do banco (usada no Compose e pelo Rails). |
| `REDIS_PASSWORD` | Senha do Redis. |
| `ACTIVE_RECORD_ENCRYPTION_*` | Necessário para MFA/2FA. Gere com `rails db:encryption:init`. |

Opcionais relevantes para o EIXOOT (apenas se você usar a **Evolution API** para WhatsApp):

| Variável | Descrição |
| --- | --- |
| `EVOLUTION_API_KEY` | Chave global da Evolution API (`apikey`). |
| `EVOLUTION_SERVER_URL` | URL pública da Evolution, ex.: `https://evolution.suaempresa.com`. |
| `EVOLUTION_DATABASE_PASSWORD` | Senha do Postgres próprio da Evolution. |

> ⚠️ **Nunca** faça commit do `.env`. Ele já está no `.gitignore`.

---

## 5. Construir a imagem do EIXOOT (produção)

O `docker-compose.production.yaml` padrão aponta para a imagem oficial. Para publicar o EIXOOT, construa uma imagem própria:

```bash
docker build \
  -f docker/Dockerfile \
  --build-arg RAILS_ENV=production \
  --build-arg NODE_ENV=production \
  -t eixoot/eixoot:0.1.0 \
  -t eixoot/eixoot:latest \
  .
```

Depois, no `docker-compose.production.yaml`, troque `image: chatwoot/chatwoot:latest` por `image: eixoot/eixoot:latest` nos serviços `rails` e `sidekiq`. Configure também `POSTGRES_PASSWORD` e `REDIS_PASSWORD` no `.env` (os valores vazios do Compose ficam de fora).

---

## 6. Primeiro boot (migrações e assets)

```bash
# Sobe o banco e o Redis primeiro
docker compose -f docker-compose.production.yaml up -d postgres redis

# Prepara o banco
docker compose -f docker-compose.production.yaml run --rm rails bundle exec rails db:prepare

# Sobe tudo
docker compose -f docker-compose.production.yaml up -d
```

Acesse `http://<IP_DO_SERVIDOR>:3000` (ou pelo domínio, após o passo 7) e crie o **primeiro usuário** em `/app/login` — o primeiro cadastro vira administrador da conta.

---

## 7. Domínio + HTTPS (Nginx)

Exemplo de proxy reverso com Nginx + Certbot:

```nginx
server {
    listen 443 ssl;
    server_name app.suaempresa.com;

    ssl_certificate     /etc/letsencrypt/live/app.suaempresa.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/app.suaempresa.com/privkey.pem;

    client_max_body_size 100M;

    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_set_header Host              $host;
        proxy_set_header X-Real-IP         $remote_addr;
        proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # WebSocket (ActionCable)
    location /cable {
        proxy_pass http://127.0.0.1:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade    $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host       $host;
    }
}
```

```bash
sudo certbot --nginx -d app.suaempresa.com
```

Lembre-se de ajustar `FRONTEND_URL` para `https://app.suaempresa.com` e reiniciar os containers.

---

## 8. Atualizações

```bash
git pull
docker build -f docker/Dockerfile --build-arg RAILS_ENV=production -t eixoot/eixoot:latest .
docker compose -f docker-compose.production.yaml run --rm rails bundle exec rails db:migrate
docker compose -f docker-compose.production.yaml up -d
```

---

## 9. Backup

Faça backup dos **volumes** (arquivos) e do **banco**:

```bash
# Banco
docker compose -f docker-compose.production.yaml exec postgres \
  pg_dump -U postgres chatwoot > backup-$(date +%F).sql

# Arquivos enviados (storage)
docker run --rm -v eixoot_storage_data:/data -v "$PWD":/backup alpine \
  tar czf /backup/storage-$(date +%F).tar.gz -C /data .
```

Guarde os backups fora do servidor e teste a restauração periodicamente.

---

## 10. Marca (opcional)

Após o primeiro login, ajuste a identidade no painel de **Super Admin** (ou em `config/installation_config.yml`):

- `INSTALLATION_NAME`, `BRAND_NAME` → `EIXOOT`
- `LOGO`, `LOGO_DARK`, `LOGO_THUMBNAIL` → `brand-assets/*.svg`
- `BRAND_URL`, `TERMS_URL`, `PRIVACY_URL` → URLs próprias

---

## Referência

- Documentação de variáveis de ambiente: veja os comentários em [`.env.example`](./.env.example).
- Arquitetura e visão do produto: [`PROJECT.md`](./PROJECT.md).
