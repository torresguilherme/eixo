import { mount } from '@vue/test-utils';
import KnowledgeStatus from '../KnowledgeStatus.vue';

const IconStub = {
  props: ['icon'],
  template: '<i :data-icon="icon" />',
};

vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: (key, params) => (params ? `${key}:${JSON.stringify(params)}` : key),
  }),
}));

const mountStatus = props =>
  mount(KnowledgeStatus, {
    props,
    global: { stubs: { Icon: IconStub } },
  });

describe('KnowledgeStatus', () => {
  it.each([
    ['available', 'AVAILABLE'],
    ['waiting', 'WAITING'],
    ['processing', 'PROCESSING'],
    ['failed', 'FAILED'],
    ['expired', 'EXPIRED'],
    ['disabled', 'DISABLED'],
    ['discarded', 'DISCARDED'],
  ])('shows the %s state', (status, label) => {
    const wrapper = mountStatus({ status });

    expect(wrapper.text()).toContain(
      `AI_AGENT.CENTRAL.KNOWLEDGE.STATES.${label}`
    );
  });

  it('shows a conflict even when the source itself is available', () => {
    const wrapper = mountStatus({ status: 'available', conflicts: 2 });

    expect(wrapper.text()).toContain(
      'AI_AGENT.CENTRAL.KNOWLEDGE.STATES.CONFLICT'
    );
  });

  it('explains a known failure code in the title', () => {
    const wrapper = mountStatus({
      status: 'failed',
      failureReason: 'scanned_pdf',
    });

    expect(wrapper.attributes('title')).toBe(
      'AI_AGENT.KNOWLEDGE.FAILURE.SCANNED_PDF'
    );
  });

  it('does not invent an explanation for an unknown code', () => {
    const wrapper = mountStatus({ status: 'failed', failureReason: 'other' });

    expect(wrapper.attributes('title')).toBeUndefined();
  });
});
