# Runbook de backup e restauração — EIXO

Procedimento de **backup de instância** (banco, anexos e configuração) para uma
instalação self-host do EIXO em Docker Compose. É o que mantém a instalação no ar
e recuperável após uma falha de servidor, disco corrompido, migração de máquina ou
erro humano.

> **Backup de instância não é o mesmo que export de dados.** O EIXO já tem, dentro
> do produto, um **export de contatos em CSV** por conta (tela
> *Configurações → Importar/Exportar dados*), que o cliente usa para levar os
> próprios dados. Este documento trata do outro sentido: o operador preservando a
> **instância inteira** (todos os dados, de todas as contas, mais arquivos e
> segredos) para poder restaurar tudo.

## O que precisa ser salvo

Uma instalação `docker-compose.production.yaml` guarda o estado em três lugares:

| O quê | Onde fica | Por quê |
| --- | --- | --- |
| **Banco** | volume Docker `postgres_data` (container `postgres`, Postgres 16 + `pgvector`) | contas, contatos, conversas, mensagens, usuários, permissões, fluxos, configurações |
| **Anexos** | volume Docker `storage_data` montado em `/app/storage` (container `rails`/`sidekiq`) | ActiveStorage: imagens, áudios, documentos e demais arquivos enviados em conversas |
| **Configuração/segredos** | arquivo `.env` no host | `SECRET_KEY_BASE`, `FRONTEND_URL`, banco, Redis, credenciais de canais e de storage |
| **Cache/filas** | volume `redis_data` | dados efêmeros; **não** precisa de backup |

Recriar um EIXO a partir desses itens (banco + `storage/` + `.env`) restaura a
instalação por completo. O Redis é descartável: perde-se no máximo cache e jobs
em andamento (que podem ser reenfileirados).

### Nomes dos volumes

Os nomes reais dos volumes têm o prefixo do projeto Compose (normalmente o nome da
pasta). Confira antes de copiar dados:

```bash
docker volume ls | grep -E 'postgres_data|storage_data'
```

Nos comandos abaixo, substitua `<postgres_volume>` e `<storage_volume>` pelos
nomes reais (por exemplo `eixo_postgres_data` e `eixo_storage_data`).

## Fazer o backup

### 1. Banco de dados (dump lógico)

O jeito mais seguro é gerar um dump lógico **de dentro do container**, sem parar a
instalação:

```bash
# Ajuste POSTGRES_DB/USER se você trocou os padrões. O padrão de produção é
# POSTGRES_DB=chatwoot e POSTGRES_USER=postgres (ver docker-compose.production.yaml).
docker compose exec -T postgres \
  pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -F c \
  > "backup-db-$(date +%F-%H%M).dump"
```

- `-F c` produz um arquivo no *formato custom*, restaurável com `pg_restore` e com
  compressão embutida.
- Para preservar o histórico do `pgvector`, o dump lógico inclui as extensões e os
  dados; ainda assim, a restauração **exige um Postgres com `pgvector`** (veja a
  seção de restauração).

### 2. Anexos (volume `storage_data`)

Copie o conteúdo do volume para uma pasta no host. O container `rails` já monta o
volume em `/app/storage`, então dá para usar `docker cp`:

```bash
# Substitua pelo nome real do container rails em execução.
docker cp "$(docker compose ps -q rails)":/app/storage \
  "backup-storage-$(date +%F-%H%M)"
```

Ou copie o volume inteiro com um container auxiliar:

```bash
docker run --rm \
  -v <storage_volume>:/data:ro \
  -v "$PWD":/backup \
  alpine tar czf "/backup/backup-storage-$(date +%F-%H%M).tar.gz" -C /data .
```

### 3. Configuração e segredos

Salve o `.env` (e qualquer arquivo de credenciais do Rails, se usado) **em local
seguro e cifrado** — ele contém segredos:

```bash
cp .env "backup-env-$(date +%F-%H%M)"
```

> Não versione `.env` nem backups em repositório Git. Guarde-os cifrados (ex.:
> `age`/`gpg`) ou em um cofre de segredos.

### 4. (Opcional) Redis

O Redis guarda cache e filas. Não é necessário, mas se quiser um ponto de
recuperação das filas: `docker compose exec -T redis redis-cli --pass "$REDIS_PASSWORD" SAVE`.

## Restaurar

Faça a restauração em uma instalação **parada e equivalente** (mesma versão do
EIXO, Postgres 16 com `pgvector`).

