# Site do EIXO na VPS

O site (`public/landing`) roda na VPS como o serviço `eixo_site` do Docker Swarm,
atrás do Traefik, que cuida do HTTPS (Let's Encrypt).

## Atualizar o site

Edite os arquivos em `public/landing` e rode, no Git Bash, na raiz do repositório:

```bash
./deploy/site/publicar.sh
```

A versão nova entra no ar em segundos, sem reiniciar nada. As 5 últimas versões
ficam guardadas na VPS. Para voltar para a anterior:

```bash
./deploy/site/publicar.sh --voltar
```

## Trocar o domínio (ou instalar de novo)

```bash
./deploy/site/instalar.sh seudominio.com
```

Isso responde por `seudominio.com` e `www.seudominio.com`. Rode de novo só se
mudar o domínio, o `nginx.conf` ou o `eixo-site.yml`.

## Onde fica cada coisa na VPS

| Caminho | O que é |
|---|---|
| `/opt/eixo-site/releases/<data>` | Cada versão publicada |
| `/opt/eixo-site/atual` | Link para a versão no ar |
| `/opt/eixo-site/conf/` | `nginx.conf` e a stack (`eixo-site.yml`) |

## Acesso

Os scripts entram na VPS com a chave `~/.ssh/eixo_vps`. Para usar outro
computador, gere uma chave nele e acrescente a parte pública em
`/root/.ssh/authorized_keys` na VPS. `VPS_HOST` e `VPS_CHAVE` mudam o servidor
e a chave usados.
