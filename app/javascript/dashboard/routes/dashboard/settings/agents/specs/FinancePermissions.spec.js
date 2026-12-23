import { mount } from '@vue/test-utils';
import FinancePermissions from '../FinancePermissions.vue';

vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

const VIEW = 0;
const CONFIRM = 2;

const mountWith = modelValue =>
  mount(FinancePermissions, {
    props: { modelValue },
  });
const lastValue = wrapper => wrapper.emitted('update:modelValue').at(-1)[0];

describe('FinancePermissions', () => {
  it('starts with everything off for an agent without permissions', () => {
    const boxes = mountWith([]).findAll('input');
    expect(boxes).toHaveLength(5);
    expect(boxes.some(box => box.element.checked)).toBe(false);
  });

  it('brings the viewing permission along with any other', async () => {
    const wrapper = mountWith([]);
    await wrapper.findAll('input')[CONFIRM].setValue(true);
    expect(lastValue(wrapper)).toEqual(['finance_view', 'finance_confirm']);
  });

  it('takes everything away with the viewing permission', async () => {
    const wrapper = mountWith(['finance_view', 'finance_confirm']);
    await wrapper.findAll('input')[VIEW].setValue(false);
    expect(lastValue(wrapper)).toEqual([]);
  });
});
