import { test, expect, APIRequestContext } from '@playwright/test';
import { apiOk, accountPath, apiContext } from '@utils/secretary-api';

// End-to-end test of the "secretary flow": the day-to-day route a one-person
// secretaria walks to turn a sale into money, the part unit tests never
// exercise because it crosses modules.
//
//   1. the client becomes a contact;
//   2. the secretaria opens a CRM deal for the contact;
//   3. she builds a proposal for the deal and sends it;
//   4. the client accepts it through the public link;
//   5. she charges with Pix, generated from the accepted proposal;
//   6. the payment provider confirms the charge through the signed webhook;
//   7. the income lands in the finance module without being typed again.
//
// The regression this protects is the integration between modules: proposal ->
// Pix -> finance. It runs as one ordered test with steps so the shared state
// between the stages is explicit, and it talks to the API the same way the
// dashboard does.
test('Secretary flow - from a contact to received payment', async ({ request }) => {
  apiContext(); // fail fast with a clear message when the token is missing.

  const unique = Date.now();
  let contactId: number;
  let dealId: number;
  let proposalId: number;
  let proposalToken: string;
  let chargeId: number;
  let chargeWebhookToken: string;

  await test.step('the client becomes a contact', async () => {
    // Contacts take top-level params (the controller wraps none), unlike the
    // nested resources below.
    const contact = await apiOk(request, 'post', accountPath('/contacts'), {
      name: `Cliente E2E ${unique}`,
      email: `cliente+${unique}@example.test`,
      phone_number: `+55119${String(unique).slice(-8)}`,
    });
    contactId = contact.payload.contact.id;
    expect(contactId).toBeTruthy();
  });

  await test.step('the secretaria opens a deal in the default pipeline', async () => {
    const pipeline = await ensurePipeline(request);

    const deal = await apiOk(request, 'post', accountPath('/deals'), {
      deal: {
        name: `Negócio E2E ${unique}`,
        value: 250.5,
        pipeline_id: pipeline.id,
        pipeline_stage_id: pipeline.pipeline_stages[0].id,
        contact_id: contactId,
      },
    });
    dealId = deal.payload.id;
    expect(deal.payload.contact_id).toBe(contactId);
    expect(deal.payload.status).toBe('open');
  });

  await test.step('she builds and sends a proposal for the deal', async () => {
    const proposal = await apiOk(request, 'post', accountPath('/proposals'), {
      proposal: {
        title: `Proposta E2E ${unique}`,
        currency: 'BRL',
        status: 'sent',
        contact_id: contactId,
        deal_id: dealId,
        proposal_items_attributes: [
          { name: 'Consulta', quantity: 2, unit_price: 100 },
          { name: 'Material', quantity: 1, unit_price: 50.5 },
        ],
      },
    });
    proposalId = proposal.payload.id;
    proposalToken = proposal.payload.public_token;
    // Totals are derived server-side from the items.
    expect(proposal.payload.total).toBe(250.5);
    expect(proposal.payload.status).toBe('sent');
  });

  await test.step('the client accepts the proposal through the public link', async () => {
    const response = await request.post(`${baseUrl()}/p/${proposalToken}/accept`, {
      maxRedirects: 0,
    });
    // The public decision redirects back to the proposal page.
    expect([200, 302, 303]).toContain(response.status());

    const stored = await apiOk(request, 'get', accountPath(`/proposals/${proposalId}`));
    expect(stored.payload.status).toBe('accepted');
    expect(stored.payload.accepted_at).toBeTruthy();
  });

  await test.step('she charges the accepted proposal with Pix', async () => {
    // Guarantee the account has a receiving account, so the income has a home.
    await apiOk(request, 'get', accountPath('/finance/accounts'));

    // The Pix receiver is account-level (administrator-only) and does not come
    // from the seed, so the secretaria sets it up before the first charge.
    await apiOk(request, 'patch', accountPath('/pix_charges/receiver'), {
      pix_receiver: {
        pix_key: 'financeiro@eixo.test',
        receiver_name: 'EIXO TESTE',
        receiver_city: 'SAO PAULO',
      },
    });

    const charge = await apiOk(request, 'post', accountPath('/pix_charges'), {
      pix_charge: {
        amount: 250.5,
        description: `Pix proposta ${unique}`,
        contact_id: contactId,
        deal_id: dealId,
        proposal_id: proposalId,
      },
    });
    chargeId = charge.payload.id;
    expect(charge.payload.status).toBe('pending');
    expect(charge.payload.br_code, 'the BR Code must be generated').toBeTruthy();
    expect(charge.payload.amount).toBe(250.5);

    // The webhook token (needed to confirm the payment) is only exposed on the
    // charge detail, never in the list.
    const detail = await apiOk(request, 'get', accountPath(`/pix_charges/${chargeId}`));
    chargeWebhookToken = detail.payload.webhook_token;
    expect(chargeWebhookToken).toBeTruthy();
  });

  await test.step('the provider confirms the payment through the signed webhook', async () => {
    const secret = (await apiOk(request, 'get', accountPath('/pix_charges/webhook'))).payload.secret;
    expect(secret, 'the account must have a Pix webhook secret').toBeTruthy();

    const timestamp = Math.floor(Date.now() / 1000).toString();
    const rawBody = '{}';
    const { createHmac } = await import('crypto');
    const signature = createHmac('sha256', secret).update(`${timestamp}.${rawBody}`).digest('hex');

    const response = await request.post(`${baseUrl()}/webhooks/pix/${chargeWebhookToken}`, {
      headers: {
        'Content-Type': 'application/json',
        'X-Pix-Timestamp': timestamp,
        'X-Pix-Signature': signature,
      },
      data: rawBody,
    });
    expect(response.status(), await response.text()).toBe(200);

    const charge = await apiOk(request, 'get', accountPath(`/pix_charges/${chargeId}`));
    expect(charge.payload.status).toBe('paid');
    expect(charge.payload.paid_at).toBeTruthy();
  });

  await test.step('the paid Pix lands in finance without being typed again', async () => {
    const transactions = await apiOk(
      request,
      'get',
      accountPath(`/finance/transactions?contact_id=${contactId}`)
    );
    const income = transactions.payload.find(
      (t: { deal_id: number; kind: string }) => t.deal_id === dealId && t.kind === 'income'
    );
    expect(income, 'a paid Pix must create an income entry').toBeTruthy();
    expect(income.status).toBe('paid');
    expect(income.amount).toBe(250.5);
  });
});

function baseUrl(): string {
  return process.env.BASE_URL ?? 'http://localhost:3000';
}

// A fresh account has CRM enabled but no pipeline yet, so the first thing the
// secretaria does is set one up. Returns an existing pipeline when there is
// one (a seeded account), otherwise creates a default pipeline with an open
// stage, which is what the deal needs.
async function ensurePipeline(request: APIRequestContext): Promise<{
  id: number;
  pipeline_stages: { id: number }[];
}> {
  const existing = await apiOk(request, 'get', accountPath('/pipelines'));
  if (existing.payload.length > 0) {
    return existing.payload[0];
  }

  const pipeline = await apiOk(request, 'post', accountPath('/pipelines'), {
    pipeline: { name: 'Vendas', is_default: true },
  });
  await apiOk(request, 'post', accountPath(`/pipelines/${pipeline.payload.id}/pipeline_stages`), {
    pipeline_stage: { name: 'Negociação', stage_type: 'open', probability: 50 },
  });

  return (await apiOk(request, 'get', accountPath(`/pipelines/${pipeline.payload.id}`))).payload;
}
