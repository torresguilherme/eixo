<script setup>
import { computed, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Checkbox from 'dashboard/components-next/checkbox/Checkbox.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import MoneyInput from 'dashboard/components-next/input/MoneyInput.vue';
import RuleSelect from './RuleSelect.vue';
import RuleConditions from './RuleConditions.vue';
import RulePicker from './RulePicker.vue';
import {
  CHARGED_PER,
  CONDITIONS,
  KINDS,
  NEEDS_SCOPE,
  emptyFreightRow,
  formTerms,
  splitPlaces,
} from 'dashboard/helper/catalog/commercialRules';

const props = defineProps({
  rule: { type: Object, default: null },
  products: { type: Array, default: () => [] },
  categories: { type: Array, default: () => [] },
  errors: { type: Array, default: () => [] },
  message: { type: String, default: '' },
  isSaving: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);
const { t } = useI18n();

const form = reactive({ kind: '', name: '', terms: formTerms('') });
const valueType = ref('percent');
const byTiers = ref(false);
const target = ref('all');

const targetOf = scope => {
  if (scope.products.length) return 'products';
  return scope.categories.length ? 'categories' : 'all';
};

const start = (kind, name, terms) => {
  form.kind = kind || '';
  form.name = name || '';
  form.terms = formTerms(form.kind, terms);
  valueType.value =
    form.terms.amount && !form.terms.percent ? 'amount' : 'percent';
  byTiers.value = !!form.terms.tiers?.length;
  target.value = targetOf(form.terms.scope);
  if (target.value === 'all' && NEEDS_SCOPE.includes(form.kind))
    target.value = 'products';
};
watch(
  () => props.rule,
  rule => start(rule?.kind, rule?.name, rule?.terms),
  { immediate: true }
);

// Another kind has other fields; what is common to all of them stays.
const changeKind = kind => {
  const { scope, conditions, valid_from, valid_until } = form.terms;
  const kept = conditions.filter(({ field }) =>
    CONDITIONS[kind].includes(field)
  );
  start(kind, form.name, { scope, conditions: kept, valid_from, valid_until });
};

const text = (group, key) => t(`CATALOG.RULES.${group}.${key.toUpperCase()}`);
const optionsOf = (group, keys) =>
  keys.map(value => ({ value, label: text(group, value) }));

const errorFor = field => {
  const found = props.errors.find(error => error.field === field);
  return found
    ? t(`CATALOG.RULES.ERRORS.${found.code.toUpperCase()}`, {
        names: (found.names || []).join(', '),
      })
    : '';
};
const fieldState = field => ({
  message: errorFor(field),
  messageType: errorFor(field) ? 'error' : 'info',
});

const kindOptions = computed(() => optionsOf('KINDS', KINDS));
const targetOptions = computed(() =>
  optionsOf(
    'TARGETS',
    NEEDS_SCOPE.includes(form.kind)
      ? ['products', 'categories']
      : ['all', 'products', 'categories']
  )
);
const asOptions = records =>
  records.map(({ id, name }) => ({ value: id, label: name }));
const productOptions = computed(() => asOptions(props.products));
const categoryOptions = computed(() => asOptions(props.categories));
const isChange = computed(() => ['discount', 'surcharge'].includes(form.kind));
const requiredOptions = computed(() => [
  { value: true, label: t('CATALOG.RULES.FORM.REQUIRED_YES') },
  { value: false, label: t('CATALOG.RULES.FORM.REQUIRED_NO') },
]);
const freeOptions = computed(() => optionsOf('COMPARE', ['gt', 'gte']));
const countsQuantity = computed(
  () =>
    byTiers.value ||
    form.terms.conditions.some(({ field }) => field === 'quantity')
);

const addTier = () => form.terms.tiers.push({ from: '', to: '', amount: '' });
const chooseTiers = value => {
  byTiers.value = value === 'tiers';
  if (byTiers.value && !form.terms.tiers.length) addTier();
};

const payload = () => {
  const terms = JSON.parse(JSON.stringify(form.terms));
  if (isChange.value)
    terms[valueType.value === 'percent' ? 'amount' : 'percent'] = '';
  if (form.kind === 'price') {
    if (byTiers.value) terms.amount = '';
    else terms.tiers = [];
  }
  if (target.value !== 'products') terms.scope.products = [];
  if (target.value !== 'categories') terms.scope.categories = [];
  if (target.value === 'products') terms.scope.except = [];
  if (!countsQuantity.value) delete terms.together;
  if (terms.rows)
    terms.rows = terms.rows.filter(row => row.places.length || row.amount);
  return { kind: form.kind, name: form.name, terms };
};

// Rarely needed fields stay closed until one of them has something in it.
const hasMore = computed(() => {
  const {
    after_times: after,
    valid_from: from,
    valid_until: until,
  } = form.terms;
  return !!(
    after ||
    from ||
    until ||
    form.terms.scope.except.length ||
    errorFor('valid_from') ||
    errorFor('valid_until')
  );
});

// "All" and an empty list of products are not the same thing: the second is not finished.
const scopeMissing = ref(false);
const submit = () => {
  scopeMissing.value =
    target.value !== 'all' && !form.terms.scope[target.value].length;
  if (!scopeMissing.value) emit('submit', payload());
};
const scopeError = computed(() =>
  scopeMissing.value ? t('CATALOG.RULES.ERRORS.REQUIRED') : errorFor('scope')
);
</script>

<template>
  <form class="flex flex-col gap-6" novalidate @submit.prevent="submit">
    <div class="grid gap-1.5">
      <RuleSelect
        :label="t('CATALOG.RULES.FORM.KIND')"
        :model-value="form.kind"
        :options="kindOptions"
        :placeholder="t('CATALOG.RULES.FORM.CHOOSE')"
        :error="errorFor('kind')"
        @update:model-value="changeKind"
      />
      <span v-if="form.kind" class="text-sm text-n-slate-11">
        {{ text('KIND_HELP', form.kind) }}
      </span>
    </div>

    <template v-if="form.kind">
      <Input
        v-model="form.name"
        :label="t('CATALOG.RULES.FORM.NAME')"
        :placeholder="text('NAME_EXAMPLE', form.kind)"
        v-bind="fieldState('name')"
      />

      <section class="grid gap-4">
        <template v-if="form.kind === 'price'">
          <RuleSelect
            :model-value="byTiers ? 'tiers' : 'single'"
            :options="optionsOf('PRICE_MODE', ['single', 'tiers'])"
            :aria-label="t('CATALOG.RULES.FORM.PRICE_MODE')"
            @update:model-value="chooseTiers"
          />
          <MoneyInput
            v-if="!byTiers"
            v-model="form.terms.amount"
            :label="t('CATALOG.RULES.FORM.AMOUNT')"
            v-bind="fieldState('amount')"
          />
          <template v-else>
            <RuleSelect
              v-model="form.terms.tier_by"
              :options="optionsOf('TIER_BY', ['quantity', 'times'])"
              :aria-label="t('CATALOG.RULES.FORM.TIER_BY')"
            />
            <div
              v-for="(tier, index) in form.terms.tiers"
              :key="index"
              class="grid items-end grid-cols-[1fr_1fr_1.5fr_auto] gap-2"
            >
              <Input
                v-model="tier.from"
                type="number"
                min="0"
                :label="t('CATALOG.RULES.FORM.FROM')"
              />
              <Input
                v-model="tier.to"
                type="number"
                min="0"
                :label="t('CATALOG.RULES.FORM.UP_TO')"
                :placeholder="t('CATALOG.RULES.FORM.NO_LIMIT')"
              />
              <MoneyInput
                v-model="tier.amount"
                :label="t('CATALOG.RULES.FORM.EACH')"
              />
              <Button
                type="button"
                variant="ghost"
                color="slate"
                icon="i-lucide-trash-2"
                :disabled="form.terms.tiers.length === 1"
                :aria-label="
                  t('CATALOG.RULES.FORM.REMOVE_TIER', { number: index + 1 })
                "
                @click="form.terms.tiers.splice(index, 1)"
              />
            </div>
            <p
              v-if="errorFor('tiers') || errorFor('amount')"
              class="m-0 text-sm text-n-ruby-11"
            >
              {{ errorFor('tiers') || errorFor('amount') }}
            </p>
            <Button
              type="button"
              variant="link"
              size="sm"
              class="justify-self-start"
              :label="t('CATALOG.RULES.FORM.ADD_TIER')"
              @click="addTier"
            />
          </template>
        </template>

        <template v-else-if="form.kind === 'package'">
          <div class="grid gap-4">
            <Input
              v-model="form.terms.size"
              type="number"
              min="1"
              :label="t('CATALOG.RULES.FORM.SIZE')"
              v-bind="fieldState('size')"
            />
            <MoneyInput
              v-model="form.terms.amount"
              :label="t('CATALOG.RULES.FORM.PACKAGE_AMOUNT')"
              v-bind="fieldState('amount')"
            />
          </div>
          <RuleSelect
            v-model="form.terms.by"
            :options="optionsOf('PACKAGE_BY', ['quantity', 'times'])"
            :aria-label="t('CATALOG.RULES.FORM.PACKAGE_BY')"
          />
          <RuleSelect
            v-model="form.terms.extra"
            :label="t('CATALOG.RULES.FORM.EXTRA')"
            :options="optionsOf('EXTRA', ['normal', 'none'])"
            :placeholder="t('CATALOG.RULES.FORM.CHOOSE')"
            :error="errorFor('extra')"
          />
        </template>

        <template v-else-if="isChange || form.kind === 'fee'">
          <RuleSelect
            v-if="isChange"
            v-model="valueType"
            :label="t('CATALOG.RULES.FORM.VALUE_TYPE')"
            :options="optionsOf('VALUE_TYPE', ['percent', 'amount'])"
          />
          <Input
            v-if="isChange && valueType === 'percent'"
            v-model="form.terms.percent"
            type="number"
            min="0"
            :label="t('CATALOG.RULES.FORM.PERCENT')"
            v-bind="fieldState('percent')"
          />
          <div v-else class="grid gap-4 sm:grid-cols-2">
            <MoneyInput
              v-model="form.terms.amount"
              :label="t('CATALOG.RULES.FORM.AMOUNT')"
              v-bind="fieldState('amount')"
            />
            <RuleSelect
              v-model="form.terms.per"
              :label="t('CATALOG.RULES.FORM.PER')"
              :options="optionsOf('PER', CHARGED_PER[form.kind])"
              :placeholder="t('CATALOG.RULES.FORM.CHOOSE')"
              :error="errorFor('per')"
            />
          </div>
          <RuleSelect
            v-if="form.kind === 'fee'"
            v-model="form.terms.required"
            :label="t('CATALOG.RULES.FORM.REQUIRED')"
            :options="requiredOptions"
            :placeholder="t('CATALOG.RULES.FORM.CHOOSE')"
            :error="errorFor('required')"
          />
          <template v-if="form.kind === 'discount'">
            <RuleSelect
              v-model="form.terms.combine"
              :label="t('CATALOG.RULES.FORM.COMBINE')"
              :options="optionsOf('COMBINE', ['sum', 'best', 'team'])"
              :placeholder="t('CATALOG.RULES.FORM.CHOOSE')"
              :error="errorFor('combine')"
            />
          </template>
        </template>

        <template v-else-if="form.kind === 'freight'">
          <fieldset
            v-for="(row, index) in form.terms.rows"
            :key="index"
            class="grid min-w-0 gap-3 p-0 pb-4 m-0 border-0 border-b border-solid border-n-weak"
          >
            <legend class="sr-only">
              {{ t('CATALOG.RULES.FORM.DESTINATION', { number: index + 1 }) }}
            </legend>
            <div class="flex items-end gap-2">
              <div class="grid flex-1 min-w-0 gap-3 sm:grid-cols-[1.3fr_1fr]">
                <Input
                  :model-value="row.places.join(', ')"
                  :label="t('CATALOG.RULES.FORM.PLACES')"
                  :placeholder="t('CATALOG.RULES.FORM.PLACES_PLACEHOLDER')"
                  @change="row.places = splitPlaces($event.target.value)"
                />
                <MoneyInput
                  v-model="row.amount"
                  :label="t('CATALOG.RULES.FORM.AMOUNT')"
                />
              </div>
              <Button
                v-if="form.terms.rows.length > 1"
                type="button"
                variant="ghost"
                color="slate"
                icon="i-lucide-trash-2"
                :aria-label="
                  t('CATALOG.RULES.FORM.REMOVE_DESTINATION', {
                    number: index + 1,
                  })
                "
                @click="form.terms.rows.splice(index, 1)"
              />
            </div>
            <details :open="!!(row.minimum || row.free_from)">
              <summary class="text-sm cursor-pointer text-n-slate-11">
                {{ t('CATALOG.RULES.FORM.FREIGHT_MORE') }}
              </summary>
              <div class="grid gap-3 pt-3">
                <MoneyInput
                  v-model="row.minimum"
                  :label="t('CATALOG.RULES.FORM.FREIGHT_MINIMUM')"
                />
                <MoneyInput
                  v-model="row.free_from"
                  :label="t('CATALOG.RULES.FORM.FREE_FROM')"
                />
                <RuleSelect
                  v-if="row.free_from"
                  v-model="row.free_op"
                  :label="t('CATALOG.RULES.FORM.FREE_OP')"
                  :options="freeOptions"
                  :placeholder="t('CATALOG.RULES.FORM.CHOOSE_COMPARISON')"
                />
              </div>
            </details>
          </fieldset>
          <p
            v-for="field in [
              'rows',
              'places',
              'amount',
              'free_from',
              'free_op',
              'minimum',
            ].filter(errorFor)"
            :key="field"
            class="m-0 text-sm text-n-ruby-11"
          >
            {{ text('FORM', `freight_${field}`) }}: {{ errorFor(field) }}
          </p>
          <Button
            type="button"
            variant="link"
            size="sm"
            class="justify-self-start"
            :label="t('CATALOG.RULES.FORM.ADD_DESTINATION')"
            @click="form.terms.rows.push(emptyFreightRow())"
          />
          <MoneyInput
            v-model="form.terms.others.amount"
            :label="t('CATALOG.RULES.FORM.OTHER_PLACES')"
            :message="t('CATALOG.RULES.FORM.OTHER_PLACES_HELP')"
          />
        </template>

        <template v-else-if="form.kind === 'minimum'">
          <RuleSelect
            v-model="form.terms.measure"
            :options="optionsOf('MEASURE', ['quantity', 'times', 'subtotal'])"
            :placeholder="t('CATALOG.RULES.FORM.CHOOSE_MEASURE')"
            :aria-label="t('CATALOG.RULES.FORM.CHOOSE_MEASURE')"
            :error="errorFor('measure')"
          />
          <component
            :is="form.terms.measure === 'subtotal' ? MoneyInput : Input"
            v-if="form.terms.measure"
            v-model="form.terms.value"
            :type="form.terms.measure === 'subtotal' ? undefined : 'number'"
            :label="t('CATALOG.RULES.FORM.VALUE')"
            v-bind="fieldState('value')"
          />
          <RuleSelect
            v-if="form.terms.measure === 'quantity'"
            v-model="form.terms.action"
            :options="optionsOf('BELOW', ['refuse', 'charge'])"
            :placeholder="t('CATALOG.RULES.FORM.CHOOSE_BELOW')"
            :aria-label="t('CATALOG.RULES.FORM.CHOOSE_BELOW')"
            :error="errorFor('action')"
          />
        </template>

        <div v-else class="grid gap-4">
          <Input
            v-model="form.terms.max"
            type="number"
            min="2"
            :label="t('CATALOG.RULES.FORM.MAX_INSTALLMENTS')"
            v-bind="fieldState('max')"
          />
          <MoneyInput
            v-model="form.terms.min_installment"
            :label="t('CATALOG.RULES.FORM.MIN_INSTALLMENT')"
          />
          <MoneyInput
            v-model="form.terms.min_total"
            :label="t('CATALOG.RULES.FORM.MIN_TOTAL')"
          />
          <RuleSelect
            v-if="form.terms.min_total"
            v-model="form.terms.min_total_op"
            :label="t('CATALOG.RULES.FORM.FREE_OP')"
            :options="freeOptions"
            :placeholder="t('CATALOG.RULES.FORM.CHOOSE_COMPARISON')"
            :error="errorFor('min_total_op')"
          />
        </div>
      </section>

      <section v-if="form.kind !== 'installments'" class="grid gap-3">
        <RuleSelect
          v-model="target"
          :label="t('CATALOG.RULES.FORM.TARGET')"
          :options="targetOptions"
        />
        <RulePicker
          v-if="target === 'products'"
          v-model="form.terms.scope.products"
          :options="productOptions"
          :label="t('CATALOG.RULES.TARGETS.PRODUCTS')"
          :placeholder="t('CATALOG.RULES.FORM.ADD_PRODUCT')"
          :error="scopeError"
        />
        <RulePicker
          v-else-if="target === 'categories'"
          v-model="form.terms.scope.categories"
          :options="categoryOptions"
          :label="t('CATALOG.RULES.TARGETS.CATEGORIES')"
          :placeholder="t('CATALOG.RULES.FORM.ADD_CATEGORY')"
          :error="scopeError"
        />
        <label
          v-if="countsQuantity"
          class="flex items-center gap-2 text-sm cursor-pointer text-n-slate-12"
        >
          <Checkbox v-model="form.terms.together" />
          {{ t('CATALOG.RULES.FORM.TOGETHER') }}
        </label>
      </section>

      <RuleConditions
        v-if="form.kind !== 'installments'"
        v-model="form.terms.conditions"
        :kind="form.kind"
        :error-for="errorFor"
      />

      <details :open="hasMore" class="border-t border-n-weak">
        <summary
          class="py-3 text-sm font-medium cursor-pointer text-n-slate-12"
        >
          {{ t('CATALOG.RULES.FORM.MORE') }}
        </summary>
        <div class="grid gap-4">
          <Input
            v-if="form.kind === 'discount'"
            v-model="form.terms.after_times"
            type="number"
            min="0"
            :label="t('CATALOG.RULES.FORM.AFTER_TIMES')"
            :placeholder="t('CATALOG.RULES.FORM.AFTER_TIMES_PLACEHOLDER')"
          />
          <RulePicker
            v-if="target !== 'products' && form.kind !== 'installments'"
            v-model="form.terms.scope.except"
            :options="productOptions"
            :label="t('CATALOG.RULES.FORM.EXCEPT')"
            :placeholder="t('CATALOG.RULES.FORM.ADD_EXCEPTION')"
          />
          <div class="grid gap-4 sm:grid-cols-2">
            <Input
              v-model="form.terms.valid_from"
              type="date"
              :label="t('CATALOG.RULES.FORM.VALID_FROM')"
              v-bind="fieldState('valid_from')"
            />
            <Input
              v-model="form.terms.valid_until"
              type="date"
              :label="t('CATALOG.RULES.FORM.VALID_UNTIL')"
              v-bind="fieldState('valid_until')"
            />
          </div>
        </div>
      </details>
    </template>

    <p v-if="message" role="alert" class="m-0 text-sm text-n-ruby-11">
      {{ message }}
    </p>
    <div class="flex flex-wrap justify-end gap-2 pt-4 border-t border-n-weak">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('CATALOG.COMMON.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :disabled="!form.kind"
        :is-loading="isSaving"
        :label="t('CATALOG.RULES.FORM.SUBMIT')"
      />
    </div>
  </form>
</template>
