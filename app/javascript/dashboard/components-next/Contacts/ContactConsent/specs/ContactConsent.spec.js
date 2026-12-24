import { flushPromises, mount } from '@vue/test-utils';
import OutreachAPI from 'dashboard/api/outreach';
import ContactConsent from '../ContactConsent.vue';

vi.mock('dashboard/api/outreach', () => ({
  default: { getPreference: vi.fn(), updatePreference: vi.fn() },
}));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

const preference = {
  marketing_status: 'unknown',
  do_not_contact: false,
  history: [],
};

const mountFor = async data => {
  OutreachAPI.getPreference.mockResolvedValue({
    data: { ...preference, ...data },
  });
  const wrapper = mount(ContactConsent, { props: { contactId: 3 } });
  await flushPromises();
  return wrapper;
};

const button = (wrapper, label) =>
  wrapper.findAll('button').find(item => item.text().includes(label));

describe('ContactConsent', () => {
  it('records a consent with where it came from', async () => {
    const wrapper = await mountFor({});
    OutreachAPI.updatePreference.mockResolvedValue({
      data: { ...preference, marketing_status: 'granted' },
    });
    await button(wrapper, 'CONTACT_CONSENT.ACTION.GRANTED').trigger('click');
    await wrapper.find('select').setValue('phone');
    await wrapper.find('form').trigger('submit');
    await flushPromises();

    expect(OutreachAPI.updatePreference).toHaveBeenCalledWith(3, {
      decision: 'granted',
      source: 'phone',
      note: '',
    });
    expect(wrapper.text()).toContain('CONTACT_CONSENT.STATUS.GRANTED');
  });

  it('only offers to leave the list to a contact that is on it', async () => {
    const wrapper = await mountFor({
      do_not_contact: true,
      marketing_status: 'revoked',
    });

    expect(wrapper.text()).toContain('CONTACT_CONSENT.STATUS.BLOCKED');
    expect(button(wrapper, 'ACTION.UNBLOCKED')).toBeDefined();
    expect(button(wrapper, 'ACTION.GRANTED')).toBeUndefined();
  });
});
