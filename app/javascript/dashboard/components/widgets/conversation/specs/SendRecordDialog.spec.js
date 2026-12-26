/* eslint-disable vue/one-component-per-file */
import { defineComponent, h } from 'vue';
import { flushPromises, mount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { createStore } from 'vuex';
import { useAlert } from 'dashboard/composables';
import SendRecordDialog from '../SendRecordDialog.vue';
import { useProposalsStore } from 'dashboard/stores/proposals/proposals';
import { usePixChargesStore } from 'dashboard/stores/pix/charges';

vi.mock('dashboard/composables', () => ({
  useAlert: vi.fn(),
}));

vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: (key, params) => (params ? `${key}:${params.link}` : key),
  }),
}));

// Minimal stand-ins for the design-system pieces. SidePanel lets the exposed
// open/close through and renders the dialog slots; Button forwards its label
// and the parent click listener.
const SidePanelStub = defineComponent({
  setup(_, { slots, expose }) {
    expose({ open: vi.fn(), close: vi.fn() });
    return () => h('div', [slots.default?.(), slots.footer?.()]);
  },
});

const ButtonStub = defineComponent({
  inheritAttrs: false,
  template:
    '<button :disabled="$attrs.disabled" @click="$attrs.onClick">{{ $attrs.label }}</button>',
});

const mountDialog = ({ actions = {} } = {}) => {
  const store = createStore({
    actions: {
      sendMessageWithData: vi.fn().mockResolvedValue(),
      ...actions,
    },
  });

  return mount(SendRecordDialog, {
    global: {
      plugins: [store],
      stubs: {
        SidePanel: SidePanelStub,
        Button: ButtonStub,
        Select: true,
        Spinner: true,
      },
    },
  });
};

const proposal = {
  id: 3,
  number: 'ORC-1',
  title: 'Proposta X',
  total: 600,
  currency: 'BRL',
  publicPath: '/p/tok',
};

describe('SendRecordDialog', () => {
  beforeEach(() => {
    setActivePinia(createPinia());
    useAlert.mockClear();
  });

  it('loads only the contact proposals and pre-fills the public link', async () => {
    const wrapper = mountDialog();
    const proposals = useProposalsStore();
    const get = vi.spyOn(proposals, 'get').mockImplementation(async () => {
      proposals.records = [proposal];
      return proposals.records;
    });

    await wrapper.vm.open({
      kind: 'proposal',
      conversationId: 1,
      contactId: 88,
    });
    await flushPromises();

    expect(get).toHaveBeenCalledWith({ contact_id: 88, page: 1 });
    expect(wrapper.find('textarea').element.value).toContain('/p/tok');
  });

  it('shares a Pix charge using its public link', async () => {
    const wrapper = mountDialog();
    const charges = usePixChargesStore();
    const get = vi.spyOn(charges, 'get').mockImplementation(async () => {
      charges.records = [
        {
          id: 2,
          amount: 350,
          description: 'Cobrança teste',
          publicPath: '/pix/tok',
          createdAt: 1700000000,
        },
      ];
      return charges.records;
    });

    await wrapper.vm.open({ kind: 'pix', conversationId: 1, contactId: 88 });
    await flushPromises();

    expect(get).toHaveBeenCalledWith({ contact_id: 88, page: 1 });
    expect(wrapper.find('textarea').element.value).toContain('/pix/tok');
  });

  it('shows the empty state and disables sending without records', async () => {
    const wrapper = mountDialog();
    const proposals = useProposalsStore();
    vi.spyOn(proposals, 'get').mockImplementation(async () => {
      proposals.records = [];
      return proposals.records;
    });

    await wrapper.vm.open({
      kind: 'proposal',
      conversationId: 1,
      contactId: 88,
    });
    await flushPromises();

    expect(wrapper.find('textarea').exists()).toBe(false);
    const send = wrapper
      .findAll('button')
      .find(button => button.text() === 'PROPOSALS.SHARE.SEND');
    expect(send.element.disabled).toBe(true);
  });

  it('sends the edited message through the conversation pipeline', async () => {
    const dispatch = vi.fn().mockResolvedValue();
    const wrapper = mountDialog({
      actions: { sendMessageWithData: dispatch },
    });
    const proposals = useProposalsStore();
    vi.spyOn(proposals, 'get').mockImplementation(async () => {
      proposals.records = [proposal];
      return proposals.records;
    });

    await wrapper.vm.open({
      kind: 'proposal',
      conversationId: 1,
      contactId: 88,
    });
    await flushPromises();

    await wrapper.find('textarea').setValue('Mensagem editada');
    const send = wrapper
      .findAll('button')
      .find(button => button.text() === 'PROPOSALS.SHARE.SEND');
    await send.trigger('click');
    await flushPromises();

    expect(dispatch).toHaveBeenCalledWith(
      expect.anything(),
      expect.objectContaining({
        message: 'Mensagem editada',
        conversationId: 1,
      })
    );
    expect(useAlert).toHaveBeenCalledWith('PROPOSALS.SHARE.SUBMITTED');
  });

  it('surfaces the backend error when sending fails', async () => {
    const dispatch = vi.fn().mockRejectedValue({
      response: { data: { error: 'Falha do servidor' } },
    });
    const wrapper = mountDialog({
      actions: { sendMessageWithData: dispatch },
    });
    const proposals = useProposalsStore();
    vi.spyOn(proposals, 'get').mockImplementation(async () => {
      proposals.records = [proposal];
      return proposals.records;
    });

    await wrapper.vm.open({
      kind: 'proposal',
      conversationId: 1,
      contactId: 88,
    });
    await flushPromises();

    const send = wrapper
      .findAll('button')
      .find(button => button.text() === 'PROPOSALS.SHARE.SEND');
    await send.trigger('click');
    await flushPromises();

    expect(useAlert).toHaveBeenCalledWith('Falha do servidor');
  });
});
