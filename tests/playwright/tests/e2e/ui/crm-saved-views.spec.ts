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
    .getByRole('combobox', {
      name: /Recover a legacy view|Recuperar visão legada/i,
    })
    .selectOption({ label: 'F4.2 Legacy deals' });
  const dialog = page.getByRole('dialog');
  await expect(
    dialog.getByText(
      /original view did not specify an account|visão original não indicava uma conta/i
    )
  ).toBeVisible();
  await dialog.getByLabel(viewName).fill(shared);
  await dialog
    .getByRole('checkbox', {
      name: /Share with this account|Compartilhar com esta conta/i,
    })
    .check();
  await dialog.getByRole('button', { name: confirm }).click();
  await expect(dialog).toBeHidden();

  await page.reload();
  await views.selectOption({ label: shared });
  await expect(
    page.getByRole('combobox', { name: /Ordenar por|Sort by/i })
  ).toHaveValue('oldest');
  await expect(
    toolbar.getByRole('button', { name: /Edit view|Editar visão/i })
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
      peerToolbar.getByRole('button', { name: /Edit view|Editar visão/i })
    ).toHaveCount(0);
    const duplicate = peerToolbar.getByRole('button', {
      name: /Duplicate view|Duplicar visão/i,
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
    .getByRole('checkbox', {
      name: /Share with this account|Compartilhar com esta conta/i,
    })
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
      colleague.getByRole('button', { name: /Duplicate view|Duplicar visão/i })
    ).toBeVisible();
    await expect(
      colleague.getByRole('button', { name: /Edit view|Editar visão/i })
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
  await page
    .getByRole('button', { name: /^(Custom field|Campo personalizado)$/i })
    .click();
  await dialog
    .getByRole('combobox', { name: /^(Custom field|Campo personalizado)$/i })
    .selectOption({ label: 'F4.3 Interest' });
  await dialog
    .getByRole('combobox', { name: /^(Field value|Valor do campo)$/i })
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
  test.setTimeout(120_000);
  await page.goto(`${account()}/crm/deals`);
  const configure = page.getByRole('button', { name: /^(Columns|Colunas)$/i });
  const dialog = page.getByRole('dialog');
  await configure.click();
  await expect(
    dialog.getByRole('checkbox', { name: /^(Negociação|Deal|Opportunity)$/i })
  ).toBeDisabled();
  await dialog.getByRole('checkbox', { name: 'F4.3 Interest' }).check();
  await dialog
    .getByRole('button', { name: /Move F4.3 Interest up|Subir F4.3 Interest/i })
    .click();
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
    .getByRole('checkbox', {
      name: /Share with this account|Compartilhar com esta conta/i,
    })
    .check();
  await dialog.getByRole('button', { name: confirm }).click();
  await expect(dialog).toBeHidden();

  await configure.click();
  await dialog
    .getByRole('button', {
      name: /Restore default columns|Restaurar colunas padrão/i,
    })
    .click();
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

test('edits selected deals with individual results and opens the updated record', async ({
  page,
}) => {
  test.skip(!process.env.F43_DEAL_ID, 'Requires the deal fixture');
  await page.goto(`${account()}/crm/deals`);
  const name = 'F4.3 Campos auditados';
  // The reloaded list clears the selection, so wait for the search to land.
  const searched = page.waitForResponse(item => {
    const { pathname, searchParams } = new URL(item.url());
    return (
      pathname.endsWith('/deals') && [...searchParams.values()].includes(name)
    );
  });
  await page
    .getByPlaceholder(/Buscar pelo nome|Search by deal name/i)
    .fill(name);
  await searched;
  const row = page
    .getByRole('row')
    .filter({ has: page.getByRole('link', { name, exact: true }) });
  await row
    .getByRole('checkbox', { name: new RegExp(`^(Select|Selecionar) ${name}`) })
    .check();
  await page
    .getByRole('button', {
      name: /Edit selected deals|Editar negociações selecionadas/i,
    })
    .click();
  const dialog = page.getByRole('dialog');
  await dialog
    .getByRole('combobox', { name: /Property to edit|Propriedade a editar/i })
    .selectOption('expected_close_date');
  const date = '2030-04-15';
  await dialog.locator('input[type=date]').fill(date);
  const edit = page.waitForResponse(
    item =>
      item.request().method() === 'POST' &&
      item.url().endsWith('/deals/bulk_edit')
  );
  await dialog
    .getByRole('button', { name: /Apply changes|Aplicar alterações/i })
    .click();
  expect((await (await edit).json()).payload).toEqual([
    { id: Number(process.env.F43_DEAL_ID), status: 'updated' },
  ]);
  await expect(dialog).toBeHidden();
  await row.getByRole('link', { name, exact: true }).click();
  await expect(page).toHaveURL(/\/crm\/deals\/\d+$/);
});

test('shows shared custom field editors in contact and company records', async ({
  page,
}) => {
  test.skip(
    !process.env.F43_CONTACT_ID || !process.env.F43_COMPANY_ID,
    'Requires contact and company fixtures'
  );
  const field = page.getByRole('button', {
    name: 'F4.3 Services',
    exact: true,
  });
  for (const path of [
    `contacts/${process.env.F43_CONTACT_ID}`,
    `companies/${process.env.F43_COMPANY_ID}`,
  ]) {
    await page.goto(`${account()}/${path}`);
    if (path.startsWith('companies/')) {
      await page.getByRole('button', { name: /^(Alterar|Edit)$/i }).click();
    }
    await field.click();
    const dialog = page.getByRole('dialog', { name: 'F4.3 Services' });
    await expect(dialog.getByRole('checkbox', { name: 'Sales' })).toBeChecked();
    const support = dialog.getByRole('checkbox', { name: 'Support' });
    const addSupport = !(await support.isChecked());
    await support.setChecked(addSupport);
    const updated = page.waitForResponse(
      item =>
        item.request().method() === 'PATCH' &&
        new URL(item.url()).pathname.endsWith(path)
    );
    await dialog.getByRole('button', { name: confirm }).click();
    expect((await updated).ok()).toBe(true);
    await expect(field).toContainText(addSupport ? 'Sales, Support' : 'Sales');
  }
});

test('opens contextual commands by keyboard and removes them after navigation', async ({
  page,
}) => {
  await page.goto(`${account()}/crm/deals`);
  await page.getByRole('searchbox').first().focus();
  await page.keyboard.press('Control+k');
  const palette = page.getByRole('dialog');
  const search = palette.getByRole('combobox');
  await expect(search).toBeFocused();
  await search.fill('Colunas');
  await expect(palette.getByText('Colunas', { exact: true })).toBeVisible();
  await page.keyboard.press('Enter');
  const columns = page.getByRole('dialog', { name: 'Colunas' });
  await expect(columns).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(columns).toBeHidden();
  await page.locator('tbody a[href*="/crm/deals/"]').first().click();
  await expect(page).toHaveURL(/\/crm\/deals\/\d+$/);
  await page.keyboard.press('Control+k');
  await search.fill('Colunas');
  await expect(palette.getByText('Colunas', { exact: true })).toHaveCount(0);
});

test('applies an account label to a selected contact and offers its label filter', async ({
  page,
}) => {
  test.skip(
    !process.env.F43_CONTACT_ID,
    'Requires the contact and label fixtures'
  );
  await page.goto(`${account()}/contacts`);
  const contact = /F4.3 Contato fictício/i;
  await page.getByRole('searchbox').first().fill('F4.3 Contato');
  await page.getByRole('checkbox', { name: contact }).check();
  await page
    .getByRole('button', { name: /^(Atribuir rótulo|Assign labels)$/i })
    .click();
  await page.getByText('f45-e2e', { exact: true }).last().click();
  const request = page.waitForResponse(
    item =>
      item.request().method() === 'POST' && item.url().endsWith('/bulk_actions')
  );
  await page
    .getByRole('button', {
      name: /Atribuir etiquetas selecionadas|Assign selected labels/i,
    })
    .click();
  expect((await (await request).json()).payload).toEqual([
    { id: Number(process.env.F43_CONTACT_ID), status: 'updated' },
  ]);
  await page.goto(`${account()}/contacts/labels/f45-e2e`);
  await expect(page.getByRole('checkbox', { name: contact })).toBeVisible();
});

test('serializes simultaneous edits of the same deal revision', async ({
  page,
}) => {
  test.skip(!process.env.F43_DEAL_ID, 'Requires the deal fixture');
  const id = Number(process.env.F43_DEAL_ID);
  const detail = page.waitForResponse(response =>
    new URL(response.url()).pathname.endsWith(
      `/api/v1/accounts/${accountId}/deals/${id}`
    )
  );
  await page.goto(`${account()}/crm/deals/${id}`);
  const loaded = await detail;
  const {
    payload: { revision },
  } = await loaded.json();
  expect(revision).toBeTruthy();
  const requestHeaders = await loaded.request().allHeaders();
  const headers = Object.fromEntries(
    ['access-token', 'client', 'uid', 'token-type'].map(header => [
      header,
      requestHeaders[header],
    ])
  );
  const url = `${origin}/api/v1/accounts/${accountId}/deals/bulk_edit`;
  const results = await Promise.all(
    ['F45 concurrent A', 'F45 concurrent B'].map(async prefix => {
      const value = `${prefix} ${Date.now()}`;
      const response = await page.request.post(url, {
        headers,
        data: {
          bulk_edit: {
            operation: 'source',
            value,
            records: [{ id, revision }],
          },
        },
      });
      expect(response.ok()).toBe(true);
      const { payload } = await response.json();
      return { status: payload[0].status, value };
    })
  );
  expect(results.map(item => item.status).sort()).toEqual(['stale', 'updated']);
  const refreshed = await page.request.get(loaded.url(), { headers });
  expect((await refreshed.json()).payload.source).toBe(
    results.find(item => item.status === 'updated')?.value
  );
});
