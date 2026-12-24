import { flushPromises, mount } from '@vue/test-utils';
import { createStore } from 'vuex';
import EvolutionWhatsapp from './EvolutionWhatsapp.vue';

vi.mock('../../../../index', () => ({ default: { replace: vi.fn() } }));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

const mountForm = createEvolutionChannel =>
  mount(EvolutionWhatsapp, {
    global: {
      plugins: [
        createStore({
          modules: {
            inboxes: {
              namespaced: true,
              getters: { getUIFlags: () => ({ isCreating: false }) },
              actions: { createEvolutionChannel },
            },
          },
        }),
      ],
      stubs: { QrcodePairing: true, SafetyGuideDialog: true },
    },
  });

describe('EvolutionWhatsapp', () => {
  it('says the connection is unofficial and asks for a confirmation', async () => {
    const create = vi.fn();
    const wrapper = mountForm(create);
    expect(wrapper.text()).toContain('WHATSAPP_CONNECTION.KIND.UNOFFICIAL');
    expect(wrapper.text()).toContain('WHATSAPP_CONNECTION.RISKS.BLOCK');

    await wrapper.find('input[type="text"]').setValue('Vendas');
    await wrapper.find('form').trigger('submit');
    await flushPromises();

    expect(create).not.toHaveBeenCalled();
    expect(wrapper.text()).toContain('WHATSAPP_CONNECTION.ACKNOWLEDGE_ERROR');
  });

  it('sends the confirmation with the new channel', async () => {
    const create = vi.fn().mockResolvedValue({ inbox_id: 7, qrcode: 'abc' });
    const wrapper = mountForm(create);
    await wrapper.find('input[type="text"]').setValue('Vendas');
    await wrapper.find('[data-testid="risk_acknowledged"]').setValue(true);
    await wrapper.find('form').trigger('submit');
    await flushPromises();

    expect(create.mock.calls[0][1]).toEqual({
      inbox_name: 'Vendas',
      risk_acknowledged: true,
    });
    expect(wrapper.find('form').exists()).toBe(false);
  });
});
