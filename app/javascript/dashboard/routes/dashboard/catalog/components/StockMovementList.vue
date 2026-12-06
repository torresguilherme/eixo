<script setup>
import { useI18n } from 'vue-i18n';
import { useLocale } from 'shared/composables/useLocale';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import EmptyState from './EmptyState.vue';
import {
  MOVEMENT_TYPES,
  MOVEMENT_TYPE_COLORS,
  MOVEMENT_TYPE_I18N_KEYS,
  formatCatalogCurrency,
  formatCatalogDateTime,
} from 'dashboard/helper/catalog/constants';

defineProps({
  movements: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
});

const { t } = useI18n();
const { resolvedLocale } = useLocale();

const formatCurrency = value =>
  formatCatalogCurrency(value, undefined, resolvedLocale.value);
const formatDateTime = value =>
  formatCatalogDateTime(value, resolvedLocale.value);

const typeLabel = type =>
  t(MOVEMENT_TYPE_I18N_KEYS[type] || MOVEMENT_TYPE_I18N_KEYS.entry);
const typeColor = type => MOVEMENT_TYPE_COLORS[type] || 'slate';

const quantityPrefix = type => {
  if (type === MOVEMENT_TYPES.ENTRY) return '+';
  if (type === MOVEMENT_TYPES.EXIT) return '-';
  return '';
};

const quantityDisplay = movement =>
  `${quantityPrefix(movement.movementType)}${Math.abs(movement.quantity)}`;

const movementDate = movement =>
  movement.occurredAt ? movement.occurredAt : movement.createdAt;
</script>

<template>
  <div v-if="isLoading" class="flex items-center justify-center py-8">
    <Spinner />
  </div>

  <EmptyState
    v-else-if="!movements.length"
    :title="t('CATALOG.STOCK.EMPTY')"
    :subtitle="t('CATALOG.STOCK.EMPTY_SUBTITLE')"
  />

  <table v-else class="w-full text-sm border-separate border-spacing-0">
    <thead>
      <tr class="text-start text-n-slate-11">
        <th class="px-4 py-3 font-medium text-start">
          {{ t('CATALOG.STOCK.COLUMNS.DATE') }}
        </th>
        <th class="px-4 py-3 font-medium text-start">
          {{ t('CATALOG.STOCK.COLUMNS.TYPE') }}
        </th>
        <th class="hidden px-4 py-3 font-medium text-start md:table-cell">
          {{ t('CATALOG.STOCK.COLUMNS.VARIANT') }}
        </th>
        <th class="px-4 py-3 font-medium text-end">
          {{ t('CATALOG.STOCK.COLUMNS.QUANTITY') }}
        </th>
        <th class="hidden px-4 py-3 font-medium text-end lg:table-cell">
          {{ t('CATALOG.STOCK.COLUMNS.UNIT_COST') }}
        </th>
        <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
          {{ t('CATALOG.STOCK.COLUMNS.REASON') }}
        </th>
        <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
          {{ t('CATALOG.STOCK.COLUMNS.REFERENCE') }}
        </th>
        <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
          {{ t('CATALOG.STOCK.COLUMNS.USER') }}
        </th>
      </tr>
    </thead>
    <tbody>
      <tr v-for="movement in movements" :key="movement.id">
        <td class="px-4 py-3 border-t border-n-weak">
          <span class="text-n-slate-11">
            {{ formatDateTime(movementDate(movement)) }}
          </span>
        </td>
        <td class="px-4 py-3 border-t border-n-weak">
          <WootLabel
            compact
            :color="typeColor(movement.movementType)"
            :label="typeLabel(movement.movementType)"
          />
        </td>
        <td class="hidden px-4 py-3 border-t border-n-weak md:table-cell">
          <span class="text-n-slate-11">
            {{ movement.variant?.name || '—' }}
          </span>
        </td>
        <td
          class="px-4 py-3 font-medium border-t border-n-weak text-end tabular-nums text-n-slate-12"
        >
          {{ quantityDisplay(movement) }}
        </td>
        <td
          class="hidden px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-11 lg:table-cell"
        >
          {{
            movement.unitCost === null || movement.unitCost === undefined
              ? '—'
              : formatCurrency(movement.unitCost)
          }}
        </td>
        <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
          <span class="text-n-slate-11">{{ movement.reason || '—' }}</span>
        </td>
        <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
          <span class="text-n-slate-11">{{ movement.reference || '—' }}</span>
        </td>
        <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
          <span class="text-n-slate-11">
            {{ movement.user?.name || '—' }}
          </span>
        </td>
      </tr>
    </tbody>
  </table>
</template>
