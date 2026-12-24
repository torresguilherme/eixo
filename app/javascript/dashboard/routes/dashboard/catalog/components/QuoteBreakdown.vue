<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';

// One calculation of CommercialRules::Engine, the same in the simulator and in what the agent
// answered: what was added up, what is still missing and which conditions counted.
const props = defineProps({
  quote: { type: Object, required: true },
  compact: { type: Boolean, default: false },
});

const { t } = useI18n();

const text = (group, key, values = {}) =>
  t(`CATALOG.RULES.${group}.${key.toUpperCase()}`, values);
const money = value =>
  Number(value).toLocaleString(interfaceLocale(), {
    style: 'currency',
    currency: 'BRL',
  });
const number = value => Number(value).toLocaleString(interfaceLocale());

const lineDetail = line => {
  const counts = [number(line.quantity), line.times && number(line.times)];
  const parts = [
    `${counts.filter(Boolean).join(' × ')} × ${money(line.unit_price)}`,
  ];
  if (line.asked)
    parts.push(text('QUOTE', 'asked', { asked: number(line.asked) }));
  if (line.rule_name) parts.push(line.rule_name);
  return parts.join(' · ');
};

// Discounts and surcharges are part of the products; fees and freight come after the subtotal.
const isOnProducts = ({ kind }) => ['surcharge', 'discount'].includes(kind);
const onProducts = computed(() =>
  (props.quote.adjustments || []).filter(isOnProducts)
);
const extras = computed(() =>
  (props.quote.adjustments || []).filter(entry => !isOnProducts(entry))
);
const showSubtotal = computed(
  () =>
    props.quote.subtotal &&
    (props.quote.adjustments?.length || !props.quote.total)
);
const saysKind = ({ name, kind }) =>
  name.toLowerCase().includes(text('KINDS', kind).toLowerCase());

const adjustmentAmount = ({ amount, detail }) =>
  detail === 'free' ? text('QUOTE', 'free') : money(amount);

const notes = computed(() => {
  const { missing, pending, conflicts, refusal, possible } = props.quote;
  const names = rules => rules.map(rule => rule.name).join(', ');
  return [
    ...(refusal
      ? [
          text('REFUSED', refusal.code, {
            ...refusal,
            value: ['subtotal', 'delivery_minimum'].includes(refusal.code)
              ? money(refusal.value)
              : number(refusal.value),
          }),
        ]
      : []),
    ...(conflicts || []).map(({ rules }) =>
      text('QUOTE', 'conflict', { names: names(rules) })
    ),
    ...(missing || []).map(({ field, label }) =>
      text('QUOTE', 'missing', { field: label || text('CONDITIONS', field) })
    ),
    ...(pending || []).map(entry => text('PENDING', entry.code, entry)),
    ...(possible || []).map(({ name, reason }) =>
      text('QUOTE', 'possible', { name, field: text('CONDITIONS', reason) })
    ),
  ];
});

const installments = computed(() => {
  const split = props.quote.installments;
  if (!split) return '';
  return text('QUOTE', split.allowed ? 'installments' : 'installments_no', {
    count: split.asked,
    max: split.max,
    value: money(split.each),
  });
});

const outcomes = computed(() =>
  ['applied', 'not_applied', 'unknown', 'optional', 'conflict']
    .map(outcome => ({
      outcome,
      rules: (props.quote.trace || []).filter(rule => rule.outcome === outcome),
    }))
    .filter(({ rules }) => rules.length)
);

const ruleText = ({ name, outcome, reason, status }) => {
  const why = reason && outcome !== 'conflict';
  const unpublished = status !== 'published';
  return [
    why ? `${name}: ${text('REASONS', reason)}` : name,
    unpublished && `(${text('QUOTE', 'unpublished')})`,
  ]
    .filter(Boolean)
    .join(' ');
};
</script>

<template>
  <div class="grid min-w-0 gap-4" :class="compact ? 'text-xs' : 'text-sm'">
    <dl class="grid gap-2 m-0 tabular-nums">
      <div
        v-for="(line, index) in quote.lines"
        :key="`line-${index}`"
        class="flex items-start justify-between gap-4"
      >
        <dt class="min-w-0 font-normal text-n-slate-12">
          <span class="break-words">{{ line.name }}</span>
          <span class="block text-n-slate-11">{{ lineDetail(line) }}</span>
        </dt>
        <dd class="m-0 shrink-0 text-n-slate-12">{{ money(line.amount) }}</dd>
      </div>
      <div
        v-for="(entry, index) in onProducts"
        :key="`product-${index}`"
        class="flex items-start justify-between gap-4"
      >
        <dt class="min-w-0 font-normal break-words text-n-slate-12">
          {{ entry.name }}
          <span v-if="!saysKind(entry)" class="text-n-slate-11">
            · {{ text('KINDS', entry.kind) }}
          </span>
        </dt>
        <dd class="m-0 shrink-0 text-n-slate-12">
          {{ adjustmentAmount(entry) }}
        </dd>
      </div>
      <div
        v-if="showSubtotal"
        class="flex justify-between gap-4 pt-2 border-t border-n-weak"
      >
        <dt class="font-normal text-n-slate-11">
          {{ text('QUOTE', 'subtotal') }}
        </dt>
        <dd class="m-0 text-n-slate-12">{{ money(quote.subtotal) }}</dd>
      </div>
      <div
        v-for="(entry, index) in extras"
        :key="`extra-${index}`"
        class="flex items-start justify-between gap-4"
      >
        <dt class="min-w-0 font-normal break-words text-n-slate-12">
          {{ entry.name }}
          <span v-if="!saysKind(entry)" class="text-n-slate-11">
            · {{ text('KINDS', entry.kind) }}
          </span>
        </dt>
        <dd class="m-0 shrink-0 text-n-slate-12">
          {{ adjustmentAmount(entry) }}
        </dd>
      </div>
      <div
        v-if="quote.total"
        class="flex items-baseline justify-between gap-4 pt-2 border-t border-n-weak"
      >
        <dt class="font-medium text-n-slate-12">
          {{ text('QUOTE', quote.without_delivery ? 'total_pickup' : 'total') }}
        </dt>
        <dd
          class="m-0 font-medium text-n-slate-12"
          :class="{ 'text-lg': !compact }"
        >
          {{ money(quote.total) }}
        </dd>
      </div>
    </dl>
    <p v-if="installments" class="m-0 text-n-slate-12">{{ installments }}</p>

    <div v-if="quote.status !== 'complete' || notes.length">
      <p
        v-if="quote.status !== 'complete'"
        class="m-0 font-medium text-n-slate-12"
      >
        {{ text('STATUS', quote.status) }}
      </p>
      <ul class="p-0 m-0 mt-1 list-none text-n-slate-11">
        <li v-for="note in notes" :key="note" class="break-words">
          {{ note }}
        </li>
      </ul>
    </div>

    <div v-if="!compact && outcomes.length" class="grid gap-3">
      <section v-for="{ outcome, rules } in outcomes" :key="outcome">
        <h4 class="m-0 text-sm font-medium text-n-slate-12">
          {{ text('OUTCOMES', outcome) }}
        </h4>
        <ul class="p-0 m-0 mt-1 list-none text-n-slate-11">
          <li v-for="rule in rules" :key="rule.rule_id" class="break-words">
            {{ ruleText(rule) }}
          </li>
        </ul>
      </section>
    </div>
  </div>
</template>