### 1. Suba apenas banco e Redis

```bash
docker compose up -d postgres redis
```

### 2. Garanta a extensão `pgvector`

O dump exige a extensão vetorial (usada por busca semântica). Confirme/crie antes
de restaurar:

```bash
docker compose exec -T postgres \
  psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c 'CREATE EXTENSION IF NOT EXISTS vector;'
```

### 3. Restaure o banco

Se o banco já existir e você estiver sobrescrevendo, **limpe** antes. Para uma
instalação nova, restaure direto:

```bash
docker compose exec -T postgres \
  pg_restore -U "$POSTGRES_USER" -d "$POSTGRES_DB" --clean --if-exists --no-owner \
  < backup-db-AAAA-MM-DD-HHMM.dump
```

- `--clean --if-exists` derruba os objetos antes de recriá-los (use quando for
  sobrescrever um banco existente).
- `--no-owner` evita erro se o usuário do banco de destino tiver outro nome.

### 4. Restaure os anexos

Devolva o conteúdo ao volume `storage_data` (com os serviços parados):

```bash
docker compose stop rails sidekiq

docker run --rm \
  -v <storage_volume>:/data \
  -v "$PWD":/backup \
  alpine sh -c 'rm -rf /data/* && tar xzf /backup/backup-storage-AAAA-MM-DD-HHMM.tar.gz -C /data'

docker compose up -d rails sidekiq
```

### 5. Restaure a configuração

Recoloque o `.env` (ou reconcilie as variáveis) antes de subir os serviços de
aplicação. Ele precisa ter o **mesmo `SECRET_KEY_BASE`** do backup, senão os
segredos cifrados no banco (tokens, credenciais de canal) não serão legíveis.

### 6. Rode migrações e suba o app

```bash
docker compose run --rm rails bundle exec rails db:prepare
docker compose up -d
```

`db:prepare` aplica migrações pendentes sem apagar dados. Se a versão do backup for
mais antiga que o código, ele traz o schema em dia.

## Agendamento

Agende o backup (banco + anexos + `.env`) periodicamente. Exemplo de `crontab`
rodando todo dia às 02:30 e mantendo 14 dias de retenção:

```cron
30 2 * * * cd /caminho/do/eixo && ./scripts/backup-eixo.sh >> /var/log/eixo-backup.log 2>&1
```

E no script `scripts/backup-eixo.sh` (ajuste caminhos e nomes de volume):

```bash
#!/usr/bin/env bash
set -euo pipefail

DEST=/var/backups/eixo
mkdir -p "$DEST"

docker compose exec -T postgres \
  pg_dump -U "${POSTGRES_USER:-postgres}" -d "${POSTGRES_DB:-chatwoot}" -F c \
  > "$DEST/db-$(date +%F).dump"

docker run --rm -v <storage_volume>:/data:ro -v "$DEST":/backup alpine \
  tar czf "/backup/storage-$(date +%F).tar.gz" -C /data .

cp .env "$DEST/env-$(date +%F)"

# retenção: apaga backups com mais de 14 dias
find "$DEST" -type f -mtime +14 -delete
```

Alternativamente, use um `systemd` timer (`OnCalendar=daily`) apontando para o
mesmo script.

## Checklist de verificação

Depois de um backup, valide rapidamente que ele é restaurável — um backup não
testado não é um backup:

1. **Dump íntegro**: `pg_restore --list backup-db-*.dump | head` lista tabelas sem
   erro.
2. **Anexos presentes**: o `.tar.gz` abre (`tar tzf … | head`) e contém pastas
   `storage/aa/bb/...`.
3. **`.env` legível** e com `SECRET_KEY_BASE` preenchido.
4. **Restauração de teste** (recomendado ao menos trimestral): suba uma cópia
   isolada, restaure os três itens e confirme login, uma conversa com anexo e a
   busca funcionando.

## Boas práticas

- **Guarde fora da máquina** (storage de objetos, NAS ou outra região). Backups no
  mesmo disco não sobrevivem à falha do disco.
- **Cifre** os backups (contêm toda a base de dados e segredos).
- **Teste a restauração** periodicamente e registre o resultado.
- **Mantenha o `.env` atualizado** junto com o backup do banco: um sem o outro não
  restaura.
- Ao migrar de máquina, **mesma versão do EIXO e mesmo `pgvector`** evitam
  surpresas; se a versão de destino for mais nova, rode as migrações depois do
  restore.
