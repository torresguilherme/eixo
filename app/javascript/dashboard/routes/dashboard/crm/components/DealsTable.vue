<script setup>
import { useI18n } from 'vue-i18n';
import Avatar from 'dashboard/components-next/avatar/Avatar.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import RecordTable from 'dashboard/components-next/table/RecordTable.vue';
import RecordTableActions from 'dashboard/components-next/table/RecordTableActions.vue';
import RecordTableLink from 'dashboard/components-next/table/RecordTableLink.vue';
import { useAccount } from 'dashboard/composables/useAccount';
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
const { accountScopedRoute } = useAccount();
</script>

<template>
  <div class="relative flex flex-col h-full min-h-0">
    <div
      v-if="isLoading"
      class="absolute inset-0 z-10 flex items-center justify-center bg-n-surface-1"
    >
      <Spinner />
    </div>

    <RecordTable :label="t('CRM.DEALS.TITLE')" class="flex-1 min-h-0">
      <thead>
        <tr
          class="text-start text-[11px] uppercase tracking-wide text-n-slate-10 border-b border-n-weak"
        >
          <th class="text-start">
            {{ t('CRM.DEALS.COLUMNS.NAME') }}
          </th>
          <th class="hidden text-start lg:table-cell">
            {{ t('CRM.DEALS.COLUMNS.CONTACT') }}
          </th>
          <th class="hidden text-start xl:table-cell">
            {{ t('CRM.DEALS.COLUMNS.COMPANY') }}
          </th>
          <th class="text-end">
            {{ t('CRM.DEALS.COLUMNS.VALUE') }}
          </th>
          <th class="hidden text-start md:table-cell">
            {{ t('CRM.DEALS.COLUMNS.STAGE') }}
          </th>
          <th class="hidden text-start xl:table-cell">
            {{ t('CRM.DEALS.COLUMNS.OWNER') }}
          </th>
          <th class="text-start">
            {{ t('CRM.DEALS.COLUMNS.STATUS') }}
          </th>
          <th class="hidden text-start lg:table-cell">
            {{ t('CRM.DEALS.COLUMNS.UPDATED_AT') }}
          </th>
          <th class="w-24" />
        </tr>
      </thead>
      <tbody>
        <tr
          v-for="deal in deals"
          :key="deal.id"
          class="cursor-pointer"
          @click="emit('row-click', deal)"
        >
          <td class="min-w-28">
            <RecordTableLink
              :to="
                accountScopedRoute('crm_deal_detail_index', { dealId: deal.id })
              "
            >
              {{ deal.name }}
            </RecordTableLink>
          </td>
          <td class="hidden lg:table-cell">
            <span class="text-n-slate-11 line-clamp-1">
              {{ deal.contact?.name || '—' }}
            </span>
          </td>
          <td class="hidden xl:table-cell">
            <span class="text-n-slate-11 line-clamp-1">
              {{ deal.company?.name || '—' }}
            </span>
          </td>
          <td class="text-end whitespace-nowrap tabular-nums">
            <span class="font-medium text-n-slate-12">
              {{ formatDealValue(deal.value, deal.currency) }}
            </span>
          </td>
          <td class="hidden md:table-cell">
            <span class="flex items-center gap-2 text-n-slate-11">
              <span
                v-if="deal.pipelineStage"
                class="rounded-full size-2 shrink-0"
                :style="{
                  background: deal.pipelineStage.color || STAGE_COLOR_FALLBACK,
                }"
              />
              {{ deal.pipelineStage?.name || '—' }}
            </span>
          </td>
          <td class="hidden xl:table-cell">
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
          <td>
            <DealStatusBadge :status="deal.status" />
          </td>
          <td class="hidden lg:table-cell">
            <span class="text-n-slate-11">
              {{ formatDealDate(deal.updatedAt) }}
            </span>
          </td>
          <td>
            <RecordTableActions>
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
            </RecordTableActions>
          </td>
        </tr>
      </tbody>
    </RecordTable>
  </div>
</template>
