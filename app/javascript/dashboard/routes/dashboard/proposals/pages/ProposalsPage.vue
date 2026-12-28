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
import { useListLoad } from 'dashboard/composables/useListLoad';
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
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import RecordTable from 'dashboard/components-next/table/RecordTable.vue';
import RecordTableActions from 'dashboard/components-next/table/RecordTableActions.vue';
import RecordTableLink from 'dashboard/components-next/table/RecordTableLink.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import ListLoadError from 'dashboard/components-next/page/ListLoadError.vue';
import ModuleToolbar from 'dashboard/components-next/page/ModuleToolbar.vue';
import ModuleSearchField from 'dashboard/components-next/page/ModuleSearchField.vue';
import StatusBadge from '../components/StatusBadge.vue';

const SEARCH_DEBOUNCE_MS = 300;
const PROPOSALS_PER_PAGE = 25;

const router = useRouter();
const { t } = useI18n();
const { isPending: isLoading, loadError, load } = useListLoad();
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
const fetchProposals = () =>
  load(signal =>
    proposalsStore.get(
      {
        q: filters.search.trim() || undefined,
        status: filters.status || undefined,
        page: page.value,
      },
      { signal }
    )
  );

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
      <ModuleToolbar>
        <ModuleSearchField
          v-model="filters.search"
          :label="t('PROPOSALS.LIST.SEARCH_PLACEHOLDER')"
          :placeholder="t('PROPOSALS.LIST.SEARCH_PLACEHOLDER')"
          class="w-full sm:w-64"
        />
        <Select
          v-model="filters.status"
          size="sm"
          :options="statusOptions"
          :aria-label="t('PROPOSALS.LIST.COLUMNS.STATUS')"
          @update:model-value="handleStatusChange"
        />
      </ModuleToolbar>

      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <ListLoadError
        v-else-if="loadError"
        :error="loadError"
        class="flex-1"
        @retry="fetchProposals"
      />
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

      <RecordTable
        v-else
        :label="t('PROPOSALS.LIST.TITLE')"
        class="flex-1 min-h-0"
      >
        <thead>
          <tr>
            <th class="text-start">
              {{ t('PROPOSALS.LIST.COLUMNS.NUMBER') }}
            </th>
            <th class="text-start">
              {{ t('PROPOSALS.LIST.COLUMNS.TITLE') }}
            </th>
            <th class="hidden text-start lg:table-cell">
              {{ t('PROPOSALS.LIST.COLUMNS.CONTACT') }}
            </th>
            <th class="text-start">
              {{ t('PROPOSALS.LIST.COLUMNS.STATUS') }}
            </th>
            <th class="text-end">
              {{ t('PROPOSALS.LIST.COLUMNS.TOTAL') }}
            </th>
            <th class="hidden text-start xl:table-cell">
              {{ t('PROPOSALS.LIST.COLUMNS.VALID_UNTIL') }}
            </th>
            <th class="hidden text-start xl:table-cell">
              {{ t('PROPOSALS.LIST.COLUMNS.UPDATED_AT') }}
            </th>
            <th class="w-24">
              {{ t('PROPOSALS.LIST.COLUMNS.ACTIONS') }}
            </th>
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="proposal in proposals"
            :key="proposal.id"
            class="cursor-pointer"
            @click="handleRowClick(proposal)"
          >
            <td>
              <span class="text-n-slate-11">{{ proposal.number }}</span>
            </td>
            <td class="min-w-28">
              <RecordTableLink
                :to="
                  accountScopedRoute('proposal_detail_index', {
                    proposalId: proposal.id,
                  })
                "
              >
                {{ proposal.title }}
              </RecordTableLink>
            </td>
            <td class="hidden lg:table-cell">
              <span class="text-n-slate-11">
                {{ proposal.contact?.name || '—' }}
              </span>
            </td>
            <td>
              <StatusBadge :status="proposal.status" />
            </td>
            <td class="text-end whitespace-nowrap tabular-nums text-n-slate-12">
              {{ formatProposalCurrency(proposal.total, proposal.currency) }}
            </td>
            <td class="hidden xl:table-cell">
              <span class="text-n-slate-11">
                {{ formatProposalDate(proposal.validUntil) }}
              </span>
            </td>
            <td class="hidden xl:table-cell">
              <span class="text-n-slate-11">
                {{ formatProposalDateTime(proposal.updatedAt) }}
              </span>
            </td>
            <td>
              <RecordTableActions>
                <Button
                  v-if="proposal.status === 'draft'"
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
              </RecordTableActions>
            </td>
          </tr>
        </tbody>
      </RecordTable>

      <PaginationFooter
        v-if="!isLoading && !loadError && meta.count > PROPOSALS_PER_PAGE"
        :current-page="page"
        :total-items="meta.count"
        :items-per-page="PROPOSALS_PER_PAGE"
        @update:current-page="handlePageChange"
      />
    </div>
  </ModulePageLayout>
</template>
