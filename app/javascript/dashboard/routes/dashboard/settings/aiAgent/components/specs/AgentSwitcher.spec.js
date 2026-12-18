import { mount } from '@vue/test-utils';
import AgentSwitcher from '../AgentSwitcher.vue';

vi.mock('vue-i18n', () => ({
  useI18n: () => ({ t: key => key }),
}));

const IconStub = {
  props: ['icon'],
  template: '<i :data-icon="icon" />',
};

const inboxes = [
  { id: 4, name: 'Zap', channel_type: 'Channel::Whatsapp' },
  { id: 5, name: 'Site', channel_type: 'Channel::WebWidget' },
];

const mountSwitcher = (agents, selectedId = null) =>
  mount(AgentSwitcher, {
    props: { agents, inboxes, selectedId },
    global: { stubs: { Icon: IconStub } },
  });

describe('AgentSwitcher', () => {
  it('lists only agents whose inbox still exists', () => {
    const wrapper = mountSwitcher([
      { id: 1, inboxId: 4, name: 'Lia', enabled: true },
      { id: 2, inboxId: 99, name: 'Órfão', enabled: false },
    ]);

    const buttons = wrapper.findAll('[role="tab"]');
    expect(buttons).toHaveLength(1);
    expect(buttons[0].text()).toContain('Lia');
  });

  it('marks the selected agent and emits the id when another is picked', async () => {
    const wrapper = mountSwitcher(
      [
        { id: 1, inboxId: 4, name: 'Lia', enabled: true },
        { id: 2, inboxId: 5, name: 'Bia', enabled: false },
      ],
      2
    );

    const tabs = wrapper.findAll('[role="tab"]');
    expect(tabs[1].attributes('aria-selected')).toBe('true');

    await tabs[0].trigger('click');
    expect(wrapper.emitted('select')).toEqual([[1]]);
  });

  it('shows the on/off status of each agent', () => {
    const wrapper = mountSwitcher([
      { id: 1, inboxId: 4, name: 'Lia', enabled: true },
      { id: 2, inboxId: 5, name: 'Bia', enabled: false },
    ]);

    const dots = wrapper.findAll('[aria-label]');
    expect(dots.map(dot => dot.attributes('aria-label'))).toEqual([
      'AI_AGENT.CENTRAL.STATUS.ACTIVE',
      'AI_AGENT.CENTRAL.STATUS.PAUSED',
    ]);
  });
});
