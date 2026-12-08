import { reactive } from 'vue';
import { mount, flushPromises } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import NicheSettingsCard from '../NicheSettingsCard.vue';

withFullI18n();

const storeState = reactive({
  records: [],
  currentNiche: null,
  uiFlags: { applying: false },
});

const ensureLoaded = vi.fn();
const apply = vi.fn();

vi.mock('dashboard/stores/crm/niches', () => ({
  useCrmNichesStore: () => ({
    get getNiches() {
      return storeState.records;
    },
    get getCurrentNicheRecord() {
      return (
        storeState.records.find(
          niche => niche.key === storeState.currentNiche
        ) || null
      );
    },
    get getUIFlags() {
      return storeState.uiFlags;
    },
    get currentNiche() {
      return storeState.currentNiche;
    },
    ensureLoaded,
    apply,
  }),
}));

const SelectStub = {
  props: ['options', 'modelValue'],
  emits: ['update:modelValue'],
  template: `<select
    :value="modelValue"
    @change="$emit('update:modelValue', $event.target.value)"
  >
    <option v-for="option in options" :key="option.value" :value="option.value">
      {{ option.label }}
    </option>
  </select>`,
};

const ButtonStub = {
  props: ['label', 'disabled'],
  emits: ['click'],
  template: `<button :disabled="disabled" @click="$emit('click')">
    {{ label }}
  </button>`,
};

const mountCard = () =>
  mount(NicheSettingsCard, {
    global: { stubs: { Select: SelectStub, Button: ButtonStub } },
  });

describe('NicheSettingsCard', () => {
  beforeEach(() => {
    storeState.records = [];
    storeState.currentNiche = null;
    storeState.uiFlags = { applying: false };
    ensureLoaded.mockReset();
    apply.mockReset();
    ensureLoaded.mockResolvedValue();
    apply.mockResolvedValue({ key: 'ecommerce' });
  });

  it('shows the current niche and the features it recommends', async () => {
    storeState.records = [
      {
        key: 'healthcare',
        label: 'Healthcare',
        highlight: 'Focus on care.',
        recommended_features: ['sla', 'help_center'],
      },
    ];
    storeState.currentNiche = 'healthcare';

    const wrapper = mountCard();
    await flushPromises();

    expect(wrapper.text()).toContain('Healthcare');
    expect(wrapper.text()).toContain('SLA');
    expect(wrapper.text()).toContain('Help center');
  });

  it('falls back to the raw key for an unknown feature label', async () => {
    storeState.records = [
      {
        key: 'other',
        label: 'Other',
        recommended_features: ['mystery_feature'],
      },
    ];
    storeState.currentNiche = 'other';

    const wrapper = mountCard();
    await flushPromises();

    expect(wrapper.text()).toContain('mystery_feature');
  });

  it('only applies after the selection changes', async () => {
    storeState.records = [
      { key: 'healthcare', label: 'Healthcare' },
      { key: 'ecommerce', label: 'E-commerce' },
    ];
    storeState.currentNiche = 'healthcare';

    const wrapper = mountCard();
    await flushPromises();

    const button = wrapper.find('button');
    expect(button.attributes('disabled')).toBeDefined();

    await wrapper.find('select').setValue('ecommerce');
    expect(wrapper.find('button').attributes('disabled')).toBeUndefined();

    await wrapper.find('button').trigger('click');
    expect(apply).toHaveBeenCalledWith('ecommerce');
  });

  it('hides the section when the niche catalog is unavailable', async () => {
    ensureLoaded.mockRejectedValue(new Error('no enterprise'));

    const wrapper = mountCard();
    await flushPromises();

    expect(wrapper.find('section').isVisible()).toBe(false);
  });
});
