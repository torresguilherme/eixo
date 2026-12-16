import { describeTimelineEvent } from '../dealTimeline';

const t = (key, params) =>
  params ? `${key}:${Object.values(params).join(',')}` : key;

describe('describeTimelineEvent', () => {
  it('reads a stage move, with who moved it and the note', () => {
    const view = describeTimelineEvent(
      {
        kind: 'stage_changed',
        data: {
          from: 'Novo',
          to: 'Proposta',
          status: 'open',
          fromStatus: 'open',
          by: 'Ana',
          note: 'Automático: proposta aceita',
        },
      },
      t
    );
    expect(view.text).toBe('CRM.TIMELINE.STAGE_CHANGED:Novo,Proposta');
    expect(view.detail).toBe(
      'CRM.TIMELINE.BY:Ana · Automático: proposta aceita'
    );
  });

  it('marks won deals in green', () => {
    const view = describeTimelineEvent(
      { kind: 'stage_changed', data: { status: 'won' } },
      t
    );
    expect(view).toMatchObject({ tone: 'teal', text: 'CRM.TIMELINE.WON' });
  });

  it('links a customer message to its conversation', () => {
    const view = describeTimelineEvent(
      {
        kind: 'last_message',
        data: { id: 12, incoming: true, preview: 'Quanto custa?' },
      },
      t
    );
    expect(view.text).toBe('CRM.TIMELINE.CUSTOMER_WROTE');
    expect(view.detail).toBe('Quanto custa?');
    expect(view.link).toEqual({
      name: 'inbox_conversation',
      params: { conversation_id: 12 },
    });
  });

  it('links Pix and finance events to their records', () => {
    expect(
      describeTimelineEvent(
        { kind: 'pix_paid', data: { id: 3, amount: 10 } },
        t
      ).link
    ).toEqual({ name: 'pix_detail_index', params: { chargeId: 3 } });
    expect(
      describeTimelineEvent(
        { kind: 'finance_recorded', data: { id: 8, amount: 10 } },
        t
      ).link
    ).toEqual({
      name: 'finance_transaction_index',
      params: { transactionId: 8 },
    });
  });

  it('explains a skipped automation', () => {
    const view = describeTimelineEvent(
      {
        kind: 'automation_run',
        data: {
          flow: 'Boas-vindas',
          status: 'skipped',
          skipReason: 'no_phone',
        },
      },
      t
    );
    expect(view.tone).toBe('amber');
    expect(view.text).toBe('CRM.TIMELINE.AUTOMATION_SKIPPED:Boas-vindas');
    expect(view.detail).toBe('CRM.TIMELINE.SKIP_REASON:no_phone');
  });
});
