import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import DealForm from '../DealForm.vue';

const mockSuggestFields = vi.fn();
const mockFeatureEnabled = vi.fn(() => true);
const mockUIFlags = { suggestingFields: false };

vi.mock('dashboard/composables/useAccount', () => ({
  useAccount: () => ({
    isCloudFeatureEnabled: (...args) => mockFeatureEnabled(...args),
  }),
}));

vi.mock('dashboard/stores/crm/deals', () => ({
  useCrmDealsStore: () => ({
    suggestFields: (...args) => mockSuggestFields(...args),
    getUIFlags: mockUIFlags,
  }),
}));

withFullI18n();

const pipelines = [
  {
    id: 1,
    name: 'Sales',
    pipelineStages: [{ id: 2, name: 'Qualify' }],
  },
];

const mountForm = (props = {}) =>
  mount(DealForm, {
    props: { pipelines, defaultPipelineId: 1, defaultStageId: 2, ...props },
    // RelationSelect loads remote options on mount, which this unit test does
    // not exercise, so it is replaced with a stub.
    global: { stubs: { RelationSelect: true } },
  });

describe('DealForm', () => {
  it('submits a create payload with an undefined id', async () => {
    const wrapper = mountForm();

    await wrapper.find('input').setValue('New deal');
    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.id).toBeUndefined();
    expect(payload.name).toBe('New deal');
  });

  it('submits the deal id when editing so callers update instead of create', async () => {
    const deal = { id: 9, name: 'Existing', pipelineId: 1, pipelineStageId: 2 };
    const wrapper = mountForm({ deal });

    expect(wrapper.find('input').element.value).toBe('Existing');

    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.id).toBe(9);
    expect(payload.name).toBe('Existing');
  });

  it('does not submit while the name is empty', async () => {
    const wrapper = mountForm();

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  describe('AI field suggestions', () => {
    const deal = { id: 9, name: 'Existing', pipelineId: 1, pipelineStageId: 2 };

    beforeEach(() => {
      mockSuggestFields.mockReset();
      mockFeatureEnabled.mockReset();
      mockFeatureEnabled.mockReturnValue(true);
    });

    it('hides the suggest button when the AI features are off', () => {
      mockFeatureEnabled.mockReturnValue(false);
      const wrapper = mountForm({ deal });

      expect(wrapper.text()).not.toContain('Suggest with AI');
    });

    it('hides the suggest button when creating a deal', () => {
      const wrapper = mountForm();

      expect(wrapper.text()).not.toContain('Suggest with AI');
    });

    it('fills the form with the suggestions without saving', async () => {
      mockSuggestFields.mockResolvedValue({
        value: 45000,
        expectedCloseDate: '2026-12-20',
        probability: 60,
        source: 'Referral',
      });
      const wrapper = mountForm({ deal });

      const suggestButton = wrapper
        .findAll('button')
        .find(button => button.text().includes('Suggest with AI'));
      await suggestButton.trigger('click');
      await wrapper.vm.$nextTick();

      expect(mockSuggestFields).toHaveBeenCalledWith(9);
      const values = wrapper.findAll('input').map(input => input.element.value);
      expect(values).toContain('45000');
      expect(values).toContain('60');
      expect(wrapper.find('textarea').element.value).toBe('Referral');
      // Nothing is emitted: applying suggestions does not save the deal.
      expect(wrapper.emitted('submit')).toBeUndefined();
    });

    it('reports applied only when at least one field changed', async () => {
      mockSuggestFields.mockResolvedValue({ probability: 60 });
      const wrapper = mountForm({ deal });

      const suggestButton = wrapper
        .findAll('button')
        .find(button => button.text().includes('Suggest with AI'));
      await suggestButton.trigger('click');
      await wrapper.vm.$nextTick();

      expect(wrapper.text()).toContain('Suggestions applied');
      expect(wrapper.text()).not.toContain('No suggestions found');
    });

    it('reports no suggestions instead of claiming success on an empty response', async () => {
      mockSuggestFields.mockResolvedValue({});
      const wrapper = mountForm({ deal });

      const suggestButton = wrapper
        .findAll('button')
        .find(button => button.text().includes('Suggest with AI'));
      await suggestButton.trigger('click');
      await wrapper.vm.$nextTick();

      expect(wrapper.text()).toContain('No suggestions found');
      expect(wrapper.text()).not.toContain('Suggestions applied');
    });
  });
});
