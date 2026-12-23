import { test, expect, Page, Cookie } from '@playwright/test';
import { Login } from '@components/ui';
import {
  ACCOUNT_ID,
  accountPath,
  apiOk,
  ensurePipeline,
} from '@utils/secretary-api';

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
  // Sign in once and reuse the session: the login throttle allows only 5
  // sign-ins per IP every 5 minutes, which a retry or two would use up.
  let session: Cookie[] = [];

  test.beforeAll(async ({ browser, request }) => {
    // Fail with a clear message instead of a login timeout.
    expect(
      EMAIL && PASSWORD,
      'E2E_USER_EMAIL/E2E_USER_PASSWORD are not set: run bin/e2e-seed-token.rb first'
    ).toBeTruthy();
    await ensurePipeline(request);
    const context = await browser.newContext();
    await login(await context.newPage());
    session = (await context.storageState()).cookies;
    await context.close();
  });

  test.beforeEach(async ({ page }) => {
    await page.context().addCookies(session);
  });

  test('adds a contact from the contacts page', async ({ page }) => {
    const unique = Date.now();
    await page.goto(accountUrl('/contacts'));

    await page
      .getByRole('button', { name: /adicionar contato/i })
      .first()
      .click();
    const dialog = page.getByRole('dialog').last();
    const inputs = dialog.locator('input:visible');
    await inputs.nth(0).fill('Paciente');
    await inputs.nth(1).fill(`Tela ${unique}`);
    await dialog
      .locator('input[type=email], input[placeholder*="mail" i]')
      .first()
      .fill(`tela+${unique}@example.test`);
    await dialog
      .getByRole('button', { name: /salvar|criar|adicionar/i })
      .last()
      .click();

    await expect(
      page.getByText(`Paciente Tela ${unique}`).first()
    ).toBeVisible();
  });

  test('creates a deal that starts in the first stage', async ({
    page,
    request,
  }) => {
    const pipeline = await ensurePipeline(request);
    const firstStage = [...pipeline.pipeline_stages].sort(
      (a, b) => a.position - b.position
    )[0];
    const name = `Negociação tela ${Date.now()}`;
    await page.goto(accountUrl('/crm/deals'));

    await page
      .getByRole('button', { name: /nova negociação/i })
      .first()
      .click();
    const panel = page.getByRole('dialog').last();
    await panel.locator('input:visible').first().fill(name);
    await panel
      .getByRole('button', { name: /criar|salvar/i })
      .last()
      .click();
    await expect(panel).toBeHidden();

    // Without a default stage the form used to fail with "stage is required".
    // exact: the list also has a hidden "Selecionar <name>" bulk checkbox label.
    await page.getByText(name, { exact: true }).first().click();
    await expect(
      page.getByRole('combobox', { name: 'Etapa' }).locator('option:checked')
    ).toHaveText(firstStage.name);
  });

  test('creates a follow-up task and finds it under upcoming', async ({
    page,
  }) => {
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
    await expect(
      page.locator('[data-test="crm-task"]', { hasText: title })
    ).toBeVisible();
  });

  test('opens the sales report', async ({ page }) => {
    await page.goto(accountUrl('/crm/reports'));

    await expect(page.getByText('Para a próxima etapa').first()).toBeVisible();
    await expect(page.getByText('Vendedores').first()).toBeVisible();
  });

  test('opens a linked proposal and copies its Pix link on a narrow screen', async ({
    page,
    request,
  }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page
      .context()
      .grantPermissions(['clipboard-read', 'clipboard-write']);
    const pipeline = await ensurePipeline(request);
    const deal = await apiOk(request, 'post', accountPath('/deals'), {
      deal: {
        name: 'Mobile follow-up',
        pipeline_id: pipeline.id,
        pipeline_stage_id: pipeline.pipeline_stages[0].id,
      },
    });
    const proposal = await apiOk(request, 'post', accountPath('/proposals'), {
      proposal: {
        title: 'Mobile proposal',
        status: 'accepted',
        deal_id: deal.payload.id,
        // A Pix charge must fit the remaining balance of a proposal in reais,
        // as the proposal form sends it.
        currency: 'BRL',
        proposal_items_attributes: [
          { name: 'Mobile service', quantity: 1, unit_price: 100 },
        ],
      },
    });
    const charge = await apiOk(
      request,
      'post',
      accountPath('/pix_charges/for_proposal'),
      {
        pix_charge: {
          description: 'Mobile payment',
          amount: 100,
          proposal_id: proposal.payload.id,
          pix_key: 'financeiro@eixo.test',
          receiver_name: 'EIXO TESTE',
          receiver_city: 'SAO PAULO',
        },
      }
    );
    await apiOk(request, 'post', accountPath('/crm_tasks'), {
      crm_task: {
        title: 'Mobile reminder',
        deal_id: deal.payload.id,
        due_at: new Date().toISOString(),
      },
    });

    await page.goto(accountUrl(`/crm/deals/${deal.payload.id}?tab=tasks`));
    const task = page.locator('[data-test="crm-task"]', {
      hasText: 'Mobile reminder',
    });
    await task.locator('[data-test="crm-task-toggle"]').click();
    await expect(
      task.locator('[data-test="crm-task-toggle"]')
    ).toHaveAccessibleName(/reabrir/i);
    await page.getByRole('button', { name: /propostas e pagamentos/i }).click();
    const proposalLink = page.getByRole('link', {
      name: 'Mobile proposal',
      exact: true,
    });
    await expect(proposalLink).toHaveAttribute(
      'href',
      accountUrl(`/proposals/${proposal.payload.id}`)
    );
    await page.getByRole('button', { name: /copiar link pix/i }).click();
    await expect
      .poll(() => page.evaluate(() => navigator.clipboard.readText()))
      .toContain(charge.payload.public_path);
    await proposalLink.click();
    await page
      .getByRole('button', { name: /abrir ou gerar cobrança pix/i })
      .click();
    await expect(page).toHaveURL(accountUrl(`/pix/${charge.payload.id}`));
  });

  test('works a task through the board preview and the home queue', async ({
    page,
    request,
  }) => {
    const pipeline = await ensurePipeline(request);
    const label = `Deal preview ${Date.now()}`;
    const deal = await apiOk(request, 'post', accountPath('/deals'), {
      deal: {
        name: label,
        pipeline_id: pipeline.id,
        pipeline_stage_id: pipeline.pipeline_stages[0].id,
      },
    });
    const task = `Follow-up ${deal.payload.id}`;
    await apiOk(request, 'post', accountPath('/crm_tasks'), {
      crm_task: {
        title: task,
        deal_id: deal.payload.id,
        due_at: new Date(Date.now() - 60_000).toISOString(),
      },
    });

    const boardUrl = accountUrl(`/crm/pipeline?pipelineId=${pipeline.id}`);
    await page.goto(boardUrl);
    const card = page.getByRole('button', { name: label, exact: true });
    await card.press('Enter');
    const preview = page.getByRole('dialog', { name: label });
    await expect(preview.getByText(task, { exact: true })).toBeVisible();
    await expect(page).toHaveURL(boardUrl);
    await page.keyboard.press('Escape');
    await expect(preview).toBeHidden();
    await expect(card).toBeFocused();

    await page.goto(accountUrl('/inicio'));
    await expect(
      page.getByText('Pix recebido no mês', { exact: true })
    ).toBeVisible();
    await page.getByRole('button', { name: `Concluir ${task}` }).click();
    await expect(
      page.getByRole('button', { name: `Concluir ${task}` })
    ).toBeHidden();
  });

  test('opens the exact ledger entry from a paid charge on a deal', async ({
    page,
    request,
  }) => {
    const pipeline = await ensurePipeline(request);
    const deal = await apiOk(request, 'post', accountPath('/deals'), {
      deal: {
        name: 'Ledger navigation',
        pipeline_id: pipeline.id,
        pipeline_stage_id: pipeline.pipeline_stages[0].id,
      },
    });
    await apiOk(request, 'get', accountPath('/finance/accounts'));
    await apiOk(request, 'post', accountPath('/pix_charges'), {
      pix_charge: {
        description: 'Linked paid receipt',
        amount: 129.5,
        deal_id: deal.payload.id,
        status: 'paid',
        pix_key: 'financeiro@eixo.test',
        receiver_name: 'EIXO TESTE',
        receiver_city: 'SAO PAULO',
      },
    });

    await page.goto(accountUrl(`/crm/deals/${deal.payload.id}?tab=commercial`));
    await page.getByRole('link', { name: 'Ver lançamento' }).click();
    await expect(page).toHaveURL(/\/finance\/transactions\/\d+$/);
    await expect(
      page.getByRole('heading', { name: 'Linked paid receipt' })
    ).toBeVisible();
  });
});
