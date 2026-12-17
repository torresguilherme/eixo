<script setup>
import {
  computed,
  onBeforeUnmount,
  onMounted,
  reactive,
  ref,
  watch,
} from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useProposalsStore } from 'dashboard/stores/proposals/proposals';
import { downloadBlobFile } from 'dashboard/helper/downloadHelper';
import {
  PROPOSAL_STATUS_OPTIONS,
  formatProposalCurrency,
  formatProposalDate,
  formatProposalDateTime,
} from 'dashboard/helper/proposals/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import StatusBadge from '../components/StatusBadge.vue';

const SEARCH_DEBOUNCE_MS = 300;
const PROPOSALS_PER_PAGE = 25;

const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { isAdmin } = useAdmin();

const proposalsStore = useProposalsStore();

let searchTimer = null;
const page = ref(1);

const filters = reactive({ search: '', status: '' });

// With a filter on, an empty list means "nothing matches", not "nothing yet".
const hasFilters = computed(() => Object.values(filters).some(Boolean));
const emptySteps = computed(() => [
  t('PROPOSALS.LIST.EMPTY_STEP_1'),
  t('PROPOSALS.LIST.EMPTY_STEP_2'),
  t('PROPOSALS.LIST.EMPTY_STEP_3'),
]);

const proposals = computed(() => proposalsStore.getProposals);
const meta = computed(() => proposalsStore.getMeta);
const uiFlags = computed(() => proposalsStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !proposals.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isExporting = computed(() => uiFlags.value.exporting);

const statusOptions = computed(() => [
  { value: '', label: t('PROPOSALS.LIST.STATUS_ALL') },
  ...PROPOSAL_STATUS_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  })),
]);

// Search and filters are applied server side by the proposals endpoint.
const fetchProposals = async () => {
  try {
    await proposalsStore.get({
      q: filters.search.trim() || undefined,
      status: filters.status || undefined,
      page: page.value,
    });
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.COMMON.GENERIC_ERROR'));
  }
};

const scheduleSearch = () => {
  clearTimeout(searchTimer);
  page.value = 1;
  searchTimer = setTimeout(fetchProposals, SEARCH_DEBOUNCE_MS);
};

const handleStatusChange = () => {
  page.value = 1;
  fetchProposals();
};

const handlePageChange = newPage => {
  page.value = newPage;
  fetchProposals();
};

const handleCreate = () =>
  router.push(accountScopedRoute('proposal_new_index'));

const handleRowClick = proposal =>
  router.push(
    accountScopedRoute('proposal_detail_index', {
      proposalId: proposal.id,
    })
  );

const handleEdit = proposal =>
  router.push(
    accountScopedRoute('proposal_edit_index', { proposalId: proposal.id })
  );

const handleDelete = async proposal => {
  try {
    await proposalsStore.delete(proposal.id);
    useAlert(t('PROPOSALS.LIST.DELETE_SUCCESS'));
    fetchProposals();
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.LIST.DELETE_ERROR'));
  }
};

