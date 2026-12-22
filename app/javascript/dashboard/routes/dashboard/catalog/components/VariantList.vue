<script setup>
import { useI18n } from 'vue-i18n';
import RecordTable from 'dashboard/components-next/table/RecordTable.vue';
import RecordTableActions from 'dashboard/components-next/table/RecordTableActions.vue';
import { useLocale } from 'shared/composables/useLocale';
import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import EmptyState from './EmptyState.vue';
import {
  activeLabelKey,
  formatCatalogCurrency,
} from 'dashboard/helper/catalog/constants';

defineProps({
  variants: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  isDeleting: { type: Boolean, default: false },
  // Variant changes are admin-only, so hide the controls for agents.
  canManage: { type: Boolean, default: false },
});

const emit = defineEmits(['add', 'edit', 'delete']);

const { t } = useI18n();
const { resolvedLocale } = useLocale();

const formatCurrency = value =>
  formatCatalogCurrency(value, undefined, resolvedLocale.value);
</script>

<template>
  <section
    class="flex flex-col gap-4 p-6 border rounded-lg border-n-weak bg-n-solid-1"
  >
    <div class="flex flex-wrap items-center justify-between gap-3">
      <h3 class="mb-0 text-base font-medium text-n-slate-12">
        {{ t('CATALOG.VARIANTS.TITLE') }}
      </h3>
      <Button
        v-if="canManage"
        color="blue"
        size="sm"
        icon="i-lucide-plus"
        :label="t('CATALOG.VARIANTS.ADD')"
        @click="emit('add')"
      />
    </div>

    <div v-if="isLoading" class="flex items-center justify-center py-8">
      <Spinner />
    </div>

    <EmptyState
      v-else-if="!variants.length"
      :title="t('CATALOG.VARIANTS.EMPTY')"
      :subtitle="t('CATALOG.VARIANTS.EMPTY_SUBTITLE')"
    />

    <RecordTable v-else :label="t('CATALOG.VARIANTS.TITLE')">
      <thead>
        <tr>
          <th class="text-start">
            {{ t('CATALOG.VARIANTS.COLUMNS.NAME') }}
          </th>
          <th class="hidden text-start lg:table-cell">
            {{ t('CATALOG.VARIANTS.COLUMNS.SKU') }}
          </th>
          <th class="text-end">
            {{ t('CATALOG.VARIANTS.COLUMNS.PRICE') }}
          </th>
          <th class="hidden text-end lg:table-cell">
            {{ t('CATALOG.VARIANTS.COLUMNS.COST') }}
          </th>
          <th class="text-end">
            {{ t('CATALOG.VARIANTS.COLUMNS.STOCK') }}
          </th>
          <th class="text-start">
            {{ t('CATALOG.VARIANTS.COLUMNS.ACTIVE') }}
          </th>
          <th v-if="canManage" class="w-24" />
        </tr>
      </thead>
      <tbody>
        <tr v-for="variant in variants" :key="variant.id">
          <td>
            <span class="font-medium text-n-slate-12 line-clamp-1">
              {{ variant.name }}
            </span>
          </td>
          <td class="hidden lg:table-cell">
            <span class="text-n-slate-11">{{ variant.sku || '—' }}</span>
          </td>
          <td class="text-end whitespace-nowrap tabular-nums text-n-slate-12">
            {{ formatCurrency(variant.price) }}
          </td>
          <td
            class="hidden text-end whitespace-nowrap tabular-nums text-n-slate-11 lg:table-cell"
          >
            {{ formatCurrency(variant.cost) }}
          </td>
          <td class="text-end whitespace-nowrap tabular-nums text-n-slate-12">
            {{ variant.stockQuantity }}
          </td>
          <td>
            <WootLabel
              compact
              :color="variant.active ? 'teal' : 'slate'"
              :label="t(activeLabelKey(variant.active))"
            />
          </td>
          <td v-if="canManage">
            <RecordTableActions>
              <Button
                variant="ghost"
                color="slate"
                size="xs"
                icon="i-lucide-pencil"
                :aria-label="t('CATALOG.COMMON.EDIT')"
                @click="emit('edit', variant)"
              />
              <ConfirmButton
                variant="ghost"
                color="slate"
                confirm-color="ruby"
                size="xs"
                icon="i-lucide-trash-2"
                :is-loading="isDeleting"
                :aria-label="t('CATALOG.COMMON.DELETE')"
                @click="emit('delete', variant)"
              />
            </RecordTableActions>
          </td>
        </tr>
      </tbody>
    </RecordTable>
  </section>
</template>
