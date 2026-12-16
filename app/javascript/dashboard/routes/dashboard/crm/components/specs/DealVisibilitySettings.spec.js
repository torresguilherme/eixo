import { mount, flushPromises } from '@vue/test-utils';
import { ref } from 'vue';
import DealVisibilitySettings from '../settings/DealVisibilitySettings.vue';

const currentAccount = ref({ settings: {} });
const updateAccount = vi.fn();

vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({ currentAccount, updateAccount }),
}));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

describe('DealVisibilitySettings', () => {
  beforeEach(() => {
    currentAccount.value = { settings: {} };
    updateAccount.mockReset().mockResolvedValue();
  });

  it('marks "everybody sees everything" when nothing was chosen', () => {
    const [all, own] = mount(DealVisibilitySettings).findAll('[role="radio"]');
    expect(all.attributes('aria-checked')).toBe('true');
    expect(own.attributes('aria-checked')).toBe('false');
  });

  it('saves "each agent sees their own" on the account', async () => {
    const wrapper = mount(DealVisibilitySettings);
    await wrapper.findAll('[role="radio"]')[1].trigger('click');
    await flushPromises();
    expect(updateAccount).toHaveBeenCalledWith(
      { crm_deals_visibility: 'own' },
      { silent: true }
    );
  });

  it('does nothing when the current option is clicked again', async () => {
    currentAccount.value = { settings: { crm_deals_visibility: 'own' } };
    const wrapper = mount(DealVisibilitySettings);
    await wrapper.findAll('[role="radio"]')[1].trigger('click');
    expect(updateAccount).not.toHaveBeenCalled();
  });
});
