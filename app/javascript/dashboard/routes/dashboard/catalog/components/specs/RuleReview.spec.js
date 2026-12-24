import { flushPromises, mount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { withFullI18n } from 'test-i18n';
import CommercialRulesAPI from 'dashboard/api/catalog/commercialRules';
import RuleReview from '../RuleReview.vue';

vi.mock('dashboard/api/catalog/commercialRules', () => ({
  default: {
    show: vi.fn(),
    confirm: vi.fn(),
    reject: vi.fn(),
    create: vi.fn(),
    update: vi.fn(),
  },
}));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
withFullI18n();

const suggestion = {
  id: 7,
  status: 'suggested',
  kind: 'fee',
  name: 'Enrolment',
  lockVersion: 3,
  sentence: 'Enrolment: R$ 90.00, always charged.',
  terms: { amount: '90.00', per: 'order', required: true },
  source: { type: 'document', title: 'Prices.pdf', page: 2, text: 'Fee of 90' },
};
const show = async (props = {}) => {
  const wrapper = mount(RuleReview, {
    props: { rule: suggestion, canEdit: true, ...props },
  });
  await flushPromises();
  return wrapper;
};
const button = (wrapper, label) =>
  wrapper.findAll('button').find(item => item.text() === label);

describe('RuleReview', () => {
  beforeEach(() => {
    setActivePinia(createPinia());
    vi.clearAllMocks();
    CommercialRulesAPI.show.mockRejectedValue(new Error('offline'));
  });

  it('shows the original text beside what was understood of it', async () => {
    const text = (await show()).text();
    expect(text).toContain('Fee of 90');
    expect(text).toContain('Prices.pdf, page 2');
    expect(text).toContain('Enrolment: R$ 90.00, always charged.');
  });

  it('confirms the version that was on the screen', async () => {
    CommercialRulesAPI.confirm.mockResolvedValue({
      data: { payload: { ...suggestion, status: 'confirmed' } },
    });
    const wrapper = await show();
    await button(wrapper, 'It is right, confirm').trigger('click');
    await flushPromises();
    expect(CommercialRulesAPI.confirm).toHaveBeenCalledWith(7, 3);
    expect(wrapper.emitted('done')[0][0].status).toBe('suggested');
  });

  it('says why when someone else changed it first', async () => {
    CommercialRulesAPI.confirm.mockRejectedValue({
      response: { status: 409, data: { message: 'Someone changed it.' } },
    });
    const wrapper = await show();
    await button(wrapper, 'It is right, confirm').trigger('click');
    await flushPromises();
    expect(wrapper.find('[role="alert"]').text()).toBe('Someone changed it.');
    expect(wrapper.emitted('done')).toBeUndefined();
  });

  it('never shows a technical error', async () => {
    CommercialRulesAPI.confirm.mockRejectedValue(new Error('Network Error'));
    const wrapper = await show();
    await button(wrapper, 'It is right, confirm').trigger('click');
    await flushPromises();
    expect(wrapper.text()).toContain('Could not save. Try again.');
    expect(wrapper.text()).not.toContain('Network Error');
  });

  it('asks why a suggestion is not used', async () => {
    CommercialRulesAPI.reject.mockResolvedValue({
      data: { payload: { ...suggestion, status: 'rejected' } },
    });
    const wrapper = await show();
    await button(wrapper, 'Do not use').trigger('click');
    await button(wrapper, 'The text is out of date').trigger('click');
    expect(CommercialRulesAPI.reject).toHaveBeenCalledWith(7, 3, 'outdated');
  });

  it('opens the form when something is missing, and offers no confirmation', async () => {
    const wrapper = await show({ rule: { ...suggestion, sentence: null } });
    expect(wrapper.find('form').exists()).toBe(true);
    expect(button(wrapper, 'It is right, confirm')).toBeUndefined();
  });

  it('turns down a wrong reading without asking to complete it', async () => {
    CommercialRulesAPI.reject.mockResolvedValue({
      data: { payload: { ...suggestion, status: 'rejected' } },
    });
    const wrapper = await show({ rule: { ...suggestion, sentence: null } });
    await button(wrapper, 'Do not use').trigger('click');
    await button(wrapper, 'It is not a charging condition').trigger('click');
    expect(CommercialRulesAPI.reject).toHaveBeenCalledWith(7, 3, 'not_a_rule');
  });

  it('lets who cannot edit only read', async () => {
    const wrapper = await show({ canEdit: false });
    expect(wrapper.findAll('button')).toHaveLength(0);
  });
});
