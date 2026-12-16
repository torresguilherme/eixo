import { mount, flushPromises } from '@vue/test-utils';
import { ref } from 'vue';
import DealAiSummary from '../deal-detail/DealAiSummary.vue';

const dealsApi = vi.hoisted(() => ({ aiSummary: vi.fn() }));
vi.mock('dashboard/api/crm/deals', () => ({ default: dealsApi }));
vi.mock('dashboard/composables/useAdmin', () => ({
  useAdmin: () => ({ isAdmin: ref(true) }),
}));
vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({ accountScopedRoute: name => ({ name }) }),
}));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

const mountCard = () =>
  mount(DealAiSummary, {
    props: { dealId: 5 },
    global: {
      stubs: {
        RouterLink: { template: '<a><slot /></a>' },
        Button: {
          emits: ['click'],
          template: '<button @click="$emit(\'click\')" />',
        },
      },
    },
  });

describe('DealAiSummary', () => {
  beforeEach(() => {
    dealsApi.aiSummary.mockReset();
  });

  it('only calls the AI when asked, then shows summary and next step', async () => {
    dealsApi.aiSummary.mockResolvedValue({
      data: { payload: { summary: 'Quer sexta.', next_step: 'Confirmar' } },
    });
    const wrapper = mountCard();
    expect(dealsApi.aiSummary).not.toHaveBeenCalled();

    await wrapper.find('button').trigger('click');
    await flushPromises();

    expect(dealsApi.aiSummary).toHaveBeenCalledWith(5);
    expect(wrapper.text()).toContain('Quer sexta.');
    expect(wrapper.text()).toContain('Confirmar');
  });

  it('points to the OpenAI integration when the company has no key', async () => {
    dealsApi.aiSummary.mockRejectedValue({
      response: { data: { error: 'missing_api_key' } },
    });
    const wrapper = mountCard();
    await wrapper.find('button').trigger('click');
    await flushPromises();

    expect(wrapper.text()).toContain('CRM.AI_SUMMARY.NO_KEY');
    expect(wrapper.text()).toContain('CRM.AI_SUMMARY.CONNECT');
  });
});
