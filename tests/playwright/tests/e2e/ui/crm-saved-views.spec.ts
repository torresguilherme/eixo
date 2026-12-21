import {
  expect,
  test as base,
  type BrowserContext,
  type Page,
} from '@playwright/test';

const origin = process.env.F42_LOCAL_URL;
const accountId = process.env.F42_ACCOUNT_ID;
const otherAccountId = process.env.F42_OTHER_ACCOUNT_ID;
const saveView = /Salvar visão|Save view/i;
const viewName = /Nome da visão|View name/i;
const confirm = /^(Salvar|Save)$/i;

const account = (id = accountId) => `${origin}/app/accounts/${id}`;
const allowFixtureOnly = (context: BrowserContext) =>
  context.route('**/*', route =>
    new URL(route.request().url()).origin === origin
      ? route.continue()
      : route.abort()
  );

const login = async (page: Page, owner: boolean) => {
  await page.goto(`${origin}/app/login`);
  await page
    .getByTestId('email_input')
    .fill(owner ? 'owner@fase42.example.test' : 'agent@fase42.example.test');
  await page.getByTestId('password_input').fill('Fase42-Ficticia-123!');
  const response = page.waitForResponse(item =>
    item.url().endsWith('/auth/sign_in')
  );
  await page.locator('button[type=submit]').click();
  const result = await response;
  if (result.status() === 409) {
    await page
      .getByRole('button', { name: /^(Encerrar|End)$/i })
      .last()
      .click();
  } else {
    expect(result.status()).toBe(200);
  }
  await page.waitForURL(/\/app\/accounts\/\d+\//);
};

type Session = Awaited<ReturnType<BrowserContext['storageState']>>;
const test = base.extend<
  object,
  { sessions: { owner: Session; colleague: Session } }
>({
  sessions: [
    async ({ browser }, use) => {
      expect(new URL(origin!).hostname).toBe('127.0.0.1');
      const session = async (owner: boolean) => {
        const context = await browser.newContext();
        try {
          await allowFixtureOnly(context);
          await login(await context.newPage(), owner);
          return await context.storageState();
        } finally {
          await context.close();
        }
      };
      await use({
        owner: await session(true),
        colleague: await session(false),
      });
    },
    { scope: 'worker' },
  ],
  storageState: async ({ sessions }, use) => use(sessions.owner),
});

test.skip(!origin, 'Requires the isolated F4.2 fixtures');
test.describe.configure({ mode: 'serial' });
test.beforeEach(async ({ context }) => allowFixtureOnly(context));

test('recovers legacy deal filters and shares a view only within the account', async ({
  page,
  browser,
  sessions,
}, testInfo) => {
  const shared = `F42 Shared ${Date.now()}`;
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.emulateMedia({ colorScheme: 'light' });
  await page.goto(`${account()}/crm/deals`);
  const toolbar = page.getByRole('toolbar', {
    name: /Visões salvas|Saved views/i,
  });
  const views = toolbar.getByRole('combobox', {
    name: /Visões salvas|Saved views/i,
  });
  await toolbar
    .getByRole('combobox', { name: 'Recover a legacy view' })
    .selectOption({ label: 'F4.2 Legacy deals' });
  const dialog = page.getByRole('dialog');
  await expect(
    dialog.getByText(/original view did not specify an account/i)
  ).toBeVisible();
  await dialog.getByLabel(viewName).fill(shared);
  await dialog
    .getByRole('checkbox', { name: 'Share with this account' })
    .check();
  await dialog.getByRole('button', { name: confirm }).click();
  await expect(dialog).toBeHidden();

  await page.reload();
  await views.selectOption({ label: shared });
  await expect(
    page.getByRole('combobox', { name: /Ordenar por|Sort by/i })
  ).toHaveValue('oldest');
  await expect(
    toolbar.getByRole('button', { name: 'Edit view' })
  ).toBeVisible();
  await page.screenshot({
    path: testInfo.outputPath('deal-views-desktop.png'),
  });

  const peer = await browser.newContext({
    storageState: sessions.colleague,
    viewport: { width: 390, height: 844 },
    colorScheme: 'dark',
  });
  try {
    await allowFixtureOnly(peer);
    const colleague = await peer.newPage();
    await colleague.goto(`${account()}/crm/deals`);
    const peerToolbar = colleague.getByRole('toolbar', {
      name: /Visões salvas|Saved views/i,
    });
    await peerToolbar
      .getByRole('combobox', { name: /Visões salvas|Saved views/i })
      .selectOption({ label: shared });
    await expect(
      peerToolbar.getByRole('button', { name: 'Edit view' })
    ).toHaveCount(0);
    const duplicate = peerToolbar.getByRole('button', {
      name: 'Duplicate view',
    });
    await duplicate.focus();
    await colleague.keyboard.press('Enter');
    await expect(colleague.getByRole('dialog')).toBeVisible();
    await expect(
      colleague.getByRole('dialog').getByRole('checkbox')
    ).not.toBeChecked();
    await colleague.keyboard.press('Escape');
    await expect(colleague.getByRole('dialog')).toBeHidden();
    await expect(
      colleague.getByText('Visita técnica', { exact: true }).first()
    ).toBeVisible();
    expect(
      await colleague.evaluate(() => document.documentElement.scrollWidth)
    ).toBeLessThanOrEqual(390);
    await colleague.screenshot({
      path: testInfo.outputPath('deal-views-mobile.png'),
    });
  } finally {
    await peer.close();
  }

  await page.goto(`${account(otherAccountId)}/crm/deals`);
  await expect(toolbar.getByRole('button', { name: saveView })).toBeEnabled();
  await expect(
    toolbar.getByRole('option', { name: shared, exact: true })
  ).toHaveCount(0);

  await page.goto(`${account()}/crm/deals`);
  await views.selectOption({ label: shared });
  await toolbar
    .getByRole('button', {
      name: new RegExp(`Remover visão ${shared}|Remove view ${shared}`),
    })
    .click();
  await page
    .getByRole('dialog')
    .getByRole('button', { name: /^(Confirmar|Confirm)$/i })
    .click();
  await expect(
    views.getByRole('option', { name: shared, exact: true })
  ).toHaveCount(0);
});

test('saves contact sorting and exposes a shared segment as read-only to a colleague', async ({
  page,
  browser,
  sessions,
}) => {
  const name = `F42 Contact ${Date.now()}`;
  await page.goto(`${account()}/contacts`);
  await page
    .getByRole('button', { name: /Salvar filtro|Save segment|Save filter/i })
    .click();
  const dialog = page.getByRole('dialog');
  await dialog.getByLabel(viewName).fill(name);
  await dialog
    .getByRole('checkbox', { name: 'Share with this account' })
    .check();
  const saved = page.waitForResponse(
    item =>
      item.url().endsWith('/custom_filters') &&
      item.request().method() === 'POST'
  );
  await dialog.getByRole('button', { name: confirm }).click();
  const response = await saved;
  expect(response.ok()).toBe(true);
  expect((await response.json()).query.sort).toMatch(/last_activity_at/);
  await expect(page.getByRole('heading', { name })).toBeVisible();
  const url = page.url();

  const peer = await browser.newContext({ storageState: sessions.colleague });
  try {
    await allowFixtureOnly(peer);
    const colleague = await peer.newPage();
    await colleague.goto(url);
    await expect(colleague.getByRole('heading', { name })).toBeVisible();
    await expect(
      colleague.getByRole('button', { name: 'Duplicate view' })
    ).toBeVisible();
    await expect(
      colleague.getByRole('button', { name: 'Edit view' })
    ).toHaveCount(0);
  } finally {
    await peer.close();
  }
});

test('edits multiple selections and uses the persisted attribute in a deal filter', async ({
  page,
}) => {
  test.skip(
    !process.env.F43_DEAL_ID,
    'Requires the deal custom attribute fixture'
  );
  await page.goto(`${account()}/crm/deals/${process.env.F43_DEAL_ID}`);
  const field = page.getByRole('button', {
    name: 'F4.3 Interest',
    exact: true,
  });
  await field.click();
  const dialog = page.getByRole('dialog');
  await dialog.getByRole('checkbox', { name: 'Sales' }).check();
  await dialog.getByRole('checkbox', { name: 'Support' }).check();
  const updated = page.waitForResponse(
    item =>
      item.request().method() === 'PATCH' &&
      item.url().endsWith(`/deals/${process.env.F43_DEAL_ID}`)
  );
  await dialog.getByRole('button', { name: confirm }).click();
  expect((await updated).ok()).toBe(true);
  await page.reload();
  await expect(field).toContainText('Sales, Support');

  await page.goto(`${account()}/crm/deals`);
  await page.getByRole('button', { name: 'Custom field', exact: true }).click();
  await dialog
    .getByRole('combobox', { name: 'Custom field', exact: true })
    .selectOption({ label: 'F4.3 Interest' });
  await dialog
    .getByRole('combobox', { name: 'Field value' })
    .selectOption('Sales');
  await dialog
    .getByRole('button', { name: /Aplicar filtros|Apply filters/i })
    .click();
  await expect(
    page.getByRole('link', { name: 'F4.3 Campos auditados' })
  ).toBeVisible();
});

test('persists column preferences and keeps shared view columns independent of personal defaults', async ({
  page,
}) => {
  await page.goto(`${account()}/crm/deals`);
  const configure = page.getByRole('button', { name: 'Columns', exact: true });
  const dialog = page.getByRole('dialog');
  await configure.click();
  await expect(
    dialog.getByRole('checkbox', { name: /^(Negociação|Deal|Opportunity)$/i })
  ).toBeDisabled();
  await dialog.getByRole('checkbox', { name: 'F4.3 Interest' }).check();
  await dialog.getByRole('button', { name: 'Move F4.3 Interest up' }).click();
  await dialog.getByRole('button', { name: confirm }).click();
  const fieldColumn = page.getByRole('columnheader', { name: 'F4.3 Interest' });
  await expect(fieldColumn).toBeVisible();
  await page.reload();
  await expect(fieldColumn).toBeVisible();

  const name = `F44 Columns ${Date.now()}`;
  await page
    .getByRole('toolbar', { name: /Visões salvas|Saved views/i })
    .getByRole('button', { name: saveView })
    .click();
  await dialog.getByLabel(viewName).fill(name);
  await dialog
    .getByRole('checkbox', { name: 'Share with this account' })
    .check();
  await dialog.getByRole('button', { name: confirm }).click();
  await expect(dialog).toBeHidden();

  await configure.click();
  await dialog.getByRole('button', { name: 'Restore default columns' }).click();
  await dialog.getByRole('button', { name: confirm }).click();
  await page.reload();
  await expect(fieldColumn).toHaveCount(0);
  await page
    .getByRole('toolbar', { name: /Visões salvas|Saved views/i })
    .getByRole('combobox', { name: /Visões salvas|Saved views/i })
    .selectOption({ label: name });
  await expect(fieldColumn).toBeVisible();

  await page.goto(`${account()}/contacts`);
  await configure.click();
  await dialog.getByRole('checkbox', { name: /^(Cidade|City)$/i }).check();
  await dialog.getByRole('button', { name: confirm }).click();
  await expect(
    page.getByRole('columnheader', { name: /^(Cidade|City)$/i })
  ).toBeVisible();

  await page.goto(`${account()}/companies`);
  await configure.click();
  await dialog
    .getByRole('checkbox', { name: /^(Descrição|Description)$/i })
    .check();
  await dialog.getByRole('button', { name: confirm }).click();
  await expect(
    page.getByRole('columnheader', { name: /^(Descrição|Description)$/i })
  ).toBeVisible();

  await page.route('**/catalog/products?*', route =>
    new URL(route.request().url()).searchParams.get('q') === 'Aurora'
      ? route.fulfill({ status: 503, json: {} })
      : route.continue()
  );
  await page.keyboard.press('Control+k');
  await dialog.getByRole('combobox').fill('Aurora');
  await expect(
    dialog.getByText(
      /Alguns resultados não puderam|Some results could not be loaded/i
    )
  ).toBeVisible();
  await dialog.getByText('F4 Aurora Empresa', { exact: true }).click();
  await expect(page).toHaveURL(/\/companies\/\d+$/);
});
