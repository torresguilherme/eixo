<script setup>
import { useI18n } from 'vue-i18n';
import Avatar from 'dashboard/components-next/avatar/Avatar.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import DealStatusBadge from './DealStatusBadge.vue';
import {
  formatDealDate,
  formatDealValue,
} from 'dashboard/helper/crm/dealFormatters';
import { STAGE_COLOR_FALLBACK } from 'dashboard/helper/crm/constants';

defineProps({
  deals: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  isDeleting: { type: Boolean, default: false },
  canDelete: { type: Boolean, default: false },
});

const emit = defineEmits(['row-click', 'preview', 'edit', 'delete']);

const { t } = useI18n();
</script>

<template>
  <div class="relative flex flex-col h-full min-h-0">
    <div
      v-if="isLoading"
      class="absolute inset-0 z-10 flex items-center justify-center bg-n-surface-1"
    >
      <Spinner />
    </div>

    <div class="flex-1 min-h-0 overflow-auto">
      <table class="w-full text-sm border-separate border-spacing-0">
        <thead class="sticky top-0 z-[1] bg-n-surface-1/95 backdrop-blur">
          <tr
            class="text-start text-[11px] uppercase tracking-wide text-n-slate-10 border-b border-n-weak"
          >
            <th class="px-4 py-2.5 font-medium text-start">
              {{ t('CRM.DEALS.COLUMNS.NAME') }}
            </th>
            <th class="hidden px-4 py-2.5 font-medium text-start lg:table-cell">
              {{ t('CRM.DEALS.COLUMNS.CONTACT') }}
            </th>
            <th class="hidden px-4 py-2.5 font-medium text-start xl:table-cell">
              {{ t('CRM.DEALS.COLUMNS.COMPANY') }}
            </th>
            <th class="px-4 py-2.5 font-medium text-end">
              {{ t('CRM.DEALS.COLUMNS.VALUE') }}
            </th>
            <th class="hidden px-4 py-2.5 font-medium text-start md:table-cell">
              {{ t('CRM.DEALS.COLUMNS.STAGE') }}
            </th>
            <th class="hidden px-4 py-2.5 font-medium text-start xl:table-cell">
              {{ t('CRM.DEALS.COLUMNS.OWNER') }}
            </th>
            <th class="px-4 py-2.5 font-medium text-start">
              {{ t('CRM.DEALS.COLUMNS.STATUS') }}
            </th>
            <th class="hidden px-4 py-2.5 font-medium text-start lg:table-cell">
              {{ t('CRM.DEALS.COLUMNS.UPDATED_AT') }}
            </th>
            <th class="w-24 px-4 py-3" />
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="deal in deals"
            :key="deal.id"
            class="cursor-pointer group hover:bg-n-alpha-1"
            @click="emit('row-click', deal)"
          >
            <td class="px-4 py-3 border-t border-n-weak">
              <span class="font-medium text-n-slate-12 line-clamp-1">
                {{ deal.name }}
              </span>
            </td>
            <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
              <span class="text-n-slate-11 line-clamp-1">
                {{ deal.contact?.name || '—' }}
              </span>
            </td>
            <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
              <span class="text-n-slate-11 line-clamp-1">
                {{ deal.company?.name || '—' }}
              </span>
            </td>
            <td
              class="px-4 py-3 border-t border-n-weak text-end whitespace-nowrap"
            >
              <span class="font-medium text-n-slate-12">
                {{ formatDealValue(deal.value, deal.currency) }}
              </span>
            </td>
            <td class="hidden px-4 py-3 border-t border-n-weak md:table-cell">
              <span class="flex items-center gap-2 text-n-slate-11">
                <span
                  v-if="deal.pipelineStage"
                  class="rounded-full size-2 shrink-0"
                  :style="{
                    background:
                      deal.pipelineStage.color || STAGE_COLOR_FALLBACK,
                  }"
                />
                {{ deal.pipelineStage?.name || '—' }}
              </span>
            </td>
            <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
              <span
                v-if="deal.assignee"
                class="flex items-center gap-2 text-n-slate-11"
              >
                <Avatar
                  :name="deal.assignee.name"
                  :src="deal.assignee.thumbnail"
                  :size="20"
                  rounded-full
                  hide-offline-status
                />
                {{ deal.assignee.name }}
              </span>
              <span v-else class="text-n-slate-10">
                {{ t('CRM.COMMON.UNASSIGNED') }}
              </span>
            </td>
            <td class="px-4 py-3 border-t border-n-weak">
              <DealStatusBadge :status="deal.status" />
            </td>
            <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
              <span class="text-n-slate-11">
                {{ formatDealDate(deal.updatedAt) }}
              </span>
            </td>
            <td class="px-4 py-3 border-t border-n-weak">
              <div
                class="flex items-center justify-end gap-1 md:opacity-0 md:group-hover:opacity-100 focus-within:!opacity-100"
                @click.stop
              >
                <Button
                  variant="ghost"
                  color="slate"
                  size="sm"
                  icon="i-lucide-panel-right-open"
                  :aria-label="t('CRM.PREVIEW.OPEN_FOR', { name: deal.name })"
                  @click="emit('preview', deal)"
                />
                <Button
                  variant="ghost"
                  color="slate"
                  size="xs"
                  icon="i-lucide-pencil"
                  :aria-label="t('CRM.COMMON.EDIT')"
                  @click="emit('edit', deal)"
                />
                <ConfirmButton
                  v-if="canDelete"
                  variant="ghost"
                  color="slate"
                  confirm-color="ruby"
                  size="xs"
                  icon="i-lucide-trash-2"
                  :is-loading="isDeleting"
                  :aria-label="t('CRM.COMMON.DELETE')"
                  @click="emit('delete', deal)"
                />
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</template>
