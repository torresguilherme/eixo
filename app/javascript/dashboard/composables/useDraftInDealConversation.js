import { useStore } from 'vuex';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import CrmDealConversationsAPI from 'dashboard/api/crm/dealConversations';
import { REPLY_EDITOR_MODES } from 'dashboard/components/widgets/WootWriter/constants';

// "Send in the conversation" for a proposal or a Pix charge: the message goes
// into the originating conversation if provided, or the deal's latest
// conversation from a module opened on its own.
export const useDraftInDealConversation = () => {
  const store = useStore();
  const router = useRouter();
  const { accountId, accountScopedRoute } = useAccount();

  const linkedConversationId = async (dealId, sourceConversationId) => {
    const { data } = await CrmDealConversationsAPI.get(dealId);
    const links = data?.payload || [];
    if (!links.length) return null;
    if (sourceConversationId != null) {
      return links.find(
        link =>
          String(link.conversation_display_id) === String(sourceConversationId)
      )?.conversation_display_id;
    }
    const latest = links.reduce((newest, link) =>
      (link.created_at || 0) > (newest.created_at || 0) ? link : newest
    );
    return latest.conversation_display_id;
  };

  // Resolves to false when the deal has no conversation to write in.
  const draftInDealConversation = async (
    dealId,
    message,
    sourceConversationId
  ) => {
    if (!dealId || !message) return false;
    const sourceAccountId = accountId.value;
    const conversationId = await linkedConversationId(
      dealId,
      sourceConversationId
    );
    if (!conversationId || accountId.value !== sourceAccountId) return false;

    const key = `draft-${conversationId}-${REPLY_EDITOR_MODES.REPLY}`;
    // Whatever the person had already typed there stays above the new text.
    const current = store.getters['draftMessages/get'](key) || '';
    await store.dispatch('draftMessages/set', {
      key,
      message: current.trim() ? `${current}\n\n${message}` : message,
    });
    await store.dispatch('draftMessages/setReplyEditorMode', {
      mode: REPLY_EDITOR_MODES.REPLY,
    });
    await router.push(
      accountScopedRoute('inbox_conversation', {
        conversation_id: conversationId,
      })
    );
    return true;
  };

  return { draftInDealConversation };
};
