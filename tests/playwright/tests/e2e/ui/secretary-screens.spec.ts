import { test, expect, Page } from '@playwright/test';
import { Login } from '@components/ui';
import { ACCOUNT_ID, ensurePipeline } from '@utils/secretary-api';

// The secretary's day through the screens. The API test covers the money flow;
// this one covers what only shows up in the browser, where the bugs of the
// "secretary's day" simulation were: a hidden "add contact" button, a deal form
// without a default stage, and the CRM screens a secretary lives in.
//
// It logs in as the dedicated E2E administrator written by
// bin/e2e-seed-token.rb (E2E_USER_EMAIL / E2E_USER_PASSWORD), whose account is
// in Portuguese, so the labels below are the pt-BR ones.
const EMAIL = process.env.E2E_USER_EMAIL ?? '';
const PASSWORD = process.env.E2E_USER_PASSWORD ?? '';

const accountUrl = (path: string) => `/app/accounts/${ACCOUNT_ID}${path}`;

async function login(page: Page) {
  const loginForm = new Login(page);
  await loginForm.navigate();
  await loginForm.login(EMAIL, PASSWORD);
  await expect(page).toHaveURL(/\/app\/accounts\/\d+\//);
}

test.describe('Secretary screens', () => {
  test.beforeAll(async ({ request }) => {
    // Fail with a clear message instead of a login timeout.
    expect(EMAIL && PASSWORD, 'E2E_USER_EMAIL/E2E_USER_PASSWORD are not set: run bin/e2e-seed-token.rb first').toBeTruthy();
    await ensurePipeline(request);
  });

  test.beforeEach(async ({ page }) => {
    await login(page);
  });

  test('adds a contact from the contacts page', async ({ page }) => {
    const unique = Date.now();
    await page.goto(accountUrl('/contacts'));

    await page.getByRole('button', { name: /adicionar contato/i }).first().click();
    const dialog = page.getByRole('dialog').last();
    const inputs = dialog.locator('input:visible');
    await inputs.nth(0).fill('Paciente');
    await inputs.nth(1).fill(`Tela ${unique}`);
    await dialog.locator('input[type=email], input[placeholder*="mail" i]').first().fill(`tela+${unique}@example.test`);
    await dialog.getByRole('button', { name: /salvar|criar|adicionar/i }).last().click();

    await expect(page.getByText(`Paciente Tela ${unique}`).first()).toBeVisible();
  });

  test('creates a deal that starts in the first stage', async ({ page, request }) => {
    const pipeline = await ensurePipeline(request);
    const firstStage = [...pipeline.pipeline_stages].sort((a, b) => a.position - b.position)[0];
    const name = `Negociação tela ${Date.now()}`;
    await page.goto(accountUrl('/crm/deals'));

    await page.getByRole('button', { name: /nova negociação/i }).first().click();
    const panel = page.getByRole('dialog').last();
    await panel.locator('input:visible').first().fill(name);
    await panel.getByRole('button', { name: /criar|salvar/i }).last().click();

    // Without a default stage the form used to fail with "stage is required".
    await page.getByText(name).first().click();
    await expect(page.getByText(`· ${firstStage.name}`).first()).toBeVisible();
  });

  test('creates a follow-up task and finds it under upcoming', async ({ page }) => {
    const title = `Ligar para confirmar ${Date.now()}`;
    await page.goto(accountUrl('/crm/tasks'));

    await page.getByRole('button', { name: 'Nova tarefa' }).first().click();
    await page.getByPlaceholder(/Ligar para o paciente/).fill(title);
    await page.getByRole('button', { name: 'Salvar' }).last().click();
    await page.getByRole('button', { name: 'Próximas' }).click();

    const task = page.locator('[data-test="crm-task"]', { hasText: title });
    await expect(task).toBeVisible();
    await task.locator('[data-test="crm-task-toggle"]').click();
    await page.getByRole('button', { name: 'Concluídas' }).click();
    await expect(page.locator('[data-test="crm-task"]', { hasText: title })).toBeVisible();
  });

  test('opens the sales report', async ({ page }) => {
    await page.goto(accountUrl('/crm/reports'));

    await expect(page.getByText('Para a próxima etapa').first()).toBeVisible();
    await expect(page.getByText('Vendedores').first()).toBeVisible();
  });
});
