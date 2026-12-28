# App EIXO na VPS

O EIXO roda na VPS como serviços do Docker Swarm, atrás do Traefik, que cuida
do HTTPS (Let's Encrypt). É o mesmo esquema do site (`deploy/site`), e os scripts
rodam no Git Bash, na raiz do repositório.

| Stack | Serviços | Quando sobe |
|---|---|---|
| `eixoapp` | `eixo-rails`, `eixo-sidekiq`, `eixo-postgres`, `eixo-redis` | Sempre |
| `eixowhatsapp` | `eixo-evolution`, `eixo-evolution-postgres`, `eixo-evolution-redis` | Com `--whatsapp` |

Só o `eixo-rails` fica na rede do Traefik (`VPSportainer`). Os bancos ficam na
rede interna `eixo_interno` e não abrem porta nenhuma na VPS.

As rotas HTTPS da stack emitem HSTS para o domínio configurado e o Rails marca
o cookie da sessão administrativa como `Secure`. Esse ajuste da stack não
exige HTTPS no liveness local. Em outras instalações atrás de proxy TLS, use
`SECURE_COOKIES=true` para marcar o cookie e configure HSTS no proxy.

## Antes de instalar

1. **DNS:** crie um registro A do domínio do app (ex.: `app.eixocrm.cv`)
   apontando para o IP da VPS. Sem isso o Let's Encrypt não emite o certificado.
2. **Memória:** o EIXO usa ~1 GB em repouso, e a Evolution mais ~300 MB. O
   `instalar.sh` confere a memória disponível e para se não houver folga.

## Instalar

```bash
./deploy/app/instalar.sh app.eixocrm.cv --whatsapp
```

Sem `--whatsapp`, a Evolution não sobe. `--versao 0.4.0` escolhe a versão da
imagem (padrão: `latest`). Na primeira visita ao domínio, o EIXO pede para criar
a conta de administrador.

O script gera as senhas na própria VPS, em `/opt/eixo-app/conf/.env`, e as
mantém se rodar de novo. Para mudar de domínio, rode de novo com o domínio novo.

## Atualizar

```bash
./deploy/app/atualizar.sh 0.7.1      # vai para a versão 0.7.1
./deploy/app/atualizar.sh            # baixa de novo a versão atual / aplica o .env
./deploy/app/atualizar.sh --voltar   # volta para a versão anterior
```

Antes de migrar o banco, o `atualizar.sh` faz um backup. As versões vêm da
imagem publicada pelo workflow **Publish Docker image** (tags `v*`).

## Criptografar as credenciais dos canais

```bash
./deploy/app/criptografar.sh --situacao       # só conta
./deploy/app/criptografar.sh                  # faz backup e cifra
```

Instalações novas já nascem com a opção ligada. Depois de ativar, guarde uma cópia das chaves fora da VPS e
volte de versão só pelo `atualizar.sh --voltar`. Detalhes em
[CRIPTOGRAFIA_CREDENCIAIS.md](../../docs/CRIPTOGRAFIA_CREDENCIAIS.md).

## E-mail, integrações e outras opções

Edite `/opt/eixo-app/conf/.env` na VPS (`SMTP_*` para enviar convites e
redefinição de senha; demais opções no `.env.example` do repositório) e rode
`./deploy/app/atualizar.sh`.

Facebook, Instagram e TikTok ficam apagados até você conectar um aplicativo
de cada plataforma: veja o passo a passo em [docs/CONECTAR_META.md](../../docs/CONECTAR_META.md).

## Backup

```bash
./deploy/app/backup.sh               # copia o banco para ./backups/
```

Para validar a recuperação da instalação com storage local, execute no host
Docker, com escritas suspensas e os workers drenados. Use um diretório novo
em disco protegido, com espaço para o dump e os anexos.

```bash
./deploy/app/backup-completo.sh criar "$PG_CONTAINER" chatwoot eixo_storage \
  /opt/eixo-app/conf "$NOVO_BACKUP"
./deploy/app/backup-completo.sh verificar "$NOVO_BACKUP" "$PG_CONTAINER"
```

O conjunto contém dados pessoais e credenciais. Mantenha o diretório de backup
em armazenamento com controle de acesso e cópia externa protegida, com política
de retenção e de descarte aprovada pelo operador. Para storage remoto, capture
um snapshot consistente dos objetos no provedor na mesma janela. Para ensaio,
restaure `banco.dump` com `pg_restore --exit-on-error` em um banco vazio e
`anexos.tar` em um volume novo com os serviços de teste parados. Trate a
configuração como segredo e use configurações isoladas sem destinos de produção.

Na VPS ficam as 7 cópias mais recentes, em `/opt/eixo-app/backups`. Os anexos
ficam no volume `eixo_storage`. Para restaurar um backup do banco:

```bash
ssh -i ~/.ssh/eixo_vps root@66.94.114.136
docker service scale eixoapp_eixo-rails=0 eixoapp_eixo-sidekiq=0
docker exec -i $(docker ps -q -f name=eixoapp_eixo-postgres) \
  pg_restore -U postgres -d chatwoot --clean --if-exists < /opt/eixo-app/backups/ARQUIVO.dump
docker service scale eixoapp_eixo-rails=1 eixoapp_eixo-sidekiq=1
```

## Ver o que está acontecendo

```bash
docker service ls -f name=eixo
docker service logs eixoapp_eixo-rails --tail 100 -f
docker service logs eixoapp_eixo-sidekiq --tail 100 -f
```

## Onde fica cada coisa na VPS

| Caminho / nome | O que é |
|---|---|
| `/opt/eixo-app/conf/.env` | Configuração e senhas do EIXO |
| `/opt/eixo-app/conf/evolution.env` | Chave e senha do banco da Evolution |
| `/opt/eixo-app/conf/stack.conf` | Domínio e versão no ar (e a anterior) |
| `/opt/eixo-app/backups/` | Backups do banco |
| volumes `eixo_postgres`, `eixo_redis`, `eixo_storage` | Dados do EIXO |
| volumes `eixo_evolution_*` | Dados da Evolution (sessões do WhatsApp) |

## Acesso

Como no site: chave `~/.ssh/eixo_vps`. `VPS_HOST`, `VPS_PORTA` e `VPS_CHAVE`
mudam o servidor, a porta e a chave usados.
