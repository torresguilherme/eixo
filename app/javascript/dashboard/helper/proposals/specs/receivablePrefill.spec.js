import { reactive } from 'vue';
import { receivablePrefill } from '../receivablePrefill';

describe('receivablePrefill', () => {
  it('builds a planned income for the proposal total and its deal', () => {
    expect(
      receivablePrefill({
        title: 'Site',
        total: '2500.0',
        deal: { id: 1, name: 'Acme', status: 'open' },
      })
    ).toEqual({
      kind: 'income',
      status: 'planned',
      amount: '2500.0',
      description: 'Site',
      dealId: 1,
      deal: { id: 1, name: 'Acme' },
    });
  });

  it('can be stored in the history state even from a reactive proposal', () => {
    const proposal = reactive({ title: 'Site', total: 10, deal: { id: 1 } });
    expect(() => structuredClone(receivablePrefill(proposal))).not.toThrow();
    expect(() => structuredClone({ deal: proposal.deal })).toThrow();
  });
});
