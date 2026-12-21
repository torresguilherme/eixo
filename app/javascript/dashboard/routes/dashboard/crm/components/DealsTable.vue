<script setup>
import { useI18n } from 'vue-i18n';
import Avatar from 'dashboard/components-next/avatar/Avatar.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Checkbox from 'dashboard/components-next/checkbox/Checkbox.vue';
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
import { formatFieldValue } from 'dashboard/helper/crm/tableColumns';

defineProps({
  deals: { type: Array, default: () => [] },
  columns: { type: Array, required: true },
  selectedIds: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  isDeleting: { type: Boolean, default: false },
  canDelete: { type: Boolean, default: false },
});

const emit = defineEmits([
  'row-click',
  'preview',
  'edit',
  'delete',
  'select',
  'selectAll',
]);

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
          <th class="w-8">
            <label
              class="inline-flex items-center justify-center min-w-8 min-h-8 [@media(pointer:coarse)]:min-h-11"
            >
              <span class="sr-only">{{ t('CRM.BULK.SELECT_ALL') }}</span>
              <Checkbox
                :model-value="
                  selectedIds.length > 0 &&
                  deals.every(
                    deal => !deal.revision || selectedIds.includes(deal.id)
                  )
                "
                :indeterminate="
                  selectedIds.length > 0 &&
                  deals.some(
                    deal => deal.revision && !selectedIds.includes(deal.id)
                  )
                "
                :disabled="isLoading || !deals.some(deal => deal.revision)"
                @change="emit('selectAll', $event.target.checked)"
              />
            </label>
          </th>
          <th
            v-for="column in columns"
            :key="column.key"
            :class="column.className"
          >
            {{ column.label }}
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
          <td @click.stop>
            <label
              class="inline-flex items-center justify-center min-w-8 min-h-8 [@media(pointer:coarse)]:min-h-11"
            >
              <span class="sr-only">{{
                t('CRM.BULK.SELECT_ONE', { name: deal.name })
              }}</span>
              <Checkbox
                :model-value="selectedIds.includes(deal.id)"
                :disabled="isLoading || !deal.revision"
                @change="emit('select', deal, $event.target.checked)"
              />
            </label>
          </td>
          <td
            v-for="column in columns"
            :key="column.key"
            :class="[column.className, { 'min-w-28': column.key === 'name' }]"
          >
            <RecordTableLink
              v-if="column.key === 'name'"
              :to="
                accountScopedRoute('crm_deal_detail_index', { dealId: deal.id })
              "
            >
              {{ deal.name }}
            </RecordTableLink>
            <span
              v-else-if="column.key === 'contact'"
              class="text-n-slate-11 line-clamp-1"
            >
              {{ deal.contact?.name || '—' }}
            </span>
            <span
              v-else-if="column.key === 'company'"
              class="text-n-slate-11 line-clamp-1"
            >
              {{ deal.company?.name || '—' }}
            </span>
            <span
              v-else-if="column.key === 'value'"
              class="font-medium text-n-slate-12 whitespace-nowrap tabular-nums"
            >
              {{ formatDealValue(deal.value, deal.currency) }}
            </span>
            <span
              v-else-if="column.key === 'stage'"
              class="flex items-center gap-2 text-n-slate-11"
            >
              <span
                v-if="deal.pipelineStage"
                class="rounded-full size-2 shrink-0"
                :style="{
                  background: deal.pipelineStage.color || STAGE_COLOR_FALLBACK,
                }"
              />
              {{ deal.pipelineStage?.name || '—' }}
            </span>
            <template v-else-if="column.key === 'owner'">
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
            </template>
            <DealStatusBadge
              v-else-if="column.key === 'status'"
              :status="deal.status"
            />
            <span
              v-else-if="column.key === 'updatedAt'"
              class="text-n-slate-11"
            >
              {{ formatDealDate(deal.updatedAt) }}
            </span>
            <span
              v-else
              class="block max-w-48 truncate text-n-slate-11"
              :title="
                formatFieldValue(deal.customAttributes?.[column.attributeKey])
              "
            >
              {{
                formatFieldValue(deal.customAttributes?.[column.attributeKey])
              }}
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
