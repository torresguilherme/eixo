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
| Mínimo | 2 GB / 1 vCPU + 2 GB de swap | rails, sidekiq, postgres, redis | Imagem pronta (`EIXO_IMAGE`). Para usar o WhatsApp não oficial, ative `COMPOSE_PROFILES=whatsapp` e reserve o swap. |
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
- Para o WhatsApp não oficial, descomente `COMPOSE_PROFILES=whatsapp` e configure
  `EVOLUTION_API_KEY` e `EVOLUTION_DATABASE_PASSWORD`.
- Se a instalação existente usa `POSTGRES_DATABASE` ou `DATABASE_URL`, preserve
  esse valor ao atualizar. O backup usa a mesma conexão do Rails. O banco padrão
  do Compose é `chatwoot_production`.

## 3. Obter a imagem

**VPS de até 4 GB: use a imagem pronta.** Compilar o frontend precisa de ~4 GB
de RAM e não termina em uma VPS pequena. No `.env`:

```sh
EIXO_IMAGE=ghcr.io/torresguilherme/eixo:latest
```

```sh
docker compose -f docker-compose.production.yaml pull rails sidekiq postgres redis backup
```

A imagem é publicada pelo workflow **Publish Docker image** a cada tag `v*`, ou
quando ele é disparado manualmente no GitHub. Se o pacote no GHCR for privado,
rode antes `docker login ghcr.io` com um token que tenha `read:packages`.

`latest` é a última versão **estável**. Para usar a beta atual, escreva o número
dela no lugar de `latest`; ele está na [tabela de versões](../README.md#versões).

**Servidor com 4 GB ou mais:** dá para compilar no próprio servidor:

```sh
docker compose -f docker-compose.production.yaml build
```

Se ativou o perfil WhatsApp, compile a imagem da Evolution com a correção de
pareamento antes de subir a stack:

```sh
docker compose -f docker-compose.production.yaml --profile whatsapp build evolution-api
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
docker compose -f docker-compose.production.yaml pull rails sidekiq postgres redis backup   # ou build
docker compose -f docker-compose.production.yaml run --rm rails bundle exec rails db:chatwoot_prepare
docker compose -f docker-compose.production.yaml up -d
docker image prune -f
```

Se usa WhatsApp e houve alteração em `docker/evolution`, execute novamente o
comando de build da Evolution antes do `up -d`.

## Backup

O serviço `backup` sobe junto com o resto e, todo dia às `BACKUP_HOUR` (3h por
padrão, no fuso `TZ`), grava em `./backups`, na pasta do projeto:

- `chatwoot_<data>.dump`: o banco inteiro (`pg_dump` em formato custom);
- `storage_<data>.tar.gz`: os arquivos enviados (anexos, logos, PDFs).

Ele guarda `BACKUP_KEEP_DAYS` dias (7 por padrão) e apaga os mais antigos.

**Ao atualizar de uma instalação antiga:** gere e verifique um backup novo.
O script antigo podia gravar um arquivo do banco `chatwoot` mesmo quando o Rails
usava `chatwoot_production`. Confirme que o dump contém a tabela `accounts` com
`pg_restore -l arquivo.dump` e teste a recuperação dos dados em um banco separado.

**Leve as cópias para fora da VPS.** Se o servidor for perdido, o backup vai
junto. O jeito mais simples é o `rclone` mandando a pasta para um armazenamento
externo (Google Drive, Backblaze B2, S3), num cron diário do servidor depois do
horário do backup:

```sh
# crontab -e
30 4 * * * rclone copy /caminho/do/eixo/backups remoto:eixo-backups --max-age 48h
```

Fazer um backup na hora (antes de uma atualização, por exemplo):

```sh
docker compose -f docker-compose.production.yaml run --rm backup now
```

### Restaurar

Para o Postgres da stack, com o EIXO parado (`rails` e `sidekiq`), use o banco
definido no Compose. Para um Postgres externo configurado por `DATABASE_URL`,
execute o `pg_restore` apontando para o mesmo banco usado pelo Rails.

```sh
docker compose -f docker-compose.production.yaml stop rails sidekiq
docker compose -f docker-compose.production.yaml exec -T postgres \
  sh -c 'pg_restore -U "$POSTGRES_USER" -d "$POSTGRES_DB" --exit-on-error --clean --if-exists --no-owner' \
  < backups/chatwoot_AAAA-MM-DD_HHMMSS.dump
docker compose -f docker-compose.production.yaml run --rm -v "$PWD/backups:/backups" --entrypoint sh rails \
  -c 'tar -xzf /backups/storage_AAAA-MM-DD_HHMMSS.tar.gz -C /app/storage'
docker compose -f docker-compose.production.yaml up -d
```

Teste a restauração de vez em quando num servidor de teste: backup que nunca foi
restaurado não é garantia.

### Voltar para a versão anterior

Antes de atualizar, anote a versão em uso (`EIXO_IMAGE` no `.env`) e faça um
backup na hora (`run --rm backup now`). Prefira fixar a versão em vez de
`latest`. As imagens publicadas recebem o número da versão, como na
[tabela de versões](../README.md#versões).

Se a versão nova der problema:

1. Volte `EIXO_IMAGE` para a versão anotada e rode
   `docker compose -f docker-compose.production.yaml up -d rails sidekiq`.
2. Se a versão nova **não** trouxe migrações de banco, isso basta.
3. Se trouxe, a versão anterior pode não funcionar com o banco migrado. Não
   reverta migrações com `db:rollback`: algumas apagam colunas ou dados. Pare
   `rails` e `sidekiq`, restaure o backup feito antes da atualização (veja
   *Restaurar*) e só então suba a versão anterior. Os dados gravados depois do
   backup se perdem. Por isso o backup deve ser feito imediatamente antes da
   atualização.

Para saber se uma versão traz migrações, compare a pasta `db/migrate` entre as
duas versões ou leia a seção dela no `CHANGELOG.md`.

## Monitoramento

- **O app está no ar?** Cadastre `https://seu-dominio/api` num monitor externo
  (UptimeRobot e Better Stack têm plano gratuito, ou o Uptime Kuma em outra
  máquina) para receber alerta por e-mail ou WhatsApp quando ele parar de
  responder.
- **Os containers estão saudáveis?** `docker compose -f docker-compose.production.yaml ps`
  mostra `healthy`/`unhealthy`. O `backup` fica `unhealthy` quando a última
  cópia do banco tem mais de 26 horas.
- **Disco:** `df -h` e `du -sh backups`. Banco, anexos e backups crescem com o
  uso; deixe ao menos 20% do disco livre.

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
- **A Evolution não subiu:** confira se `COMPOSE_PROFILES=whatsapp` está no `.env`
  e se `docker compose -f docker-compose.production.yaml --profile whatsapp build evolution-api` terminou com sucesso.
