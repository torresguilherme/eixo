import { createHmac } from 'node:crypto';
import { expect, test } from '@playwright/test';

test.use({ locale: 'pt-BR' });

test('seller reviews and sends a proposal and two Pix links from the commercial UI', async ({
  page,
  context,
  playwright,
}, testInfo) => {
  const origin = process.env.F2_LOCAL_URL;
  const fixture = process.env.F2_SELLER_FIXTURE;
  test.skip(!origin || !fixture, 'Requires the isolated seller fixture');
  test.setTimeout(240_000);
  expect(new URL(origin!).hostname).toBe('127.0.0.1');
  const { account_id, contact_id, conversation_id } = JSON.parse(fixture!);
  await context.route('**/*', route =>
    new URL(route.request().url()).origin === origin
      ? route.continue()
      : route.abort()
  );

  const dashboard = `${origin}/app/accounts/${account_id}`;
  const conversation = `${dashboard}/conversations/${conversation_id}`;
  const scope = `/api/v1/accounts/${account_id}`;
  const proposalTitle = 'Projeto Portal das Flores';
  const draftText = 'Olá, segue o material para sua revisão.';
  const paymentValue = (label: string) =>
    page
      .getByText(label, { exact: true })
      .locator('..')
      .getByRole('definition');
  const screenshot = (name: string) =>
    page.screenshot({ path: testInfo.outputPath(`${name}.png`) });
  const panel = async () => {
    const toggle = page
      .getByRole('button', { name: 'Contatos', exact: true })
      .and(page.locator('[aria-expanded]'));
    await expect(toggle).toBeVisible();
    if ((await toggle.getAttribute('aria-expanded')) === 'false')
      await toggle.click();
    await expect(
      page.getByRole('button', { name: 'Negociações', exact: true })
    ).toBeVisible();
  };

  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto(`${origin}/app/login`);
  await page.getByTestId('email_input').fill('vendas@fase2.example.test');
  await page.getByTestId('password_input').fill('Fase2-Ficticia-123!');
  await page.locator('button[type=submit]').click();
  await page.waitForURL(/\/app\/accounts\/\d+\//);
  await page.goto(conversation);
  await panel();
  await expect(
    page.getByText('Este contato ainda não tem negociação.')
  ).toBeVisible();
  await screenshot('conversa-sem-negociacao');

  const createDeal = async (name: string) => {
    await page
      .getByRole('button', { name: 'Criar negociação', exact: true })
      .click();
    await page.getByLabel('Nome', { exact: true }).fill(name);
    await page.getByLabel('Valor (opcional)').fill('1800,00');
    await page.getByRole('button', { name: 'Criar', exact: true }).click();
    await expect(
      page.getByRole('link', { name, exact: true }).first()
    ).toBeVisible();
  };
  await createDeal('Identidade Portal das Flores');
  await createDeal('Visita de acompanhamento');
  const selection = page.getByRole('combobox', { name: 'Negociação em foco' });
  await selection.focus();
  await expect(selection).toBeFocused();
  await selection.selectOption({ label: 'Identidade Portal das Flores' });
  await expect(
    page
      .getByRole('link', { name: 'Identidade Portal das Flores', exact: true })
      .first()
  ).toBeVisible();
  const stage = page.getByRole('combobox', { name: 'Mover para etapa' });
  const moved = page.waitForResponse(
    response =>
      response.request().method() === 'POST' &&
      /\/deals\/\d+\/move$/.test(response.url())
  );
  await stage.selectOption({ label: 'Em negociação' });
  expect((await moved).ok()).toBeTruthy();
  await expect(stage).toBeEnabled();
  await screenshot('conversa-multiplas-negociacoes');

  const editor = page.locator('.ProseMirror[contenteditable=true]').last();
  await editor.fill(draftText);
  await page
    .getByRole('link', { name: 'Criar proposta', exact: true })
    .first()
    .click();
  await page.getByRole('textbox', { name: /^Título$/ }).fill(proposalTitle);
  await page.getByRole('textbox', { name: /^Nome$/ }).fill('Identidade visual');
  await page.getByLabel(/Preço unitário/).fill('1800,00');
  const proposalSaved = page.waitForResponse(
    response =>
      response.request().method() === 'POST' &&
      response.url().endsWith('/proposals')
  );
  await page.getByRole('button', { name: 'Salvar', exact: true }).click();
  const proposalResponse = await proposalSaved;
  expect(proposalResponse.ok()).toBeTruthy();
  const proposal = (await proposalResponse.json()).payload;
  const proposalURL = `${dashboard}/proposals/${proposal.id}?conversationId=${conversation_id}`;
  await page.waitForURL(proposalURL);
  await expect(
    page.getByRole('combobox', { name: /Alterar situa|Change status/i })
  ).toHaveValue('draft');

  const prepareAndSend = async (
    publicPath: string,
    screenshotName: string,
    preserveDraft = false,
    beforeSend?: () => Promise<void>
  ) => {
    const messages: string[] = [];
    const onRequest = (request: import('@playwright/test').Request) => {
      if (request.method() === 'POST' && request.url().endsWith('/messages'))
        messages.push(request.url());
    };
    page.on('request', onRequest);
    await page
      .getByRole('button', {
        name: /Enviar na conversa|Enviar na conversação|Send in conversation/,
      })
      .click();
    await expect(page).toHaveURL(conversation);
    await expect(editor).toContainText(publicPath);
    if (preserveDraft) await expect(editor).toContainText(draftText);
    expect(messages).toHaveLength(0);
    await screenshot(screenshotName);
    await beforeSend?.();
    const sent = page.waitForResponse(
      response =>
        response.request().method() === 'POST' &&
        response.url().endsWith(`/conversations/${conversation_id}/messages`)
    );
    await page.getByRole('button', { name: /^Enviar \(/ }).click();
    expect((await sent).ok()).toBeTruthy();
    expect(messages).toHaveLength(1);
    page.off('request', onRequest);
  };

  const customer = await context.newPage();
  await prepareAndSend(
    proposal.public_path,
    'proposta-rascunho-na-conversa',
    true,
    async () => {
      await customer.goto(origin + proposal.public_path);
      await expect(customer.getByText(/^(Rascunho|Draft)$/)).toBeVisible();
    }
  );
  await expect(async () => {
    await customer.reload();
    await expect(customer.getByText(/^(Enviada|Sent)$/)).toBeVisible({
      timeout: 500,
    });
  }).toPass({ timeout: 15_000 });
  await customer.screenshot({
    path: testInfo.outputPath('proposta-enviada.png'),
  });
  await customer.getByRole('button', { name: /Aceitar|Accept/ }).click();
  await expect(
    customer.getByRole('button', { name: /Aceitar|Accept/ })
  ).toHaveCount(0);
  await customer.close();

  // The fixture's administrator can obtain the simulated webhook endpoint.
  // The seller does not have access to that endpoint in the dashboard.
  const admin = await playwright.request.newContext({ baseURL: origin });
  const session = await admin.post('/auth/sign_in', {
    data: {
      email: 'marina@fase2.example.test',
      password: 'Fase2-Ficticia-123!',
    },
  });
  expect(session.ok()).toBeTruthy();
  const auth = Object.fromEntries(
    Object.entries(session.headers()).filter(([name]) =>
      ['access-token', 'client', 'uid', 'token-type'].includes(name)
    )
  );
  const confirm = async (id: number) => {
    const details = await admin.get(`${scope}/pix_charges/${id}`, {
      headers: auth,
    });
    expect(details.ok()).toBeTruthy();
    const { webhook_path } = (await details.json()).payload;
    const timestamp = Math.floor(Date.now() / 1000).toString();
    const body = '{}';
    const signature = createHmac(
      'sha256',
      'local-fixture-pix-secret-0123456789'
    )
      .update(`${timestamp}.${body}`)
      .digest('hex');
    const result = await admin.post(webhook_path, {
      data: body,
      headers: {
        'Content-Type': 'application/json',
        'X-Pix-Timestamp': timestamp,
        'X-Pix-Signature': signature,
      },
    });
    expect(result.ok()).toBeTruthy();
  };

  const createPix = async (amount?: string) => {
    await page.goto(proposalURL);
    await page
      .getByRole('button', {
        name: /Abrir ou gerar|Abrir ou criar|Open or create Pix/,
      })
      .click();
    const form = page.getByRole('dialog');
    const amountInput = form.getByLabel(/^Valor|^Amount/).first();
    if (amount) await amountInput.fill(amount);
    else await expect(amountInput).toHaveValue(/^R\$\s*1\.200,00$/);
    const saved = page.waitForResponse(
      response =>
        response.request().method() === 'POST' &&
        response.url().endsWith('/pix_charges/for_proposal')
    );
    await form.getByRole('button', { name: 'Salvar', exact: true }).click();
    const result = await saved;
    expect(result.ok()).toBeTruthy();
    const charge = (await result.json()).payload;
    await page.waitForURL(
      `${dashboard}/pix/${charge.id}?conversationId=${conversation_id}`
    );
    return charge;
  };

  const deposit = await createPix('600,00');
  await prepareAndSend(deposit.public_path, 'pix-sinal-rascunho');
  await panel();
  await confirm(deposit.id);
  await confirm(deposit.id);
  await expect(paymentValue('Recebido')).toHaveText('R$ 600,00');
  await expect(paymentValue('Saldo a receber')).toHaveText('R$ 1.200,00');
  await expect(stage).toBeVisible();
  await screenshot('conversa-pagamento-parcial');

  const balance = await createPix();
  await prepareAndSend(balance.public_path, 'pix-saldo-rascunho');
  await panel();
  await confirm(balance.id);
  await expect(paymentValue('Recebido')).toHaveText('R$ 1.800,00');
  await expect(paymentValue('Saldo a receber')).toHaveText('R$ 0,00');
  await expect(selection.locator('option:checked')).toHaveText(
    'Identidade Portal das Flores'
  );
  await expect(
    page.getByRole('link', { name: 'Agendar retorno de pós-venda' })
  ).toBeVisible();
  await screenshot('conversa-pagamento-integral');

  await page.goto(`${dashboard}/contacts/${contact_id}?tab=history`);
  await expect(
    page.getByText('Pagamento Pix confirmado', { exact: true })
  ).toHaveCount(2);
  await expect(
    page.getByText('Recebimento Pix registrado', { exact: true })
  ).toHaveCount(2);
  await screenshot('ficha-historico');
  const entries = page.getByRole('link', {
    name: 'Recebimento Pix registrado',
  });
  const receiptPaths = await entries.evaluateAll(links =>
    links.map(link => link.getAttribute('href'))
  );
  for (const [index, receipt] of receiptPaths.entries()) {
    await page.goto(origin + receipt);
    await expect(
      page.getByRole('heading', { name: proposalTitle })
    ).toBeVisible();
    await expect(
      page.getByText(index === 0 ? 'R$ 1.200,00' : 'R$ 600,00', { exact: true })
    ).toBeVisible();
    await screenshot(`financeiro-recebimento-${index + 1}`);
  }
  await admin.dispose();
});
