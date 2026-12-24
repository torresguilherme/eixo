import { flushPromises, mount } from '@vue/test-utils';
import OutreachAPI from 'dashboard/api/outreach';
import WhatsappConnectionPage from '../WhatsappConnectionPage.vue';

vi.mock('dashboard/api/outreach');
vi.mock('vue-i18n', async importOriginal => ({
  ...(await importOriginal()),
  useI18n: () => ({ t: key => key, locale: { value: 'pt_BR' } }),
}));

const overview = {
  connection: {
    kind: 'official',
    state: 'not_reported',
    consecutive_failures: 3,
    last_failure_kind: 'credential',
  },
  policy: { paused_at: null },
  today: {
    attempted: 9,
    sent: 7,
    delivered: 5,
    failed: 2,
    held: 1,
    received: 12,
    replies: 6,
    proactive: 3,
    new_contacts: 1,
    pending: 0,
  },
};

const render = async data => {
  OutreachAPI.getPolicy.mockResolvedValue({ data });
  const wrapper = mount(WhatsappConnectionPage, {
    props: { inbox: { id: 1 } },
    global: { stubs: { SendingControls: true, ConnectionKind: true } },
  });
  await flushPromises();
  return wrapper;
};

const factsOf = wrapper =>
  Object.fromEntries(
    wrapper
      .findAll('dl > div')
      .map(item => [item.find('dt').text(), item.find('dd').text()])
  );

describe('WhatsappConnectionPage', () => {
  it('tells attempts, accepted, delivered, failed and held apart', async () => {
    const facts = factsOf(await render(overview));

    expect(facts).toMatchObject({
      'WHATSAPP_CONNECTION.TODAY.ATTEMPTED': '9',
      'WHATSAPP_CONNECTION.TODAY.SENT': '7',
      'WHATSAPP_CONNECTION.TODAY.DELIVERED': '5',
      'WHATSAPP_CONNECTION.TODAY.FAILED': '2',
      'WHATSAPP_CONNECTION.TODAY.HELD': '1',
      'WHATSAPP_CONNECTION.TODAY.RECEIVED': '12',
      'WHATSAPP_CONNECTION.TODAY.NEW_CONTACTS': '1',
    });
  });

  it('says why the last sends failed', async () => {
    const facts = factsOf(await render(overview));

    expect(facts['WHATSAPP_CONNECTION.CONSECUTIVE_FAILURES']).toBe(
      '3 (WHATSAPP_CONNECTION.FAILURE_KIND.CREDENTIAL)'
    );
  });
});
