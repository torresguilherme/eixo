<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Checkbox from 'dashboard/components-next/checkbox/Checkbox.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import {
  COMPARISONS,
  CONDITIONS,
  NUMERIC,
  PAYMENTS,
  blankCondition,
  dayFromApi,
  dayToApi,
  splitPlaces,
} from 'dashboard/helper/catalog/commercialRules';

const props = defineProps({
  kind: { type: String, required: true },
  errorFor: { type: Function, required: true },
});

const conditions = defineModel({ type: Array, required: true });
const { t } = useI18n();

const text = (group, key) => t(`CATALOG.RULES.${group}.${key.toUpperCase()}`);
const optionsOf = (group, keys) =>
  keys.map(value => ({ value, label: text(group, value) }));

const available = computed(() =>
  optionsOf(
    'CONDITIONS',
    CONDITIONS[props.kind].filter(
      field => !conditions.value.some(condition => condition.field === field)
    )
  )
);
const comparisons = computed(() => optionsOf('COMPARE', COMPARISONS));
const memberships = computed(() => optionsOf('MEMBERSHIP', ['in', 'not_in']));
const deliveries = computed(() =>
  optionsOf('DELIVERY', ['delivery', 'pickup'])
);
const expected = computed(() => [
  { value: true, label: t('CATALOG.RULES.FORM.WHEN_YES') },
  { value: false, label: t('CATALOG.RULES.FORM.WHEN_NO') },
]);
const choices = computed(() => ({
  payment: optionsOf('PAYMENTS', PAYMENTS),
  weekday: [1, 2, 3, 4, 5, 6, 0].map(value => ({
    value,
    label: t(`CATALOG.RULES.WEEKDAYS.${value}`),
  })),
}));

const add = field => {
  if (field) conditions.value = [...conditions.value, blankCondition(field)];
};
const remove = field => {
  conditions.value = conditions.value.filter(
    condition => condition.field !== field
  );
};
const toggle = (condition, value) => {
  condition.values = condition.values.includes(value)
    ? condition.values.filter(item => item !== value)
    : [...condition.values, value];
};
const errorOf = condition => props.errorFor(`conditions.${condition.field}`);
</script>

<template>
  <section class="grid gap-3">
    <div>
      <h4 class="m-0 text-sm font-medium text-n-slate-12">
        {{ t('CATALOG.RULES.FORM.CONDITIONS') }}
      </h4>
      <p class="m-0 mt-1 text-sm text-n-slate-11">
        {{ t('CATALOG.RULES.FORM.CONDITIONS_HELP') }}
      </p>
    </div>

    <fieldset
      v-for="condition in conditions"
      :key="condition.field"
      class="grid min-w-0 gap-3 p-0 pt-3 m-0 border-0 border-t border-solid border-n-weak"
    >
      <legend class="sr-only">{{ text('CONDITIONS', condition.field) }}</legend>
      <div class="flex items-center justify-between gap-2">
        <span class="text-sm text-n-slate-12" aria-hidden="true">
          {{ text('CONDITIONS', condition.field) }}
        </span>
        <Button
          type="button"
          variant="ghost"
          color="slate"
          size="xs"
          icon="i-lucide-trash-2"
          :aria-label="
            t('CATALOG.RULES.FORM.REMOVE', {
              name: text('CONDITIONS', condition.field),
            })
          "
          @click="remove(condition.field)"
        />
      </div>

      <div
        v-if="NUMERIC.includes(condition.field)"
        class="grid gap-3 sm:grid-cols-2"
      >
        <Select
          v-model="condition.op"
          class="w-full"
          :class="{ 'sm:col-span-2': condition.op === 'between' }"
          :options="comparisons"
          :placeholder="t('CATALOG.RULES.FORM.CHOOSE_COMPARISON')"
          :aria-label="t('CATALOG.RULES.FORM.CHOOSE_COMPARISON')"
        />
        <component
          :is="condition.field === 'subtotal' ? MoneyInput : Input"
          v-for="part in condition.op === 'between'
            ? ['value', 'max']
            : ['value']"
          :key="part"
          v-model="condition[part]"
          :type="condition.field === 'subtotal' ? undefined : 'number'"
          :aria-label="text('FORM', part)"
          :placeholder="text('FORM', part)"
        />
      </div>

      <template v-else-if="condition.field === 'question'">
        <Input
          v-model="condition.label"
          :label="t('CATALOG.RULES.FORM.QUESTION')"
          :placeholder="t('CATALOG.RULES.FORM.QUESTION_PLACEHOLDER')"
        />
        <Select
          v-model="condition.expects"
          class="w-full"
          :options="expected"
          :aria-label="t('CATALOG.RULES.FORM.QUESTION_WHEN')"
        />
      </template>

      <Select
        v-else-if="condition.field === 'delivery'"
        v-model="condition.value"
        class="w-full"
        :options="deliveries"
        :placeholder="t('CATALOG.RULES.FORM.CHOOSE')"
        :aria-label="text('CONDITIONS', 'delivery')"
      />

      <template v-else>
        <Select
          v-model="condition.op"
          class="w-full"
          :options="memberships"
          :aria-label="text('CONDITIONS', condition.field)"
        />
        <Input
          v-if="condition.field === 'city'"
          :model-value="condition.values.join(', ')"
          :placeholder="t('CATALOG.RULES.FORM.PLACES_PLACEHOLDER')"
          :aria-label="t('CATALOG.RULES.FORM.PLACES')"
          @change="condition.values = splitPlaces($event.target.value)"
        />
        <template v-else-if="condition.field === 'period'">
          <div
            v-for="(period, index) in condition.periods"
            :key="index"
            class="grid grid-cols-2 gap-3"
          >
            <Input
              v-for="part in ['from', 'to']"
              :key="part"
              :model-value="dayFromApi(period[part])"
              :label="text('FORM', `period_${part}`)"
              :placeholder="t('CATALOG.RULES.FORM.DAY_PLACEHOLDER')"
              @change="period[part] = dayToApi($event.target.value)"
            />
          </div>
          <Button
            type="button"
            variant="link"
            size="sm"
            class="justify-self-start"
            :label="t('CATALOG.RULES.FORM.ADD_PERIOD')"
            @click="condition.periods.push({ from: '', to: '' })"
          />
        </template>
        <div v-else class="flex flex-wrap gap-x-5 gap-y-3">
          <label
            v-for="choice in choices[condition.field]"
            :key="choice.value"
            class="flex items-center gap-2 text-sm cursor-pointer text-n-slate-12"
          >
            <Checkbox
              :model-value="condition.values.includes(choice.value)"
              @update:model-value="toggle(condition, choice.value)"
            />
            {{ choice.label }}
          </label>
        </div>
      </template>
      <p v-if="errorOf(condition)" class="m-0 text-sm text-n-ruby-11">
        {{ errorOf(condition) }}
      </p>
    </fieldset>

    <Select
      v-if="available.length"
      model-value=""
      class="w-full"
      :options="available"
      :placeholder="t('CATALOG.RULES.FORM.ADD_CONDITION')"
      :aria-label="t('CATALOG.RULES.FORM.ADD_CONDITION')"
      @update:model-value="add"
    />
  </section>
</template>
