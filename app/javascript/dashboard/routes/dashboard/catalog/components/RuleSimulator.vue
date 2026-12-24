<script setup>
import { computed, nextTick, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import CommercialRulesAPI from 'dashboard/api/catalog/commercialRules';
import Button from 'dashboard/components-next/button/Button.vue';
import Checkbox from 'dashboard/components-next/checkbox/Checkbox.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import RuleSelect from './RuleSelect.vue';
import QuoteBreakdown from './QuoteBreakdown.vue';
import { PAYMENTS } from 'dashboard/helper/catalog/commercialRules';

// Asks the server for a calculation, with the engine the agent uses. Nothing is saved or charged.
const props = defineProps({
  products: { type: Array, default: () => [] },
  // Starts from this product and counts what is not published yet.
  productId: { type: Number, default: null },
  withUnpublished: { type: Boolean, default: false },
  hasUnpublished: { type: Boolean, default: false },
});

const { t } = useI18n();
const text = (group, key) => t(`CATALOG.RULES.${group}.${key.toUpperCase()}`);

const newItem = (id = '') => ({ product_id: id, quantity: 1, times: '' });
const form = reactive({
  items: [newItem(props.productId || '')],
  city: '',
  date: '',
  payment: '',
  delivery: '',
  installments: '',
  options: [],
  answers: {},
  include_unpublished: props.withUnpublished,
});
const quote = ref(null);
const offered = ref([]);
const questions = ref([]);
const error = ref('');
const busy = ref(false);
const resultRef = ref(null);
let asked = 0;

const productOptions = computed(() =>
  props.products
    .filter(product => product.active)
    .map(({ id, name }) => ({ value: id, label: name }))
);
const optionsOf = (group, keys) => [
  { value: '', label: t('CATALOG.RULES.SIMULATOR.NOT_SAID') },
  ...keys.map(value => ({ value, label: text(group, value) })),
];
const answerOptions = computed(() => [
  { value: '', label: t('CATALOG.RULES.SIMULATOR.NOT_SAID') },
  { value: true, label: t('CHOICE_TOGGLE.YES') },
  { value: false, label: t('CHOICE_TOGGLE.NO') },
]);

const simulate = async () => {
  if (form.items.some(item => !item.product_id)) {
    error.value = t('CATALOG.RULES.SIMULATOR.CHOOSE_PRODUCT');
    return;
  }
  asked += 1;
  const turn = asked;
  busy.value = true;
  error.value = '';
  try {
    const { data } = await CommercialRulesAPI.simulate({
      ...form,
      delivery: form.delivery && form.delivery === 'delivery',
    });
    if (turn !== asked) return;
    quote.value = data;
    // What was offered or asked stays on the form after being answered.
    offered.value = [
      ...offered.value.filter(({ rule_id: id }) => form.options.includes(id)),
      ...data.optional.filter(({ rule_id: id }) => !form.options.includes(id)),
    ];
    questions.value = [
      ...questions.value,
      ...data.missing.filter(
        ({ rule_id: id, label }) =>
          label && !questions.value.some(question => question.rule_id === id)
      ),
    ];
    await nextTick();
    resultRef.value?.scrollIntoView?.({ block: 'nearest' });
  } catch (e) {
    if (turn !== asked) return;
    quote.value = null;
    error.value =
      e.response?.data?.message || t('CATALOG.RULES.SIMULATOR.ERROR');
  } finally {
    if (turn === asked) busy.value = false;
  }
};

const toggleOption = id => {
  form.options = form.options.includes(id)
    ? form.options.filter(option => option !== id)
    : [...form.options, id];
  simulate();
};
const answer = (id, value) => {
  form.answers[id] = value;
  simulate();
};
// An answer on the screen always belongs to what the form says.
watch(
  () => [
    form.items,
    form.city,
    form.date,
    form.payment,
    form.delivery,
    form.installments,
    form.include_unpublished,
  ],
  () => {
    asked += 1;
    busy.value = false;
    quote.value = null;
  },
  { deep: true }
);
</script>

<template>
  <form class="flex flex-col gap-5" novalidate @submit.prevent="simulate">
    <fieldset
      v-for="(item, index) in form.items"
      :key="index"
      class="grid min-w-0 gap-3 p-0 m-0 border-0"
    >
      <legend class="sr-only">
        {{ t('CATALOG.RULES.SIMULATOR.ITEM', { number: index + 1 }) }}
      </legend>
      <div class="flex items-end gap-2">
        <RuleSelect
          v-model="item.product_id"
          :label="t('CATALOG.RULES.SIMULATOR.PRODUCT')"
          :options="productOptions"
          :placeholder="t('CATALOG.RULES.FORM.CHOOSE')"
        />
        <Button
          v-if="form.items.length > 1"
          type="button"
          variant="ghost"
          color="slate"
          icon="i-lucide-trash-2"
          :aria-label="
            t('CATALOG.RULES.SIMULATOR.REMOVE_ITEM', { number: index + 1 })
          "
          @click="form.items.splice(index, 1)"
        />
      </div>
      <div class="grid grid-cols-2 gap-3">
        <Input
          v-model="item.quantity"
          type="number"
          min="0"
          step="any"
          :label="t('CATALOG.RULES.CONDITIONS.QUANTITY')"
        />
        <Input
          v-model="item.times"
          type="number"
          min="0"
          :label="t('CATALOG.RULES.SIMULATOR.TIMES')"
          :placeholder="t('CATALOG.RULES.SIMULATOR.TIMES_PLACEHOLDER')"
        />
      </div>
    </fieldset>
    <Button
      type="button"
      variant="link"
      size="sm"
      class="self-start"
      :label="t('CATALOG.RULES.SIMULATOR.ADD_ITEM')"
      @click="form.items.push(newItem())"
    />

    <div class="grid gap-3 pt-4 border-t sm:grid-cols-2 border-n-weak">
      <RuleSelect
        v-model="form.delivery"
        :label="t('CATALOG.RULES.CONDITIONS.DELIVERY')"
        :options="optionsOf('DELIVERY', ['delivery', 'pickup'])"
      />
      <Input v-model="form.city" :label="t('CATALOG.RULES.CONDITIONS.CITY')" />
      <Input
        v-model="form.date"
        type="date"
        :label="t('CATALOG.RULES.SIMULATOR.DATE')"
      />
      <RuleSelect
        v-model="form.payment"
        :label="t('CATALOG.RULES.CONDITIONS.PAYMENT')"
        :options="optionsOf('PAYMENTS', PAYMENTS)"
      />
      <Input
        v-model="form.installments"
        type="number"
        min="0"
        :label="t('CATALOG.RULES.SIMULATOR.INSTALLMENTS')"
      />
    </div>

    <label
      v-if="hasUnpublished"
      class="flex items-center gap-2 text-sm cursor-pointer text-n-slate-12"
    >
      <Checkbox v-model="form.include_unpublished" />
      {{ t('CATALOG.RULES.SIMULATOR.UNPUBLISHED') }}
    </label>

    <Button
      type="submit"
      color="blue"
      class="self-start"
      :is-loading="busy"
      :label="t('CATALOG.RULES.SIMULATOR.SUBMIT')"
    />

    <div ref="resultRef" role="status" class="grid gap-4">
      <p v-if="error" class="m-0 text-sm text-n-ruby-11">{{ error }}</p>
      <template v-if="quote">
        <div class="grid gap-4 pt-5 border-t border-n-weak">
          <QuoteBreakdown :quote="quote" />
        </div>
        <label
          v-for="fee in offered"
          :key="`fee-${fee.rule_id}`"
          class="flex items-center gap-2 text-sm cursor-pointer text-n-slate-12"
        >
          <Checkbox
            :model-value="form.options.includes(fee.rule_id)"
            @update:model-value="toggleOption(fee.rule_id)"
          />
          {{ t('CATALOG.RULES.SIMULATOR.INCLUDE', { name: fee.name }) }}
        </label>
        <RuleSelect
          v-for="question in questions"
          :key="`question-${question.rule_id}`"
          :label="question.label"
          :model-value="form.answers[question.rule_id] ?? ''"
          :options="answerOptions"
          @update:model-value="answer(question.rule_id, $event)"
        />
        <p class="m-0 text-xs text-n-slate-11">
          {{ t('CATALOG.RULES.SIMULATOR.NOTE') }}
        </p>
      </template>
    </div>
  </form>
</template>
