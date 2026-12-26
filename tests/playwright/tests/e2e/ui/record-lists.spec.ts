import { expect, test as base, type BrowserContext } from '@playwright/test';

const origin = process.env.F3_LOCAL_URL;
type SignedIn = {
  dashboard: string;
  state: Awaited<ReturnType<BrowserContext['storageState']>>;
};

const restrictToFixture = (context: BrowserContext) =>
  context.route('**/*', route =>
    new URL(route.request().url()).origin === origin
      ? route.continue()
      : route.abort()
  );

const test = base.extend<object, { signedIn: SignedIn }>({
  signedIn: [
    async ({ browser }, use) => {
      expect(new URL(origin!).hostname).toBe('127.0.0.1');
      const context = await browser.newContext({ locale: 'pt-BR' });
      try {
        await restrictToFixture(context);
        const page = await context.newPage();
        await page.goto(`${origin}/app/login`);
        await page
          .getByTestId('email_input')
          .fill('f3-listas@fase3.example.test');
        await page.getByTestId('password_input').fill('Fase3-Ficticia-123!');
        const login = page.waitForResponse(
          response =>
            response.url().endsWith('/auth/sign_in') &&
            response.request().method() === 'POST'
        );
        await page.locator('button[type=submit]').click();
        const response = await login;
        if (response.status() === 409) {
          await page
            .getByRole('button', { name: /^(Encerrar|End)$/i })
            .last()
            .click();
        } else {
          expect(response.status()).toBe(200);
        }
        await page.waitForURL(/\/app\/accounts\/\d+\//);
        const account = new URL(page.url()).pathname.match(
          /\/app\/accounts\/\d+/
        )![0];
        const state = await context.storageState();
        await page.close();
        await use({ dashboard: `${origin}${account}`, state });
      } finally {
        await context.close();
      }
    },
    { scope: 'worker' },
  ],
  storageState: async ({ signedIn }, use) => {
    await use(signedIn.state);
  },
});

test.skip(!origin, 'Requires the local commercial and list fixtures');
test.describe.configure({ mode: 'serial' });
test.use({ locale: 'pt-BR', viewport: { width: 320, height: 900 } });

test.beforeEach(async ({ context }) => {
  await restrictToFixture(context);
});

test('leaves large, negative and zero finance amounts readable', async ({
  page,
  signedIn,
}) => {
  await page.goto(`${signedIn.dashboard}/finance/overview`);
  const totals = page.locator('[data-finance-overview-total]');
  await expect(totals).toHaveCount(4);
  await expect(totals.nth(2)).toHaveText(/R\$\s*9\.876\.543\.210,98/);
  await expect(totals.nth(3)).toHaveText(/-R\$\s*9\./);
  for (const amount of await totals.all()) {
    await expect(amount).toHaveCSS('text-overflow', 'clip');
    expect(await amount.evaluate(node => node.scrollWidth)).toBeLessThanOrEqual(
      await amount.evaluate(node => node.clientWidth)
    );
  }
  const zero = page
    .getByRole('row')
    .filter({ hasText: 'F3 Recebimento zerado' });
  await expect(zero).toContainText(/R\$\s*0,00/);
  await expect(zero).toContainText(/A receber|Receivable|Previsto|Planned|Vencido|Overdue/i);
  const small = page
    .getByRole('row')
    .filter({ hasText: 'F3 Recebimento pequeno' });
  await expect(small).toContainText(/R\$\s*0,01/);
});

test('opens a proposal from its record link by keyboard', async ({
  page,
  signedIn,
}) => {
  await page.goto(`${signedIn.dashboard}/proposals/list`);
  const table = page
    .getByRole('region')
    .filter({ has: page.getByRole('table') });
  const firstLink = table.getByRole('link').first();
  await expect(firstLink).toBeVisible();
  await table.focus();
  await page.keyboard.press('Tab');
  await expect(firstLink).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(page).toHaveURL(/\/proposals\/\d+$/);
});

test('selects a contact and expands its edit controls by keyboard', async ({
  page,
  signedIn,
}) => {
  await page.goto(`${signedIn.dashboard}/contacts`);
  const checkbox = page.getByRole('checkbox', { name: 'Rafael Mendes' });
  await checkbox.focus();
  await page.keyboard.press('Space');
  await expect(checkbox).toBeChecked();
  const expand = checkbox
    .locator('xpath=ancestor::*[.//button[@aria-expanded]][1]')
    .getByRole('button', {
      name: /Alterar detalhes do contato|Edit contact details/i,
    });
  await expect(expand).toHaveAttribute('aria-expanded', 'false');
  await expand.focus();
  await page.keyboard.press('Enter');
  await expect(expand).toHaveAttribute('aria-expanded', 'true');
});

test('keeps the reply composer and commercial context accessible', async ({
  page,
  signedIn,
}) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto(`${signedIn.dashboard}/conversations/3`);
  const panel = page
    .getByRole('button', { name: /^(Contatos|Contacts)$/ })
    .and(page.locator('[aria-expanded]'));
  await expect(panel).toBeVisible();
  if ((await panel.getAttribute('aria-expanded')) === 'false') {
    await panel.click();
  }
  await expect(
    page.getByText(/Saldo a receber|Balance to receive/)
  ).toBeVisible();
  await expect(page.locator('[contenteditable="true"]').last()).toBeVisible();
});

