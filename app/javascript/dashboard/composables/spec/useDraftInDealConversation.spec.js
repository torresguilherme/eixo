import { useDraftInDealConversation } from '../useDraftInDealConversation';
import CrmDealConversationsAPI from 'dashboard/api/crm/dealConversations';

const dispatch = vi.fn();
const drafts = {};
const push = vi.fn();

vi.mock('vuex', () => ({
  useStore: () => ({
    dispatch,
    getters: { 'draftMessages/get': key => drafts[key] },
  }),
}));
vi.mock('vue-router', () => ({ useRouter: () => ({ push }) }));
vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({
    accountId: { value: 1 },
    accountScopedRoute: (name, params) => ({ name, params }),
  }),
}));
vi.mock('dashboard/api/crm/dealConversations', () => ({
  default: { get: vi.fn() },
}));

describe('useDraftInDealConversation', () => {
  beforeEach(() => {
    dispatch.mockReset();
    push.mockReset();
    Object.keys(drafts).forEach(key => delete drafts[key]);
  });

  it('drafts in the latest conversation and opens it, without sending', async () => {
    CrmDealConversationsAPI.get.mockResolvedValue({
      data: {
        payload: [
          { conversation_id: 39, conversation_display_id: 3, created_at: 10 },
          { conversation_id: 84, conversation_display_id: 8, created_at: 20 },
        ],
      },
    });
    drafts['draft-8-REPLY'] = 'Oi Maria';
    const { draftInDealConversation } = useDraftInDealConversation();

    const opened = await draftInDealConversation(5, 'Link: /p/abc');

    expect(opened).toBe(true);
    expect(dispatch).toHaveBeenCalledWith('draftMessages/set', {
      key: 'draft-8-REPLY',
      message: 'Oi Maria\n\nLink: /p/abc',
    });
    expect(push).toHaveBeenCalledWith({
      name: 'inbox_conversation',
      params: { conversation_id: 8 },
    });
    expect(dispatch).not.toHaveBeenCalledWith(
      'createPendingMessageAndSend',
      expect.anything()
    );
  });

  it('says so when the deal has no conversation', async () => {
    CrmDealConversationsAPI.get.mockResolvedValue({ data: { payload: [] } });
    const { draftInDealConversation } = useDraftInDealConversation();

    expect(await draftInDealConversation(5, 'Link')).toBe(false);
    expect(push).not.toHaveBeenCalled();
  });

  it('keeps the linked source conversation even when another link is newer', async () => {
    CrmDealConversationsAPI.get.mockResolvedValue({
      data: {
        payload: [
          { conversation_id: 39, conversation_display_id: 3, created_at: 10 },
          { conversation_id: 84, conversation_display_id: 8, created_at: 20 },
        ],
      },
    });
    const { draftInDealConversation } = useDraftInDealConversation();

    expect(await draftInDealConversation(5, 'Link', '3')).toBe(true);
    expect(dispatch).toHaveBeenCalledWith('draftMessages/set', {
      key: 'draft-3-REPLY',
      message: 'Link',
    });
    expect(await draftInDealConversation(5, 'Link', 4)).toBe(false);
    expect(push).toHaveBeenCalledTimes(1);
  });
});
