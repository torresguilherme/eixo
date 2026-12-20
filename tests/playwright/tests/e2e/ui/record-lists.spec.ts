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
  await expect(totals).toHaveCount(3);
  await expect(totals.nth(1)).toHaveText(/R\$\s*9\.876\.543\.210,98/);
  await expect(totals.nth(2)).toHaveText(/-R\$\s*9\./);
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
  await expect(zero).toContainText(/Previsto|Planned/i);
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
  const expand = page.getByRole('button', {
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