// Exports all proposals that match the current filters, for a monthly closing.
const handleExport = async () => {
  try {
    const blob = await proposalsStore.exportCsv({
      q: filters.search.trim() || undefined,
      status: filters.status || undefined,
    });
    downloadBlobFile(
      `propostas-${new Date().toISOString().slice(0, 10)}.csv`,
      blob
    );
    useAlert(t('PROPOSALS.LIST.EXPORT_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('PROPOSALS.LIST.EXPORT_ERROR'));
  }
};

watch(() => filters.search, scheduleSearch);

onBeforeUnmount(() => clearTimeout(searchTimer));

onMounted(fetchProposals);

const clearFilters = () => {
  Object.assign(filters, { search: '', status: '' });
  fetchProposals();
};
</script>

<template>
  <ModulePageLayout
    :title="t('PROPOSALS.LIST.TITLE')"
    :subtitle="t('PROPOSALS.LIST.SUBTITLE')"
  >
    <template #actions>
      <Button
        size="sm"
        color="slate"
        variant="outline"
        icon="i-lucide-download"
        :label="t('PROPOSALS.LIST.EXPORT')"
        :is-loading="isExporting"
        @click="handleExport"
      />
      <Button
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('PROPOSALS.LIST.NEW')"
        @click="handleCreate"
      />
    </template>

    <div class="flex flex-col h-full min-h-0">
      <div class="px-6 py-4 border-b border-n-weak">
        <div class="flex flex-wrap items-end gap-3">
          <div class="flex flex-col gap-1 min-w-[14rem]">
            <Input
              v-model="filters.search"
              type="search"
              size="sm"
              :placeholder="t('PROPOSALS.LIST.SEARCH_PLACEHOLDER')"
              :custom-input-class="['!ps-8']"
            >
              <template #prefix>
                <Icon
                  icon="i-lucide-search"
                  class="absolute -translate-y-1/2 text-n-slate-11 size-4 top-1/2 start-2"
                />
              </template>
            </Input>
          </div>
          <Select
            v-model="filters.status"
            size="sm"
            :options="statusOptions"
            :aria-label="t('PROPOSALS.LIST.COLUMNS.STATUS')"
            @update:model-value="handleStatusChange"
          />
        </div>
      </div>

      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <EmptyStateLayout
        v-else-if="!proposals.length"
        :title="
          hasFilters
            ? t('GENERAL.EMPTY_FILTERED.TITLE')
            : t('PROPOSALS.LIST.EMPTY')
        "
        :subtitle="
          hasFilters
            ? t('GENERAL.EMPTY_FILTERED.SUBTITLE')
            : t('PROPOSALS.LIST.EMPTY_SUBTITLE')
        "
        :show-backdrop="false"
        :icon="hasFilters ? 'i-lucide-search-x' : 'i-lucide-file-signature'"
        :steps="hasFilters ? [] : emptySteps"
      >
        <template #actions>
          <Button
            v-if="hasFilters"
            variant="faded"
            color="slate"
            icon="i-lucide-filter-x"
            :label="t('GENERAL.EMPTY_FILTERED.CLEAR')"
            @click="clearFilters"
          />
          <template v-else>
            <Button
              color="blue"
              :label="t('PROPOSALS.LIST.NEW')"
              @click="handleCreate"
            />
          </template>
        </template>
      </EmptyStateLayout>

      <div v-else class="flex-1 min-h-0 overflow-auto">
        <table class="w-full text-sm border-separate border-spacing-0">
          <thead class="sticky top-0 z-[1] bg-n-surface-1">
            <tr class="text-start text-n-slate-11">
              <th class="px-4 py-3 font-medium text-start">
                {{ t('PROPOSALS.LIST.COLUMNS.NUMBER') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('PROPOSALS.LIST.COLUMNS.TITLE') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('PROPOSALS.LIST.COLUMNS.CONTACT') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('PROPOSALS.LIST.COLUMNS.STATUS') }}
              </th>
              <th class="px-4 py-3 font-medium text-end">
                {{ t('PROPOSALS.LIST.COLUMNS.TOTAL') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
                {{ t('PROPOSALS.LIST.COLUMNS.VALID_UNTIL') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
                {{ t('PROPOSALS.LIST.COLUMNS.UPDATED_AT') }}
              </th>
              <th class="w-24 px-4 py-3">
                {{ t('PROPOSALS.LIST.COLUMNS.ACTIONS') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="proposal in proposals"
              :key="proposal.id"
              class="cursor-pointer group hover:bg-n-alpha-1"
              @click="handleRowClick(proposal)"
            >
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="text-n-slate-11">{{ proposal.number }}</span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12 line-clamp-1">
                  {{ proposal.title }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{ proposal.contact?.name || '—' }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <StatusBadge :status="proposal.status" />
              </td>
              <td
                class="px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums text-n-slate-12"
              >
                {{ formatProposalCurrency(proposal.total, proposal.currency) }}
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
                <span class="text-n-slate-11">
                  {{ formatProposalDate(proposal.validUntil) }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
                <span class="text-n-slate-11">
                  {{ formatProposalDateTime(proposal.updatedAt) }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <div
                  class="flex items-center justify-end gap-1 opacity-0 group-hover:opacity-100 focus-within:opacity-100"
                  @click.stop
                >
                  <Button
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-pencil"
                    :aria-label="t('PROPOSALS.COMMON.EDIT')"
                    @click="handleEdit(proposal)"
                  />
                  <ConfirmButton
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    confirm-color="ruby"
                    size="xs"
                    icon="i-lucide-trash-2"
                    :is-loading="isDeleting"
                    :aria-label="t('PROPOSALS.COMMON.DELETE')"
                    @click="handleDelete(proposal)"
                  />
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <PaginationFooter
        v-if="meta.count > PROPOSALS_PER_PAGE"
        :current-page="page"
        :total-items="meta.count"
        :items-per-page="PROPOSALS_PER_PAGE"
        @update:current-page="handlePageChange"
      />
    </div>
  </ModulePageLayout>
</template>
