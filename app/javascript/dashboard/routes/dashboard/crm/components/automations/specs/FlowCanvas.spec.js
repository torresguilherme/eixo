import { mount } from '@vue/test-utils';
import FlowCanvas from '../FlowCanvas.vue';
import { defaultAddStepOptions } from 'dashboard/helper/crm/automationFlowPayload';

const message = (stepKey, extra = {}) => ({
  stepKey,
  kind: 'message',
  label: '',
  positionX: 80,
  positionY: 140,
  payload: { content: `Mensagem ${stepKey}`, content_type: 'text' },
  ...extra,
});

const mountCanvas = (steps = [], props = {}) => {
  const wrapper = mount(FlowCanvas, {
    attachTo: document.body,
    props: {
      modelValue: steps,
      selected: null,
      actionTypes: [],
      addOptions: defaultAddStepOptions,
      triggerLabel: 'Negociação criada',
      'onUpdate:modelValue': value => wrapper.setProps({ modelValue: value }),
      'onUpdate:selected': value => wrapper.setProps({ selected: value }),
      ...props,
    },
  });
  return wrapper;
};

const pointer = (type, x, y) =>
  new PointerEvent(type, { clientX: x, clientY: y, button: 0, bubbles: true });

const addFromPalette = async (wrapper, key) => {
  const toggle = wrapper
    .findAll('button')
    .find(button => button.text().includes('ADD_STEP'));
  await toggle.trigger('click');
  const option = wrapper
    .findAll('[role="menuitem"]')
    .find(button => button.text().includes(`ADD_${key.toUpperCase()}`));
  await option.trigger('click');
};

describe('FlowCanvas', () => {
  it('adds a step from the palette, appends it and selects it', async () => {
    const wrapper = mountCanvas([message('a')]);
    await addFromPalette(wrapper, 'wait');

    const steps = wrapper.props('modelValue');
    expect(steps.map(step => step.kind)).toEqual(['message', 'wait']);
    expect(wrapper.props('selected')).toBe(steps[1].stepKey);
    expect(steps[1].positionY).toBeGreaterThan(steps[0].positionY);
    wrapper.unmount();
  });

  it('adds after the selected step instead of at the end', async () => {
    const wrapper = mountCanvas(
      [message('a'), message('b', { positionY: 300 })],
      {
        selected: 'a',
      }
    );
    await addFromPalette(wrapper, 'end');

    expect(wrapper.props('modelValue').map(step => step.kind)).toEqual([
      'message',
      'end',
      'message',
    ]);
    wrapper.unmount();
  });

  it('moves a block when it is dragged, without changing the order', async () => {
    const steps = [message('a'), message('b', { positionY: 300 })];
    const wrapper = mountCanvas(steps);
    const node = wrapper.findAll('[data-flow-node]')[1];

    node.element.dispatchEvent(pointer('pointerdown', 100, 300));
    window.dispatchEvent(pointer('pointermove', 100, 50));
    window.dispatchEvent(pointer('pointerup', 100, 50));
    await wrapper.vm.$nextTick();

    const result = wrapper.props('modelValue');
    expect(result.map(step => step.stepKey)).toEqual(['a', 'b']);
    expect(result[1].positionY).toBe(50);
    expect(wrapper.props('selected')).toBe('b');
    wrapper.unmount();
  });

  it('treats a click without movement as a selection, not a move', async () => {
    const wrapper = mountCanvas([message('a')]);
    const node = wrapper.find('[data-flow-node]');
    node.element.dispatchEvent(pointer('pointerdown', 100, 150));
    window.dispatchEvent(pointer('pointerup', 100, 150));
    await wrapper.vm.$nextTick();

    expect(wrapper.props('modelValue')[0].positionY).toBe(140);
    expect(wrapper.props('selected')).toBe('a');
    wrapper.unmount();
  });

  it('moves a focused block with the arrow keys', async () => {
    const wrapper = mountCanvas([message('a')]);
    await wrapper
      .find('[data-flow-node]')
      .trigger('keydown', { key: 'ArrowRight' });
    expect(wrapper.props('modelValue')[0].positionX).toBe(90);
    wrapper.unmount();
  });

  it('does not offer a connection handle on an end or a jump', () => {
    const wrapper = mountCanvas([
      message('a'),
      message('e', { kind: 'end', payload: {}, positionY: 300 }),
    ]);
    const handles = wrapper.findAll('[data-flow-handle]');
    expect(handles).toHaveLength(1);
    wrapper.unmount();
  });

  it('draws the trigger with its event', () => {
    const wrapper = mountCanvas([message('a')]);
    expect(wrapper.text()).toContain('Negociação criada');
    wrapper.unmount();
  });
});
