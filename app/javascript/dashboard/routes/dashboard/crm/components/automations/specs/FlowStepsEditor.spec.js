import { defineComponent } from 'vue';
import { mount } from '@vue/test-utils';
import FlowStepsEditor from '../FlowStepsEditor.vue';

// The draggable list and the action input are heavy third-party/tree components; the
// editor's own behaviour is the add/remove/move bookkeeping, so they are stubbed.
const ElStub = {
  name: 'Draggable',
  props: ['modelValue'],
  template:
    '<div><slot name="item" v-for="(s, i) in modelValue" :element="s" :index="i" /></div>',
};

const RowStub = defineComponent({
  name: 'FlowStepRow',
  template: '<div class="step-row" />',
});

const mountEditor = steps => {
  const wrapper = mount(FlowStepsEditor, {
    props: {
      modelValue: steps,
      actionTypes: [],
      actionDropdownValues: () => [],
      'onUpdate:modelValue': value => wrapper.setProps({ modelValue: value }),
    },
    global: { stubs: { Draggable: ElStub, FlowStepRow: RowStub } },
  });
  return wrapper;
};

describe('FlowStepsEditor', () => {
  it('adds a message step', async () => {
    const wrapper = mountEditor([]);
    await wrapper.findAll('button')[0].trigger('click');
    expect(wrapper.props('modelValue')[0].kind).toBe('message');
  });

  it('adds an ask step', async () => {
    const wrapper = mountEditor([]);
    await wrapper.findAll('button')[1].trigger('click');
    expect(wrapper.props('modelValue')[0].kind).toBe('ask');
  });

  it('adds a survey step', async () => {
    const wrapper = mountEditor([]);
    await wrapper.findAll('button')[2].trigger('click');
    const [step] = wrapper.props('modelValue');
    expect(step.kind).toBe('survey');
    expect(step.payload).toEqual({});
  });

  it('adds an action step', async () => {
    const wrapper = mountEditor([]);
    await wrapper.findAll('button')[3].trigger('click');
    expect(wrapper.props('modelValue')).toHaveLength(1);
    expect(wrapper.props('modelValue')[0].kind).toBe('action');
  });

  it('adds a wait step', async () => {
    const wrapper = mountEditor([]);
    await wrapper.findAll('button')[4].trigger('click');
    expect(wrapper.props('modelValue')[0].kind).toBe('wait');
  });

  it('adds an if step', async () => {
    const wrapper = mountEditor([]);
    await wrapper.findAll('button')[5].trigger('click');
    const [step] = wrapper.props('modelValue');
    expect(step.kind).toBe('if');
    expect(step.payload.conditions).toHaveLength(1);
    expect(step.payload.then).toEqual([]);
  });

  it('only offers the configured add options, so a branch cannot add an if', async () => {
    const branchOptions = [
      {
        key: 'action',
        icon: 'i-lucide-plus',
        color: 'blue',
        build: () => ({ stepKey: 'x', kind: 'action', payload: {} }),
      },
      {
        key: 'wait',
        icon: 'i-lucide-timer',
        color: 'slate',
        build: () => ({ stepKey: 'y', kind: 'wait', payload: { minutes: 10 } }),
      },
    ];
    const wrapper = mount(FlowStepsEditor, {
      props: {
        modelValue: [],
        actionTypes: [],
        actionDropdownValues: () => [],
        addOptions: branchOptions,
        'onUpdate:modelValue': value => wrapper.setProps({ modelValue: value }),
      },
      global: { stubs: { Draggable: ElStub, FlowStepRow: RowStub } },
    });

    const buttons = wrapper.findAll('button');
    expect(buttons).toHaveLength(2);
    await buttons[0].trigger('click');
    expect(wrapper.props('modelValue')[0].kind).toBe('action');
  });

  it('moves a step up', async () => {
    const steps = [
      { stepKey: 'a', kind: 'action', payload: { action_name: 'x' } },
      { stepKey: 'b', kind: 'wait', payload: { minutes: 10 } },
    ];
    const wrapper = mountEditor(steps);
    const rows = wrapper.findAllComponents(RowStub);
    rows[1].vm.$emit('moveUp');
    await wrapper.vm.$nextTick();
    expect(wrapper.props('modelValue').map(s => s.stepKey)).toEqual(['b', 'a']);
  });

  it('does not move the first step beyond the top', async () => {
    const steps = [
      { stepKey: 'a', kind: 'action', payload: { action_name: 'x' } },
    ];
    const wrapper = mountEditor(steps);
    wrapper.findAllComponents(RowStub)[0].vm.$emit('moveUp');
    await wrapper.vm.$nextTick();
    expect(wrapper.props('modelValue').map(s => s.stepKey)).toEqual(['a']);
  });

  it('moves a step down', async () => {
    const steps = [
      { stepKey: 'a', kind: 'action', payload: { action_name: 'x' } },
      { stepKey: 'b', kind: 'wait', payload: { minutes: 10 } },
    ];
    const wrapper = mountEditor(steps);
    wrapper.findAllComponents(RowStub)[0].vm.$emit('moveDown');
    await wrapper.vm.$nextTick();
    expect(wrapper.props('modelValue').map(s => s.stepKey)).toEqual(['b', 'a']);
  });

  it('removes a step', async () => {
    const steps = [
      { stepKey: 'a', kind: 'action', payload: { action_name: 'x' } },
      { stepKey: 'b', kind: 'wait', payload: { minutes: 10 } },
    ];
    const wrapper = mountEditor(steps);
    wrapper.findAllComponents(RowStub)[0].vm.$emit('remove');
    await wrapper.vm.$nextTick();
    expect(wrapper.props('modelValue').map(s => s.stepKey)).toEqual(['b']);
  });
});
