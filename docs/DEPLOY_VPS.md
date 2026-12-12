# Deploy do EIXO em uma VPS

Este guia usa o `docker-compose.production.yaml`. O mesmo arquivo serve de uma
VPS de 2 GB até um servidor maior: o que muda são algumas variáveis do `.env`.

> **VPS com Docker Swarm e Traefik (Portainer):** use os scripts de
> `deploy/app` (veja o [README de lá](../deploy/app/README.md)). Eles instalam,
> atualizam e fazem backup com um comando, sem conflitar com as outras
> aplicações da VPS.

## Qual VPS escolher

| Perfil | RAM / vCPU | O que roda | Ajustes no `.env` |
| --- | --- | --- | --- |
| Mínimo | 2 GB / 1 vCPU + 2 GB de swap | rails, sidekiq, postgres, redis | Imagem pronta (`EIXO_IMAGE`). Para usar o WhatsApp não oficial, mantenha `COMPOSE_PROFILES=whatsapp` e reserve o swap. |
| Recomendado | 4 GB / 2 vCPU | Tudo, incluindo a Evolution (WhatsApp) | `WEB_CONCURRENCY=2` |
| Equipe grande | 8 GB+ / 4 vCPU+ | Tudo, com mais folga | `WEB_CONCURRENCY` = nº de vCPUs, `SIDEKIQ_CONCURRENCY=10`, limites de memória maiores |

Funciona em VPS x86 (amd64) e ARM (arm64, como Oracle Ampere e Hetzner CAX): a
imagem publicada traz as duas arquiteturas.

Consumo típico em repouso no perfil mínimo: rails ~450 MB, sidekiq ~400 MB,
postgres ~60 MB, redis ~10 MB. A Evolution e o banco dela somam ~300 MB.

## 1. Preparar o servidor

Instale o Docker com o Compose v2 (`docker compose version` deve funcionar).

Em VPS com até 4 GB, crie swap. Ela evita que um pico de memória derrube o
servidor:

```sh
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

## 2. Configurar o `.env`

```sh
git clone https://github.com/torresguilherme/eixo.git && cd eixo
cp .env.example .env
```

Preencha pelo menos:

- `SECRET_KEY_BASE`: gere com `openssl rand -hex 64`.
- `FRONTEND_URL`: o endereço público, por exemplo `https://atendimento.suaempresa.com.br`.
- `POSTGRES_PASSWORD` e `REDIS_PASSWORD`: senhas fortes. O compose não sobe sem
  `POSTGRES_PASSWORD`.
- `REDIS_URL=redis://:SUA_SENHA_REDIS@redis:6379`.
- `RAILS_ENV=production`.
- Para o WhatsApp não oficial: `EVOLUTION_API_KEY` e `EVOLUTION_DATABASE_PASSWORD`.
  Sem WhatsApp não oficial, apague a linha `COMPOSE_PROFILES=whatsapp`.

## 3. Obter a imagem

**VPS de até 4 GB: use a imagem pronta.** Compilar o frontend precisa de ~4 GB
de RAM e não termina em uma VPS pequena. No `.env`:

```sh
EIXO_IMAGE=ghcr.io/torresguilherme/eixo:latest
```

```sh
docker compose -f docker-compose.production.yaml pull
```

A imagem é publicada pelo workflow **Publish Docker image** a cada tag `v*`, ou
quando ele é disparado manualmente no GitHub. Se o pacote no GHCR for privado,
rode antes `docker login ghcr.io` com um token que tenha `read:packages`.

**Servidor com 4 GB ou mais:** dá para compilar no próprio servidor:

```sh
docker compose -f docker-compose.production.yaml build
```

## 4. Subir

```sh
docker compose -f docker-compose.production.yaml run --rm rails bundle exec rails db:chatwoot_prepare
docker compose -f docker-compose.production.yaml up -d
docker compose -f docker-compose.production.yaml ps
```

O EIXO responde em `127.0.0.1:3000`. Coloque um proxy reverso com HTTPS na
frente (Caddy, Nginx ou Traefik). Com Caddy, basta:

```
atendimento.suaempresa.com.br {
  reverse_proxy 127.0.0.1:3000
}
```

## Atualizar

```sh
git pull
docker compose -f docker-compose.production.yaml pull   # ou build
docker compose -f docker-compose.production.yaml run --rm rails bundle exec rails db:chatwoot_prepare
docker compose -f docker-compose.production.yaml up -d
docker image prune -f
```

## O que o compose já faz para economizar recursos

- **Logs com limite:** 3 arquivos de 10 MB por container. Sem isso, o Docker
  guarda os logs para sempre e enche o disco.
- **Limites de memória por container** (`*_MEMORY_LIMIT`): um processo
  descontrolado é reiniciado sozinho em vez de travar o servidor.
- **Concorrência enxuta:** Puma em modo de processo único (`WEB_CONCURRENCY=0`)
  e Sidekiq com 5 workers (`SIDEKIQ_CONCURRENCY=5`).
- **Healthchecks:** rails e sidekiq só sobem depois que Postgres e Redis
  respondem, e o Docker sabe quando o rails está saudável.
- **WhatsApp opcional:** a Evolution e o Postgres/Redis dela só sobem com o
  perfil `whatsapp`.

## Problemas comuns

- **Container reiniciando com código 137:** faltou memória. Aumente o limite do
  serviço no `.env` (por exemplo `SIDEKIQ_MEMORY_LIMIT=1536m`) ou a swap.
- **`Set POSTGRES_PASSWORD in .env`:** a variável está vazia no `.env`.
- **A Evolution não subiu:** confira se `COMPOSE_PROFILES=whatsapp` está no `.env`.
