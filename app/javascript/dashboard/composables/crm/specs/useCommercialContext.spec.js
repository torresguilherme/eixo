import { afterEach, describe, expect, it, vi } from 'vitest';
import { effectScope, ref } from 'vue';
import ContactsAPI from 'dashboard/api/contacts';
import { BUS_EVENTS } from 'shared/constants/busEvents';
import { emitter } from 'shared/helpers/mitt';
import { useCommercialContext } from '../useCommercialContext';

vi.mock('dashboard/api/contacts', () => ({
  default: { getCommercialContext: vi.fn() },
}));

const response = (id, name) => ({
  data: {
    payload: {
      deals: [{ id }],
      active_deal_id: id,
      active: { deal: { id, name } },
    },
  },
});

describe('useCommercialContext', () => {
  const create = () => {
    const scope = effectScope();
    const contactId = ref(4);
    const conversationId = ref(9);
    const state = scope.run(() =>
      useCommercialContext({ accountId: ref(1), contactId, conversationId })
    );
    return { scope, contactId, conversationId, state };
  };

  afterEach(() => {
    vi.clearAllMocks();
    vi.useRealTimers();
  });

  it('cancels the old contact request and clears its data when the conversation changes', async () => {
    let firstSignal;
    ContactsAPI.getCommercialContext.mockImplementationOnce(
      (id, { signal }) => {
        firstSignal = signal;
        return new Promise((resolve, reject) => {
          signal.addEventListener(
            'abort',
            () => reject(new Error('canceled')),
            { once: true }
          );
        });
      }
    );
    ContactsAPI.getCommercialContext.mockResolvedValueOnce(
      response(8, 'New deal')
    );

    const { scope, contactId, state } = create();
    contactId.value = 10;
    await vi.waitFor(() =>
      expect(state.active.value?.deal.name).toBe('New deal')
    );
    expect(firstSignal.aborted).toBe(true);
    expect(state.isError.value).toBe(false);
    scope.stop();
  });

  it('keeps the selected deal when a matching payment notification refreshes the context', async () => {
    vi.useFakeTimers();
    ContactsAPI.getCommercialContext
      .mockResolvedValueOnce(response(2, 'Initial deal'))
      .mockResolvedValueOnce(response(8, 'Selected deal'))
      .mockResolvedValueOnce(response(8, 'Paid deal'));

    const { scope, state } = create();
    await vi.advanceTimersByTimeAsync(0);
    await state.selectDeal(8);
    emitter.emit(BUS_EVENTS.COMMERCIAL_UPDATED, {
      account_id: 2,
      contact_id: 4,
    });
    await vi.advanceTimersByTimeAsync(300);
    expect(ContactsAPI.getCommercialContext).toHaveBeenCalledTimes(2);

    emitter.emit(BUS_EVENTS.COMMERCIAL_UPDATED, {
      account_id: 1,
      contact_id: 4,
    });
    emitter.emit(BUS_EVENTS.COMMERCIAL_UPDATED, {
      account_id: 1,
      contact_id: 4,
    });
    await vi.advanceTimersByTimeAsync(300);
    expect(ContactsAPI.getCommercialContext).toHaveBeenCalledTimes(3);
    expect(ContactsAPI.getCommercialContext).toHaveBeenLastCalledWith(
      4,
      expect.objectContaining({ conversationId: 9, dealId: 8 })
    );
    expect(state.active.value.deal.name).toBe('Paid deal');
    scope.stop();
  });

  it('marks a deal transition and removes stale context if the selection fails', async () => {
    ContactsAPI.getCommercialContext
      .mockResolvedValueOnce(response(2, 'Initial deal'))
      .mockRejectedValueOnce(new Error('unavailable'));
    const { scope, state } = create();
    await vi.waitFor(() => expect(state.active.value?.deal.id).toBe(2));

    const pending = state.selectDeal(8);
    expect(state.isSelecting.value).toBe(true);
    await pending;

    expect(state.isError.value).toBe(true);
    expect(state.active.value).toBeUndefined();
    expect(state.isSelecting.value).toBe(false);
    scope.stop();
  });

  it('keeps the initial deal in view when a payment changes its priority', async () => {
    ContactsAPI.getCommercialContext
      .mockResolvedValueOnce(response(2, 'Open deal'))
      .mockImplementationOnce((id, { dealId }) =>
        Promise.resolve(
          dealId === 2
            ? response(2, 'Won deal')
            : response(8, 'Other open deal')
        )
      );
    const { scope, state } = create();
    await vi.waitFor(() =>
      expect(state.active.value?.deal.name).toBe('Open deal')
    );

    await state.refresh();

    expect(state.active.value.deal.name).toBe('Won deal');
    scope.stop();
  });
});
