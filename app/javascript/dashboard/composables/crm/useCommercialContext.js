import { computed, onScopeDispose, ref, watch } from 'vue';
import { useTimeoutFn } from '@vueuse/core';
import camelcaseKeys from 'camelcase-keys';
import ContactsAPI from 'dashboard/api/contacts';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import { BUS_EVENTS } from 'shared/constants/busEvents';
import { emitter } from 'shared/helpers/mitt';

const REFRESH_DELAY = 250;

export function useCommercialContext({ accountId, contactId, conversationId }) {
  const context = ref(null);
  const requestedDealId = ref(null);
  const isError = ref(false);
  const { run, abort, isPending } = useAbortableRequest();
  const active = computed(() => context.value?.active);
  const isSelecting = computed(
    () =>
      isPending.value &&
      requestedDealId.value != null &&
      requestedDealId.value !== context.value?.activeDealId
  );

  const refresh = async () => {
    if (!contactId.value) return;
    isError.value = false;
    try {
      const response = await run(signal =>
        ContactsAPI.getCommercialContext(contactId.value, {
          conversationId: conversationId.value,
          dealId: requestedDealId.value,
          signal,
        })
      );
      if (!response) return;
      context.value = camelcaseKeys(response.data.payload, { deep: true });
      if (requestedDealId.value !== context.value.activeDealId) {
        requestedDealId.value = null;
      }
    } catch {
      context.value = null;
      isError.value = true;
    }
  };

  const selectDeal = id => {
    requestedDealId.value = id;
    return refresh();
  };

  const { start: refreshAfterEvent, stop: cancelRefresh } = useTimeoutFn(
    refresh,
    REFRESH_DELAY,
    { immediate: false }
  );
  const onCommercialUpdated = ({
    account_id: changedAccountId,
    contact_id: changedContactId,
    deal_id: dealId,
  }) => {
    if (String(changedAccountId) !== String(accountId.value)) return;
    if (
      String(changedContactId) === String(contactId.value) ||
      context.value?.deals.some(deal => deal.id === dealId)
    ) {
      refreshAfterEvent();
    }
  };

  emitter.on(BUS_EVENTS.COMMERCIAL_UPDATED, onCommercialUpdated);
  emitter.on(BUS_EVENTS.WEBSOCKET_RECONNECT, refreshAfterEvent);
  onScopeDispose(() => {
    emitter.off(BUS_EVENTS.COMMERCIAL_UPDATED, onCommercialUpdated);
    emitter.off(BUS_EVENTS.WEBSOCKET_RECONNECT, refreshAfterEvent);
    cancelRefresh();
  });

  watch(
    [accountId, contactId, conversationId],
    () => {
      abort();
      requestedDealId.value = null;
      context.value = null;
      isError.value = false;
      refresh();
    },
    { immediate: true, flush: 'sync' }
  );

  return {
    context,
    active,
    isError,
    isPending,
    isSelecting,
    refresh,
    selectDeal,
  };
}
