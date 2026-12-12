# Chatwoot E2E Testing

End-to-end testing framework for Chatwoot using Component Object Model pattern.

## Setup

```bash
# Install dependencies
pnpm install

# Install Playwright browsers
npx playwright install

# Configure environment
cp .env.example .env
```

Edit `.env` with your Chatwoot instance URL and credentials.

## Usage

```bash
# Run all tests
pnpm run playwright:run

# Run the secretary-flow end-to-end test (needs a running EIXO stack)
pnpm run playwright:secretary

# Run tests in UI mode
pnpm run playwright:open

# Lint tests and page objects
pnpm run lint

# Generate test code
pnpm run playwright:codegen
```

## The secretary-flow test

`tests/e2e/api/secretary-flow.spec.ts` covers the flow a one-person secretaria
runs to turn a sale into money, crossing the modules unit tests do not connect:
contact -> CRM deal -> proposal -> public accept -> Pix -> paid webhook ->
finance entry. It drives the real API with an account administrator's
`api_access_token`.

Generate the credentials against the stack under test and run it:

```bash
# On the host, against a locally running stack:
bundle exec rails runner bin/e2e-seed-token.rb > tests/playwright/.env.e2e

# Or inside the docker-compose.test stack (production image, so the script
# needs E2E_SEED_ALLOWED=true; use a throwaway database):
E2E_ENV_PATH=/app/tmp/e2e.env E2E_SEED_ALLOWED=true bundle exec rails runner bin/e2e-seed-token.rb
docker compose -f docker-compose.test.yaml cp rails:/app/tmp/e2e.env tests/playwright/.env.e2e

pnpm exec playwright test tests/e2e/api/secretary-flow.spec.ts
```

The script only creates and reads its own user (`e2e-admin@eixo.test`, an
account administrator) and that user's account, so it never prints the token
of a real user. Prepare a new database with `rails db:chatwoot_prepare`, not
`db:schema:load` alone: without the installation config, new accounts start
with the CRM and the other modules switched off.

The CI workflow `.github/workflows/e2e-secretary.yml` runs this test against a
real stack on every push to `main` and every pull request.

## Project Structure

```
tests/playwright/
├── components/
│   ├── api/              # API interaction components
│   └── ui/               # UI page objects
├── tests/
│   └── e2e/
│       ├── api/          # Pure API tests
│       └── ui/           # UI tests
├── utils/                # Shared utilities and helpers
├── response-schemas/     # API response schemas for validation
├── fixtures/             # Test fixtures
└── helpers/              # Helper functions
```

## Documentation

See [DOCS.md](./DOCS.md) for complete testing guide including patterns, conventions, and troubleshooting.

## Configuration

See `.env.example` for the full list of variables.
