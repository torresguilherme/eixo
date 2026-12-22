import { computed, onScopeDispose, shallowRef, watch } from 'vue';
import { useTimeoutFn } from '@vueuse/core';
import camelcaseKeys from 'camelcase-keys';
import ConversationsAPI from 'dashboard/api/conversations';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { BUS_EVENTS } from 'shared/constants/busEvents';
import { emitter } from 'shared/helpers/mitt';

const LINK = /\/(?:p|pix)\/[A-Za-z0-9_-]{16,40}/;
const REFRESH_DELAY = 250;

export function useConversationCommercialRefs(chat, messages) {
  const { accountId, currentAccount, isCloudFeatureEnabled } = useAccount();
  const enabled = computed(() =>
    Boolean(
      currentAccount.value?.id &&
        (isCloudFeatureEnabled(FEATURE_FLAGS.PROPOSALS) ||
          isCloudFeatureEnabled(FEATURE_FLAGS.PIX))
    )
  );
  const conversationId = computed(() => chat.value?.id);
  const linksInView = computed(() =>
    enabled.value
      ? messages.value
          .filter(
            message => !message.private && LINK.test(message.content || '')
          )
          .map(message => message.id)
          .join(',')
      : ''
  );
  const byMessage = shallowRef(new Map());
  const { run, abort } = useAbortableRequest();

  const load = async () => {
    if (!conversationId.value || !linksInView.value) return;
    try {
      const response = await run(signal =>
        ConversationsAPI.getCommercialRefs(conversationId.value, { signal })
      );
      if (!response) return;
      const refs = camelcaseKeys(response.data.payload, { deep: true });
      const groups = new Map();
      refs.forEach(ref => {
        const group = groups.get(ref.messageId) || [];
        group.push(ref);
        groups.set(ref.messageId, group);
      });
      byMessage.value = groups;
    } catch {
      byMessage.value = new Map();
    }
  };
  const { start, stop } = useTimeoutFn(load, REFRESH_DELAY, {
    immediate: false,
  });
  const onCommercialUpdated = data => {
    if (!linksInView.value || Number(data.account_id) !== accountId.value)
      return;
    const contactId = chat.value?.meta?.sender?.id;
    const visibleDeal = Array.from(byMessage.value.values()).some(refs =>
      refs.some(ref => ref.dealId === data.deal_id)
    );
    if (data.contact_id === contactId || visibleDeal) start();
  };
  emitter.on(BUS_EVENTS.COMMERCIAL_UPDATED, onCommercialUpdated);
  emitter.on(BUS_EVENTS.WEBSOCKET_RECONNECT, start);
  onScopeDispose(() => {
    emitter.off(BUS_EVENTS.COMMERCIAL_UPDATED, onCommercialUpdated);
    emitter.off(BUS_EVENTS.WEBSOCKET_RECONNECT, start);
    stop();
  });
  watch(
    [accountId, conversationId, linksInView],
    ([account, id, links], [previousAccount, previousId] = []) => {
      if (account !== previousAccount || id !== previousId || !links) {
        abort();
        stop();
        byMessage.value = new Map();
      }
      if (links) start();
    },
    { immediate: true }
  );

  return byMessage;
}
