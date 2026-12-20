import { expect, test } from '@playwright/test';

test.use({ locale: 'pt-BR', viewport: { width: 320, height: 900 } });

for (const colorScheme of ['light', 'dark'] as const) {
  test(`contacts keeps its module controls usable at 320px in ${colorScheme}`, async ({
    page,
    context,
  }) => {
    const origin = process.env.F3_LOCAL_URL;
    test.skip(!origin, 'Requires the local commercial fixture');
    expect(new URL(origin!).hostname).toBe('127.0.0.1');
    await context.route('**/*', route =>
      new URL(route.request().url()).origin === origin
        ? route.continue()
        : route.abort()
    );
    await page.emulateMedia({ colorScheme });
    await page.goto(`${origin}/app/login`);
    await page.getByTestId('email_input').fill('vendas@fase2.example.test');
    await page.getByTestId('password_input').fill('Fase2-Ficticia-123!');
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

    const accountPath = new URL(page.url()).pathname.match(
      /\/app\/accounts\/\d+/
    );
    await page.goto(`${origin}${accountPath![0]}/contacts`);
    const title = page.getByRole('heading', { name: 'Contatos', exact: true });
    const header = page.locator('header').filter({ has: title });
    const add = header.getByRole('button', { name: 'Adicionar contato' });
    const compose = header.getByRole('button', { name: 'Enviar mensagem' });
    await expect(title).toBeInViewport({ ratio: 1 });
    await expect(add).toBeInViewport({ ratio: 1 });
    await expect(compose).toBeInViewport({ ratio: 1 });

    const search = page.getByRole('searchbox', { name: 'Pesquisar contatos' });
    const filter = page.getByRole('button', { name: 'Filtrar contatos' });
    await expect(search).toHaveCSS('height', '32px');
    await search.focus();
    await page.keyboard.press('Tab');
    await expect(filter).toBeFocused();
    await expect(
      page.locator('#toggleContactsFilterButton:focus-visible')
    ).toBeVisible();
    await page.keyboard.press('Enter');
    await expect(
      page.getByRole('heading', { name: 'Filtrar contatos' })
    ).toBeInViewport({ ratio: 1 });
    await expect(
      page.getByRole('button', { name: 'Aplicar filtros' })
    ).toBeInViewport({ ratio: 1 });
  });
}
