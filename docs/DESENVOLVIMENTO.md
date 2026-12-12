# Ambiente de desenvolvimento e testes

Como rodar o EIXO e os testes localmente. O caminho que funciona em qualquer
máquina, inclusive Windows sem Ruby, é o Docker. Para subir em produção, veja
`docs/DEPLOY_VPS.md`.

## O que instalar

- **Docker** (no Windows, Docker Desktop com o backend WSL 2).
- **Git** e **Node 24 + pnpm 10** (`corepack enable`), para lint e testes de
  frontend fora do Docker.
- **Windows:** uma distribuição WSL (Ubuntu). Rode os comandos Docker de dentro
  dela, com o código numa pasta do Linux (`~/eixo`) e não em `/mnt/c/...`: o
  acesso a arquivos do Windows pelo WSL é muito mais lento e quebra o
  recarregamento automático.

## Subir o app

```sh
cp .env.example .env            # ajuste POSTGRES_PASSWORD e REDIS_PASSWORD
docker compose build            # primeira vez: ~10 min, precisa de ~6 GB de RAM
docker compose run --rm rails bundle exec rails db:chatwoot_prepare
docker compose up
```

- App: http://localhost:3000. O Vite (`vite` no compose) recompila o frontend a
  cada alteração.
- `db:chatwoot_prepare` cria o banco e carrega as configurações padrão da
  instalação (inclusive os módulos ligados por conta). Só `db:schema:load` deixa
  o CRM e os outros módulos desligados, e as telas respondem 401.
- Primeiro acesso: com `ENABLE_ACCOUNT_SIGNUP=true` no `.env`, crie a conta em
  `/app/auth/signup`; ou rode
  `docker compose run --rm rails bundle exec rails db:seed`.

## Testes de backend (RSpec) e RuboCop

Precisam de Postgres e Redis. Com o compose no ar:

```sh
docker compose run --rm -e RAILS_ENV=test rails bundle exec rails db:create db:schema:load
docker compose run --rm -e RAILS_ENV=test rails bundle exec rspec spec/models/deal_spec.rb
docker compose run --rm rails bundle exec rubocop app/models/deal.rb
```

- **Rode só os specs do que mudou.** A suíte inteira leva mais de uma hora numa
  máquina só; o CI divide em 8 partes e roda as edições community (sem
  `enterprise/`) e completa.
- **Edição community:** para conferir que algo funciona sem `enterprise/`, rode
  numa cópia sem as pastas `enterprise` e `spec/enterprise`.
- **`.env` e testes:** o RSpec lê o `.env`. Se ele tiver valores antigos (por
  exemplo `MAILER_SENDER_EMAIL` do Chatwoot), um teste pode passar aqui e
  falhar no CI, que roda sem `.env`. Em caso de dúvida, rode com a variável
  definida como no CI (`-e 'MAILER_SENDER_EMAIL=EIXO <no-reply@example.com>'`).
- **Specs que renderizam páginas com Vite** (página pública do Pix, Super Admin)
  fazem um build completo do frontend durante o teste. Sem memória suficiente o
  Node é morto (código 137). Dê ao container pelo menos 8 GB e
  `-e NODE_OPTIONS=--max-old-space-size=8192`.
- **Teste instável conhecido:** `spec/models/conversation_spec.rb`, "correctly
  tracks waiting_since", às vezes dá 3602 s em vez de 3600 ± 1.

## Testes de frontend (Vitest) e ESLint

```sh
pnpm install
pnpm exec vitest run app/javascript/dashboard/routes/dashboard/crm
pnpm exec eslint app/javascript/dashboard/routes/dashboard/crm
```

Funciona direto no Windows, sem Docker. Antes, o `postcss.config.js` importava
`postcss-import` sem que ele estivesse no `package.json` (vinha só como
dependência do `tailwindcss`). Com o pnpm, que não expõe dependências
indiretas, o Vitest falhava no Windows com `Cannot find module 'postcss-import'`.
Agora ele está declarado.

**Vite sem memória** (`JavaScript heap out of memory` no `vite build` ou no
`docker compose build`): o build do frontend precisa de ~4 GB.
Use `NODE_OPTIONS=--max-old-space-size=4096` (ou mais) e, no Docker Desktop,
reserve pelo menos 8 GB para o WSL (`%UserProfile%\.wslconfig`:
`[wsl2]` / `memory=8GB`).

## Testes ponta a ponta (Playwright)

Ficam em `tests/playwright` e simulam o dia de uma secretária, pela API e pelas
telas. Veja `tests/playwright/README.md`. Resumo:

```sh
docker compose run --rm -e E2E_ENV_PATH=/app/tmp/e2e.env rails bundle exec rails runner bin/e2e-seed-token.rb
cp tmp/e2e.env tests/playwright/.env.e2e     # nunca versione este arquivo
cd tests/playwright && pnpm install && pnpm exec playwright install chromium
BASE_URL=http://localhost:3000 pnpm run playwright:secretary
```

## Antes de abrir um PR

- RuboCop e ESLint sem apontamentos nos arquivos alterados.
- Specs dos arquivos alterados passando; o CI roda o resto.
- Textos novos com i18n (`config/locales/*.yml` e
  `app/javascript/dashboard/i18n/locale/*`), em inglês e português.
- Migrações geradas com `rails g migration` (data e hora reais no nome).

Mais detalhes do processo em `CONTRIBUTING.md`.