test.describe('touch', () => {
  test.use({ hasTouch: true, isMobile: true });

  test('keeps the Pix edit action reachable without hovering', async ({
    page,
    signedIn,
  }) => {
    await page.goto(`${signedIn.dashboard}/pix/list`);
    const edit = page.getByRole('button', { name: /Editar|Edit/i }).first();
    await expect(edit).toHaveCSS('min-height', '44px');
    await edit.scrollIntoViewIfNeeded();
    await expect(edit).toBeInViewport({ ratio: 1 });
    await edit.tap();
    await expect(page.getByRole('dialog')).toBeVisible();
  });
});

test('distinguishes proposal loading, API error, permission, empty list and no matches', async ({
  page,
  signedIn,
}) => {
  const endpoint = /\/api\/v1\/accounts\/\d+\/proposals(?:\?|$)/;
  let status = 503;
  let releaseResponse!: () => void;
  const delayedResponse = new Promise<void>(resolve => {
    releaseResponse = resolve;
  });
  await page.route(endpoint, async route => {
    if (status === 503) await delayedResponse;
    await route.fulfill({
      status,
      json: status === 200 ? { payload: [], meta: { count: 0 } } : {},
    });
  });

  await page.goto(`${signedIn.dashboard}/proposals/list`);
  const failure = page.getByRole('heading', {
    name: 'Não foi possível carregar estes registros',
  });
  const forbidden = page.getByRole('heading', {
    name: 'Você não tem permissão para ver estes registros',
  });
  const retry = page.getByRole('button', { name: 'Tentar novamente' });
  try {
    await expect(page.locator('svg.animate-spin').first()).toBeVisible();
    await expect(failure).toBeHidden();
    await expect(forbidden).toBeHidden();
  } finally {
    releaseResponse();
  }
  await expect(failure).toBeVisible();
  status = 403;
  await retry.click();
  await expect(forbidden).toBeVisible();
  await expect(retry).toBeHidden();

  status = 200;
  await page.reload();
  await expect(
    page.getByRole('heading', { name: /nenhuma proposta|no proposals/i })
  ).toBeVisible();

  const search = page.getByRole('searchbox');
  await search.fill('Proposta fictícia inexistente');
  await expect(
    page.getByRole('heading', { name: 'Nada encontrado com esses filtros' })
  ).toBeVisible();
  await page.getByRole('button', { name: 'Limpar filtros' }).click();
  await expect(search).toHaveValue('');
});

test('keeps catalog searches and name validation usable at 320px', async ({
  page,
  signedIn,
}) => {
  for (const item of [
    {
      route: 'categories',
      record: 'F3 Identidade de marca',
      create: 'Nova categoria',
      save: 'Salvar categoria',
      error: 'O nome da categoria é obrigatório',
    },
    {
      route: 'suppliers',
      record: 'F3 Oficina Horizonte',
      create: 'Novo fornecedor',
      save: 'Salvar fornecedor',
      error: 'O nome do fornecedor é obrigatório',
    },
  ]) {
    await page.goto(`${signedIn.dashboard}/catalog/${item.route}`);
    const row = page.getByRole('row', { name: new RegExp(item.record) });
    await expect(row).toBeVisible();
    const search = page.getByRole('searchbox');
    await search.fill('Registro fictício inexistente');
    await expect(
      page.getByRole('heading', { name: 'Nada encontrado com esses filtros' })
    ).toBeVisible();
    await page.getByRole('button', { name: 'Limpar filtros' }).click();
    await expect(row).toBeVisible();

    await page.getByRole('button', { name: item.create, exact: true }).click();
    const dialog = page.getByRole('dialog');
    const name = dialog.getByRole('textbox', { name: 'Nome', exact: true });
    await expect(name).toBeFocused();
    await expect(name).not.toHaveAttribute('aria-invalid', 'true');
    await dialog.getByRole('button', { name: item.save }).click();
    await expect(name).toHaveAttribute('aria-invalid', 'true');
    await expect(name).toHaveAccessibleDescription(item.error);
  }
});

test('opens and closes the mobile navigation by keyboard from Home', async ({
  page,
  signedIn,
}) => {
  await page.goto(`${signedIn.dashboard}/inicio`);
  const toggle = page.getByRole('button', { name: 'Alternar barra lateral' });
  const sidebar = page.locator('#dashboard-sidebar');
  await expect(toggle).toHaveAttribute('aria-expanded', 'false');
  await expect(sidebar).toHaveAttribute('inert', '');
  await toggle.focus();
  await page.keyboard.press('Enter');
  await expect(toggle).toHaveAttribute('aria-expanded', 'true');
  await expect(sidebar).not.toHaveAttribute('inert');
  await page.keyboard.press('Enter');
  await expect(toggle).toHaveAttribute('aria-expanded', 'false');
  await expect(sidebar).toHaveAttribute('inert', '');
});
