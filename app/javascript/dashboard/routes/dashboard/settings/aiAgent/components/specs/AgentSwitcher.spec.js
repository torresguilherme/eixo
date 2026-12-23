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
  it('keeps an agent without a channel listed, so one can be added', () => {
    const wrapper = mountSwitcher([
      { id: 1, inboxId: 4, name: 'Lia' },
      { id: 2, inboxId: null, name: 'Bia' },
    ]);

    expect(wrapper.findAll('[role="tab"]').map(tab => tab.text())).toEqual([
      'Lia',
      'Bia',
    ]);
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

  it('shows whether each agent can answer now, not just whether it is on', () => {
    const wrapper = mountSwitcher([
      { id: 1, inboxId: 4, enabled: true, readiness: { state: 'answering' } },
      {
        id: 2,
        inboxId: 5,
        enabled: true,
        readiness: { state: 'company_paused' },
      },
    ]);

    const dots = wrapper.findAll('[aria-label]');
    expect(dots.map(dot => dot.attributes('aria-label'))).toEqual([
      'AI_AGENT.READINESS.ANSWERING.TITLE',
      'AI_AGENT.READINESS.COMPANY_PAUSED.TITLE',
    ]);
    expect(dots[0].classes()).toContain('bg-n-teal-9');
    expect(dots[1].classes()).not.toContain('bg-n-teal-9');
  });
});
