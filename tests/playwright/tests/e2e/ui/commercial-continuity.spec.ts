import { createHmac } from 'node:crypto';
import { writeFile } from 'node:fs/promises';
import { expect, test } from '@playwright/test';

const url = process.env.F2_LOCAL_URL;
const fixture = process.env.F2_FIXTURE;
const email = 'marina@fase2.example.test';
const password = 'Fase2-Ficticia-123!';
const pixSecret = 'local-fixture-pix-secret-0123456789';
const widths =
  process.env.F2_FOCUSED === '1'
    ? [390, 1440]
    : [320, 390, 768, 1024, 1440, 1920];

test('connects a fictitious conversation to its proposal, two Pix receipts and contact history', async ({
  page,
  playwright,
}, testInfo) => {
  test.skip(!url || !fixture, 'Requires the isolated F2 fixture');
  test.setTimeout(240_000);
  const baseURL = new URL(url!);
  expect(baseURL.hostname).toBe('127.0.0.1');
  await page.route('**/*', route => {
    return new URL(route.request().url()).origin === baseURL.origin
      ? route.continue()
      : route.abort();
  });

  const {
    account_id: accountId,
    contact_id: contactId,
    conversation_id: conversationId,
    pipeline_id: pipelineId,
  } = JSON.parse(fixture!);
  const client = await playwright.request.newContext({ baseURL: url });
  let login = await client.post('/auth/sign_in', { data: { email, password } });
  if (login.status() === 409 && (await login.json()).sessions_limit_reached) {
    login = await client.post('/auth/sign_in', {
      data: { email, password, revoke_all_sessions: true },
    });
  }
  expect(login.ok()).toBeTruthy();
  const auth: Record<string, string> = {};
  const setAuth = (headers: Record<string, string>) => {
    for (const name of ['access-token', 'client', 'uid', 'token-type']) {
      if (headers[name]) auth[name] = headers[name];
    }
  };
  setAuth(login.headers());
  const scope = `/api/v1/accounts/${accountId}`;
  const path = `/app/accounts/${accountId}`;
  const request = async (method: string, resource: string, data?: object) => {
    const response = await client.fetch(scope + resource, {
      headers: auth,
      method,
      data,
    });
    expect(
      response.ok(),
      `${method} ${resource} returned ${response.status()}`
    ).toBeTruthy();
    setAuth(response.headers());
    if (response.status() === 204) return {};
    return (await response.text()) ? response.json() : {};
  };
  const context = (dealId: number) =>
    request(
      'GET',
      `/contacts/${contactId}/commercial_context?conversation_id=${conversationId}&deal_id=${dealId}`
    );
  const pipeline = (await request('GET', `/pipelines/${pipelineId}`)).payload;
  const openStages = pipeline.pipeline_stages.filter(
    (stage: { stage_type: string }) => stage.stage_type === 'open'
  );
  const dealName = `Identidade Casa Ipê · ${Date.now()}`;
  const createDeal = async (name: string) =>
    (
      await request('POST', '/deals', {
        deal: {
          name,
          value: 1800,
          contact_id: contactId,
          pipeline_id: pipelineId,
          pipeline_stage_id: openStages[0].id,
        },
      })
    ).payload;
  const deal = await createDeal(dealName);
  const alternative = await createDeal('Visita técnica');
  await request('POST', `/deals/${deal.id}/deal_conversations`, {
    conversation_display_id: conversationId,
  });
  await request('POST', `/deals/${deal.id}/move`, {
    pipeline_stage_id: openStages[1].id,
  });

  const proposal = (
    await request('POST', '/proposals', {
      proposal: {
        title: 'Proposta de identidade visual',
        status: 'sent',
        currency: 'BRL',
        contact_id: contactId,
        deal_id: deal.id,
        proposal_items_attributes: [
          { name: 'Projeto de identidade', quantity: 1, unit_price: 1800 },
        ],
      },
    })
  ).payload;
  const conversationPath = `/conversations/${conversationId}`;
  const send = (publicPath: string) =>
    request('POST', `${conversationPath}/messages`, {
      content: `Segue o link: ${url}${publicPath}`,
      message_type: 'outgoing',
    });
  await send(proposal.public_path);
  const accepted = await client.post(`${proposal.public_path}/accept`, {
    maxRedirects: 0,
  });
  expect(accepted.status()).toBe(303);
  expect((await context(deal.id)).payload.active.proposals[0].status).toBe(
    'accepted'
  );

  await request('PATCH', '/pix_charges/receiver', {
    pix_receiver: {
      pix_key: 'recebimentos@fase2.example.test',
      receiver_name: 'ESTUDIO HORIZONTE',
      receiver_city: 'SAO PAULO',
    },
  });
  const bill = async (amount: number) =>
    (
      await request('POST', '/pix_charges/for_proposal', {
        pix_charge: {
          proposal_id: proposal.id,
          description: 'Projeto Casa Ipê',
          amount,
        },
      })
    ).payload;
  const confirm = async (chargeId: number) => {
    const charge = (await request('GET', `/pix_charges/${chargeId}`)).payload;
    const timestamp = Math.floor(Date.now() / 1000).toString();
    const data = '{}';
    const signature = createHmac('sha256', pixSecret)
      .update(`${timestamp}.${data}`)
      .digest('hex');
    const response = await client.post(charge.webhook_path, {
      data,
      headers: {
        'Content-Type': 'application/json',
        'X-Pix-Timestamp': timestamp,
        'X-Pix-Signature': signature,
      },
    });
    expect(response.ok()).toBeTruthy();
  };
  const deposit = await bill(600);
  await send(deposit.public_path);
  expect((await context(deal.id)).payload.active.payment.paid_amount).toBe(0);
  await confirm(deposit.id);
  await confirm(deposit.id);
  const partial = (await context(deal.id)).payload.active;
  expect(partial.deal.status).toBe('open');
  expect(partial.payment).toMatchObject({
    status: 'partial',
    paid_amount: 600,
    remaining_amount: 1200,
  });

  const remainder = await bill(1200);
  await send(remainder.public_path);
  await confirm(remainder.id);
  const complete = (await context(deal.id)).payload.active;
  expect(complete.payment).toMatchObject({
    status: 'settled',
    paid_amount: 1800,
    remaining_amount: 0,
  });
  expect(complete.deal.status).toBe('won');
  expect(complete.receivables).toHaveLength(2);
  expect((await context(alternative.id)).payload.active.proposals).toHaveLength(
    0
  );
  const declinedProposal = (
    await request('POST', '/proposals', {
      proposal: {
        title: 'Proposta alternativa',
        status: 'sent',
        currency: 'BRL',
        contact_id: contactId,
        deal_id: alternative.id,
      },
    })
  ).payload;
  const declined = await client.post(`${declinedProposal.public_path}/reject`, {
    maxRedirects: 0,
  });
  expect(declined.status()).toBe(303);
  const declinedContext = (await context(alternative.id)).payload.active;
  expect(declinedContext.deal.status).toBe('open');
  expect(declinedContext.proposals[0].status).toBe('rejected');
  expect(declinedContext.pix_charges).toHaveLength(0);

  const chargeAttempts = await Promise.all(
    [1, 2].map(attempt =>
      client.post(`${scope}/pix_charges`, {
        headers: auth,
        data: {
          pix_charge: {
            deal_id: alternative.id,
            amount: 1200,
            description: `Reserva simultânea ${attempt}`,
          },
        },
      })
    )
  );
  expect(chargeAttempts.map(response => response.status()).sort()).toEqual([
    200, 422,
  ]);

  const network: Record<string, string[]> = {};
  let surface = '';
  page.on('request', request => {
    const { pathname, search } = new URL(request.url());
    if (
      surface &&
      /\/(commercial_context|commercial_refs|history)$/.test(pathname)
    ) {
      (network[surface] ||= []).push(pathname + search);
    }
  });

  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto(`${url}/app/login`);
  await page.getByTestId('email_input').fill(email);
  await page.getByTestId('password_input').fill(password);
  const browserLogin = page.waitForResponse(
    response =>
      response.url().endsWith('/auth/sign_in') &&
      response.request().method() === 'POST'
  );
  await page.locator('button[type=submit]').click();
  const response = await browserLogin;
  if (response.status() === 409) {
    await page
      .getByRole('button', { name: /^(Encerrar|End)$/i })
      .last()
      .click();
  } else {
    expect(response.status()).toBe(200);
  }
  await page.waitForURL(/\/app\/accounts\/\d+\//);
  for (const theme of ['light', 'dark'] as const) {
    await page.emulateMedia({ colorScheme: theme });
    for (const width of widths) {
      await page.setViewportSize({ width, height: 900 });
      surface = `conversation-${width}-${theme}`;
      await page.goto(`${url}${path}${conversationPath}`);
      await expect(page.getByText(/Pix · (Paid|Pago)/).first()).toBeVisible();
      const contactPanel = page
        .getByRole('button', { name: /^(Contacts?|Contatos?)$/ })
        .and(page.locator('[aria-expanded]'));
      if ((await contactPanel.getAttribute('aria-expanded')) === 'false') {
        await contactPanel.click();
      }
      await expect(
        page.getByText(/Balance to receive|Saldo a receber/).first()
      ).toBeVisible();
      if (width === 1440 && theme === 'light') {
        const selector = page.getByRole('combobox', {
          name: /^(Deal in view|Negocia\u00e7\u00e3o em foco)$/u,
        });
        await selector.selectOption(String(alternative.id));
        await expect(
          page.getByRole('link', { name: 'Visita técnica' }).first()
        ).toBeVisible();
        await expect(
          page.getByRole('link', { name: 'Proposta de identidade visual' })
        ).toHaveCount(0);
        await selector.selectOption(String(deal.id));
        await expect(
          page
            .getByRole('link', { name: /Proposta de identidade visual/ })
            .first()
        ).toBeVisible();
      }
      const appearance = await page.evaluate(() =>
        document.body.classList.contains('dark')
      );
      expect(appearance).toBe(theme === 'dark');
      await page.screenshot({
        path: testInfo.outputPath(`conversation-${width}-${theme}.png`),
      });
      surface = `contact-${width}-${theme}`;
      await page.goto(`${url}${path}/contacts/${contactId}?tab=history`);
      if (width < 1024) {
        await page.locator('[data-contact-sidebar-toggle]').click();
      }
      await expect(
        page
          .getByText(/Pix payment confirmed|Pagamento Pix confirmado/)
          .filter({ visible: true })
          .first()
      ).toBeVisible();
      await expect(
        page
          .getByText(/Pix receipt recorded|Recebimento Pix registrado/)
          .filter({ visible: true })
          .first()
      ).toBeVisible();
      const pageWidth = await page.evaluate(
        () => document.documentElement.scrollWidth
      );
      expect(pageWidth).toBeLessThanOrEqual(width);
      await page.screenshot({
        path: testInfo.outputPath(`contact-${width}-${theme}.png`),
      });
      expect(
        network[surface].filter(entry => entry.endsWith('/history'))
      ).toHaveLength(1);
    }
  }
  surface = '';
  const requestsPath = testInfo.outputPath('commercial-requests.json');
  await writeFile(requestsPath, JSON.stringify(network, null, 2));
  await testInfo.attach('commercial-requests', {
    path: requestsPath,
  });
  await page.emulateMedia({ colorScheme: 'light' });
  await page.setViewportSize({ width: 1440, height: 900 });
  const destinations = [
    {
      route: `/proposals/${proposal.id}`,
      title: proposal.title,
      file: 'proposal-accepted',
    },
    {
      route: `/pix/${remainder.id}`,
      title: 'Projeto Casa Ipê',
      file: 'pix-confirmed',
    },
    {
      route: `/finance/transactions/${complete.receivables[0].id}`,
      title: 'Projeto Casa Ipê',
      file: 'finance-receipt',
    },
  ];
  for (const destination of destinations) {
    await page.goto(`${url}${path}${destination.route}`);
    await expect(
      page.getByText(destination.title, { exact: true }).first()
    ).toBeVisible();
    await page.screenshot({
      path: testInfo.outputPath(`${destination.file}.png`),
    });
  }
  await client.dispose();
});
