import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import { DEFAULT_DEAL_CURRENCY } from 'dashboard/helper/crm/constants';
import DealForm from '../DealForm.vue';

withFullI18n();

vi.mock('dashboard/composables/store', () => ({
  useMapGetter: () => ({ value: { id: 7, name: 'Paula' } }),
}));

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

  it('shows the required-name error only after a save was tried', async () => {
    const wrapper = mountForm();
    const message = 'Deal name is required';

    expect(wrapper.text()).not.toContain(message);
    await wrapper.find('form').trigger('submit');

    expect(wrapper.text()).toContain(message);
  });

  it('waits for a contact being created before saving', async () => {
    const wrapper = mountForm();
    const contactPicker = wrapper.findComponent({ name: 'RelationSelect' });

    await wrapper.find('input').setValue('New deal');
    contactPicker.vm.$emit('pending', true);
    await wrapper.find('form').trigger('submit');
    expect(wrapper.emitted('submit')).toBeUndefined();

    contactPicker.vm.$emit('pending', false);
    await wrapper.find('form').trigger('submit');
    expect(wrapper.emitted('submit')).toHaveLength(1);
  });

  it('makes the creator the owner of a new deal', async () => {
    const wrapper = mountForm();

    await wrapper.find('input').setValue('New deal');
    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')[0][0].assigneeId).toBe(7);
  });

  it('keeps the current owner when editing', async () => {
    const deal = {
      id: 9,
      name: 'Existing',
      pipelineId: 1,
      pipelineStageId: 2,
      assigneeId: '',
    };
    const wrapper = mountForm({ deal });

    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')[0][0].assigneeId).toBe('');
  });

  it('defaults the currency to the account default for a new deal', async () => {
    const wrapper = mountForm();

    await wrapper.find('input').setValue('New deal');
    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.currency).toBe(DEFAULT_DEAL_CURRENCY);
  });

  it('starts a new deal in the first stage of the pipeline when no stage is given', async () => {
    const wrapper = mountForm({ defaultStageId: '' });

    await wrapper.find('input').setValue('New deal');
    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.pipelineId).toBe(1);
    expect(payload.pipelineStageId).toBe(2);
  });

  it('falls back to the default pipeline when none is given', async () => {
    const wrapper = mountForm({ defaultPipelineId: '', defaultStageId: '' });

    await wrapper.find('input').setValue('New deal');
    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.pipelineStageId).toBe(2);
  });

  it('fills the pipeline once pipelines load after the form opened', async () => {
    const wrapper = mountForm({
      pipelines: [],
      defaultPipelineId: '',
      defaultStageId: '',
    });
    await wrapper.setProps({ pipelines });

    await wrapper.find('input').setValue('New deal');
    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.pipelineId).toBe(1);
    expect(payload.pipelineStageId).toBe(2);
  });

  it('does not submit without a stage', async () => {
    const wrapper = mountForm({
      pipelines: [{ id: 1, name: 'Empty', pipelineStages: [] }],
      defaultStageId: '',
    });

    await wrapper.find('input').setValue('New deal');
    await wrapper.find('form').trigger('submit');

    expect(wrapper.emitted('submit')).toBeUndefined();
  });

  it('applies new defaults when the dialog reopens for another stage', async () => {
    const twoStages = [
      {
        id: 1,
        name: 'Sales',
        pipelineStages: [
          { id: 2, name: 'Qualify' },
          { id: 3, name: 'Proposal' },
        ],
      },
    ];
    const wrapper = mountForm({ pipelines: twoStages });
    await wrapper.setProps({ defaultStageId: 3 });

    await wrapper.find('input').setValue('New deal');
    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.pipelineStageId).toBe(3);
  });

  it('keeps a legacy currency already set on the deal so editing does not change it', async () => {
    const deal = {
      id: 9,
      name: 'Existing',
      currency: 'XTS',
      pipelineId: 1,
      pipelineStageId: 2,
    };
    const wrapper = mountForm({ deal });

    await wrapper.find('form').trigger('submit');

    const [payload] = wrapper.emitted('submit')[0];
    expect(payload.currency).toBe('XTS');
  });
});
