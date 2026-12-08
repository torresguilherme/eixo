import { mount } from '@vue/test-utils';
import FlowCanvas from '../FlowCanvas.vue';
import { defaultAddStepOptions } from 'dashboard/helper/crm/automationFlowPayload';

// The canvas edits the same step list the list editor does, through `v-model`. Adding a step
// from the graph toolbar palette must push it to the model, so the parent's `form.steps`
// grows exactly as it does from the list view.
const mountCanvas = (steps = [], props = {}) => {
  const wrapper = mount(FlowCanvas, {
    props: {
      modelValue: steps,
      actionTypes: [],
      actionDropdownValues: () => [],
      addOptions: defaultAddStepOptions,
      triggerLabel: 'Deal created',
      'onUpdate:modelValue': value => wrapper.setProps({ modelValue: value }),
      ...props,
    },
    global: {
      stubs: {
        // The real node renders its own editor; here we only need its inline "insert next"
        // button to reach the canvas's insert-after handler.
        FlowCanvasNode: {
          props: ['modelValue', 'index'],
          emits: ['insert-after'],
          template:
            '<div><button class="node-insert" @click="$emit(\'insert-after\')" /></div>',
        },
      },
    },
  });
  return wrapper;
};

// Clicks the toolbar "add step" toggle, then the palette option whose visible label matches.
const addFromPalette = async (wrapper, label) => {
  const toggle = wrapper
    .findAll('button')
    .find(button => button.text().includes('ADD_STEP'));
  await toggle.trigger('click');
  await wrapper.vm.$nextTick();
  const option = wrapper
    .findAll('button')
    .find(button => button.text().toUpperCase().includes(label));
  await option.trigger('click');
  await wrapper.vm.$nextTick();
};

describe('FlowCanvas', () => {
  it('adds a message step from the toolbar palette', async () => {
    const wrapper = mountCanvas([]);
    await addFromPalette(wrapper, 'ADD_MESSAGE');

    expect(wrapper.props('modelValue')).toHaveLength(1);
    expect(wrapper.props('modelValue')[0].kind).toBe('message');
  });

  it('adds a survey step from the toolbar palette', async () => {
    const wrapper = mountCanvas([]);
    await addFromPalette(wrapper, 'ADD_SURVEY');

    expect(wrapper.props('modelValue')).toHaveLength(1);
    expect(wrapper.props('modelValue')[0].kind).toBe('survey');
  });

  it('appends to the existing steps rather than replacing them', async () => {
    const wrapper = mountCanvas([
      { stepKey: 'a', kind: 'message', label: '', payload: {} },
    ]);
    await addFromPalette(wrapper, 'ADD_WAIT');

    expect(wrapper.props('modelValue').map(step => step.kind)).toEqual([
      'message',
      'wait',
    ]);
  });

  it('centers a new step instead of leaving it in the corner', async () => {
    const wrapper = mountCanvas([]);
    await addFromPalette(wrapper, 'ADD_MESSAGE');

    const [step] = wrapper.props('modelValue');
    expect(step.positionX).toBeGreaterThan(0);
    expect(step.positionY).toBeGreaterThan(0);
  });

  it('inserts the next step right after the node whose "+" was used', async () => {
    const wrapper = mountCanvas([
      { stepKey: 'a', kind: 'message', label: '', payload: {} },
      { stepKey: 'b', kind: 'message', label: '', payload: {} },
    ]);
    // The first node's inline "+" should place the new step between a and b.
    await wrapper.find('.node-insert').trigger('click');
    await wrapper.vm.$nextTick();
    const option = wrapper
      .findAll('button')
      .find(button => button.text().toUpperCase().includes('ADD_WAIT'));
    await option.trigger('click');
    await wrapper.vm.$nextTick();

    expect(wrapper.props('modelValue').map(step => step.kind)).toEqual([
      'message',
      'wait',
      'message',
    ]);
  });

  it('draws the trigger card with the event label', () => {
    const wrapper = mountCanvas([]);

    expect(wrapper.text()).toContain('Deal created');
  });

  it('lets the starting event be changed from the trigger card', async () => {
    const wrapper = mountCanvas([], {
      eventName: 'deal_created',
      eventOptions: [
        { value: 'deal_created', label: 'Deal created' },
        { value: 'deal_closed', label: 'Deal closed' },
      ],
      'onUpdate:eventName': value =>
        wrapper.setProps({ eventName: value }),
    });

    await wrapper.find('select').setValue('deal_closed');

    expect(wrapper.props('eventName')).toBe('deal_closed');
  });
});
