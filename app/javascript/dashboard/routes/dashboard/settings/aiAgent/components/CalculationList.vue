<script setup>
import { useI18n } from 'vue-i18n';
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';

// What EIXO worked out for one answer (AiAgents::Commerce::Evidence): each value with the
// place it was read from, or why there is no total.
defineProps({
  calculations: { type: Array, default: () => [] },
  lookups: { type: Array, default: () => [] },
});

const { t } = useI18n();

const number = value => Number(value).toLocaleString(interfaceLocale());
const money = value =>
  Number(value).toLocaleString(interfaceLocale(), {
    style: 'currency',
    currency: 'BRL',
  });

const lineText = line => {
  const details = (line.adjust || []).map(({ kind, percent }) =>
    t(`AI_AGENT.CALCULATIONS.${kind.toUpperCase()}`, {
      percent: number(percent),
    })
  );
  if (line.minimum)
    details.push(
      t('AI_AGENT.CALCULATIONS.MINIMUM', { price: money(line.minimum) })
    );
  if (line.source)
    details.push(t('AI_AGENT.CALCULATIONS.SOURCE', { source: line.source }));
  if (line.added) details.push(t('AI_AGENT.CALCULATIONS.ADDED'));

  const values = {
    item: line.item,
    quantity: number(line.quantity),
    times: number(line.times),
    price: money(line.price),
  };
  const base =
    Number(line.times) === 1
      ? t('AI_AGENT.CALCULATIONS.LINE', values)
      : t('AI_AGENT.CALCULATIONS.LINE_TIMES', values);
  return [base, ...details].join(' · ');
};

// Older records do not say whether the total is complete.
const outcome = ({ status, total, missing, complete }) => {
  if (status === 'calculated')
    return t(
      complete === false
        ? 'AI_AGENT.CALCULATIONS.PARTIAL'
        : 'AI_AGENT.CALCULATIONS.TOTAL',
      { total: money(total) }
    );
  if (status !== 'missing') return t('AI_AGENT.CALCULATIONS.REFUSED');

  const list = missing
    .map(key => t(`AI_AGENT.CALCULATIONS.NEEDS.${key}`))
    .join(', ');
  return t('AI_AGENT.CALCULATIONS.MISSING', { list });
};
</script>

<template>
  <div
    v-if="calculations.length || lookups.length"
    class="grid min-w-0 gap-2 text-xs text-n-slate-11"
  >
    <template v-if="calculations.length">
      <p class="m-0 font-medium text-n-slate-12">
        {{ t('AI_AGENT.CALCULATIONS.TITLE') }}
      </p>
      <ul
        v-for="(calculation, index) in calculations"
        :key="index"
        class="m-0 list-none break-words p-0 tabular-nums"
      >
        <li v-for="(line, position) in calculation.lines" :key="position">
          {{ lineText(line) }}
        </li>
        <li class="font-medium text-n-slate-12">{{ outcome(calculation) }}</li>
        <li v-for="note in calculation.pending || []" :key="note">
          {{ t('AI_AGENT.CALCULATIONS.PENDING', { note }) }}
        </li>
        <li v-if="calculation.recovered">
          {{ t('AI_AGENT.CALCULATIONS.RECOVERED') }}
        </li>
        <li v-if="calculation.corrected">
          {{ t('AI_AGENT.CALCULATIONS.CORRECTED') }}
        </li>
      </ul>
    </template>
    <template v-if="lookups.length">
      <p class="m-0 font-medium text-n-slate-12">
        {{ t('AI_AGENT.CALCULATIONS.LOOKUPS') }}
      </p>
      <ul class="m-0 list-none break-words p-0">
        <li v-for="(lookup, index) in lookups" :key="index">
          {{
            t('AI_AGENT.CALCULATIONS.FOUND', {
              query: lookup.query,
              titles:
                lookup.found.join(', ') || t('AI_AGENT.CALCULATIONS.NOTHING'),
            })
          }}
        </li>
      </ul>
    </template>
  </div>
</template>
