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
import { useMapGetter } from 'dashboard/composables/store';
import { useListLoad } from 'dashboard/composables/useListLoad';
import { useRouter } from 'vue-router';
import { usePageCommands } from 'dashboard/modules/command-bar/composables/usePageCommands';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useAlert } from 'dashboard/composables';
import { useCrmRefreshOnFocus } from 'dashboard/composables/crm/useCrmRefreshOnFocus';
import { useRecordTableColumns } from 'dashboard/composables/crm/useRecordTableColumns';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { CRM_DEALS_PER_PAGE } from 'dashboard/helper/crm/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import ListLoadError from 'dashboard/components-next/page/ListLoadError.vue';
import DealFilters from '../components/DealFilters.vue';
import RecordAttributeFilter from 'dashboard/components-next/CustomAttributes/RecordAttributeFilter.vue';
import RecordColumnPicker from 'dashboard/components-next/table/RecordColumnPicker.vue';
import { customFieldColumns } from 'dashboard/helper/crm/tableColumns';
import SavedViews from 'dashboard/components-next/table/SavedViews.vue';
import DealsTable from '../components/DealsTable.vue';
import DealBulkActions from '../components/DealBulkActions.vue';
import DealPreviewPanel from '../components/DealPreviewPanel.vue';
import DealFormDialog from '../components/DealFormDialog.vue';

const SEARCH_DEBOUNCE_MS = 300;

const router = useRouter();
const { t } = useI18n();
const { isPending: isLoading, loadError, load } = useListLoad();
const { accountId, accountScopedRoute } = useAccount();
const { isAdmin } = useAdmin();

const pipelinesStore = useCrmPipelinesStore();
const dealsStore = useCrmDealsStore();
const attributeDefinitions = useMapGetter('attributes/getDealAttributes');
const columnVisibility = {
  name: '',
  contact: 'hidden lg:table-cell',
  company: 'hidden xl:table-cell',
  value: 'text-end',
  stage: 'hidden md:table-cell',
  owner: 'hidden xl:table-cell',
  status: '',
  updatedAt: 'hidden lg:table-cell',
};
const defaultColumns = Object.keys(columnVisibility);
const columnCatalog = computed(() =>
  [
    { key: 'name', label: t('CRM.DEALS.COLUMNS.NAME') },
    { key: 'contact', label: t('CRM.DEALS.COLUMNS.CONTACT') },
    { key: 'company', label: t('CRM.DEALS.COLUMNS.COMPANY') },
    { key: 'value', label: t('CRM.DEALS.COLUMNS.VALUE') },
    { key: 'stage', label: t('CRM.DEALS.COLUMNS.STAGE') },
    { key: 'owner', label: t('CRM.DEALS.COLUMNS.OWNER') },
    { key: 'status', label: t('CRM.DEALS.COLUMNS.STATUS') },
    { key: 'updatedAt', label: t('CRM.DEALS.COLUMNS.UPDATED_AT') },
    ...customFieldColumns(attributeDefinitions.value),
  ].map(column => ({ ...column, className: columnVisibility[column.key] }))
);
const {
  keys: columnKeys,
  columns,
  isDefault: hasDefaultColumns,
  applyViewColumns,
  savePersonalColumns,
} = useRecordTableColumns('deals', columnCatalog, defaultColumns);
const tableColumns = computed(() =>
  hasDefaultColumns.value
    ? columns.value
    : columns.value.map(column => ({
        ...column,
        className: column.key === 'value' ? 'text-end' : '',
      }))
);

const formRef = ref(null);
const bulkEditRef = ref(null);
const page = ref(1);
const selectedDeals = ref({});
let searchTimer = null;

const DEFAULT_FILTERS = {
  search: '',
  pipelineId: '',
  pipelineStageId: '',
  status: '',
  assigneeId: '',
  contactId: '',
  from: '',
  to: '',
  sort: '',
  customFieldId: '',
  customFieldValue: '',
};
const filters = reactive({ ...DEFAULT_FILTERS });

const VIEW_KEYS = Object.keys(filters);

// With a filter on, an empty list means "nothing matches", not "nothing yet".
const hasFilters = computed(() =>
  VIEW_KEYS.some(key => key !== 'sort' && filters[key])
);
const emptySteps = computed(() => [
  t('CRM.DEALS.EMPTY_STEP_1'),
  t('CRM.DEALS.EMPTY_STEP_2'),
  t('CRM.DEALS.EMPTY_STEP_3'),
]);

const pipelines = computed(() => pipelinesStore.getPipelines);
const deals = computed(() => dealsStore.getDeals);
const selection = computed(() => Object.values(selectedDeals.value));
const selectedIds = computed(() => selection.value.map(deal => deal.id));
const meta = computed(() => dealsStore.getMeta);
const isDeleting = computed(() => dealsStore.getUIFlags.deletingItem);
const isSubmitting = computed(
  () => dealsStore.getUIFlags.creatingItem || dealsStore.getUIFlags.updatingItem
);

const activePipeline = computed(
  () =>
    pipelinesStore.getPipeline(filters.pipelineId) ||
    pipelinesStore.getDefaultPipeline
);
const stageOptions = computed(() => activePipeline.value?.pipelineStages || []);

// Search and period are applied server side, so results are not limited to the
// page that happens to be loaded.
const fetchDeals = ({ silent = false } = {}) =>
  load(
    signal =>
      dealsStore.get(
        {
          page: page.value,
          pipelineId: filters.pipelineId || undefined,
          pipelineStageId: filters.pipelineStageId || undefined,
          status: filters.status || undefined,
          assigneeId: filters.assigneeId || undefined,
          contactId: filters.contactId || undefined,
          search: filters.search.trim() || undefined,
          from: filters.from || undefined,
          to: filters.to || undefined,
          sort: filters.sort || undefined,
          customFieldId: filters.customFieldId || undefined,
          customFieldValue: filters.customFieldValue,
        },
        { silent, signal }
      ),
    { silent }
  );

const resetAndFetch = () => {
  selectedDeals.value = {};
  page.value = 1;
  fetchDeals();
};

const scheduleSearch = () => {
  clearTimeout(searchTimer);
  searchTimer = setTimeout(resetAndFetch, SEARCH_DEBOUNCE_MS);
};

const handleFiltersUpdate = next => Object.assign(filters, next);
const applySavedView = (next, savedColumns) => {
  handleFiltersUpdate(next);
  applyViewColumns(savedColumns);
};

const handleClear = () => {
  selectedDeals.value = {};
  Object.assign(filters, DEFAULT_FILTERS);
  page.value = 1;
  fetchDeals();
};

const handlePageChange = newPage => {
  selectedDeals.value = {};
  page.value = newPage;
  fetchDeals();
};

const selectDeal = (deal, selected) => {
  if (selected) selectedDeals.value[deal.id] = deal;
  else delete selectedDeals.value[deal.id];
};

const selectPage = selected => {
  selectedDeals.value = selected
    ? Object.fromEntries(
        deals.value.filter(deal => deal.revision).map(deal => [deal.id, deal])
      )
    : {};
};

const finishBulkEdit = ids => {
  ids.forEach(id => delete selectedDeals.value[id]);
  fetchDeals({ silent: true });
};

const handleCreate = () =>
  formRef.value?.open({
    pipelineId: activePipeline.value?.id,
    stageId: stageOptions.value[0]?.id,
  });

usePageCommands(() => [
  {
    id: 'new_deal',
    title: t('CRM.DEALS.NEW_DEAL'),
    run: handleCreate,
  },
  ...(selection.value.length
    ? [
        {
          id: 'edit_selected_deals',
          title: t('CRM.BULK.EDIT'),
          icon: 'i-lucide-pencil',
          run: () => bulkEditRef.value?.open(),
        },
      ]
    : []),
]);

const handleEdit = deal => formRef.value?.open({ deal });

const handleDelete = async deal => {
  try {
    await dealsStore.delete(deal.id);
    useAlert(t('CRM.DEALS.DELETE_SUCCESS'));
    if (deals.value.length === 0 && page.value > 1) {
      page.value -= 1;
      fetchDeals();
    }
  } catch (error) {
    useAlert(error.message || t('CRM.DEALS.DELETE_ERROR'));
  }
};

const handleRowClick = deal =>
  router.push(accountScopedRoute('crm_deal_detail_index', { dealId: deal.id }));

const previewRef = ref(null);
const handlePreview = deal => previewRef.value?.open(deal, deals.value);

const handleSubmit = async payload => {
  try {
    if (payload.id) {
      await dealsStore.update({ id: payload.id, ...payload });
      useAlert(t('CRM.FORM.UPDATE_SUCCESS'));
    } else {
      await dealsStore.create(payload);
      useAlert(t('CRM.FORM.CREATE_SUCCESS'));
    }
    formRef.value?.close();
    fetchDeals();
  } catch (error) {
    useAlert(error.message || t('CRM.FORM.SAVE_ERROR'));
  }
};

// Server-side filters reset pagination and refetch.
watch(
  () => [
    filters.pipelineId,
    filters.pipelineStageId,
    filters.status,
    filters.assigneeId,
    filters.contactId,
    filters.from,
    filters.to,
    filters.sort,
    filters.customFieldId,
    filters.customFieldValue,
  ],
  resetAndFetch
);

watch(() => filters.search, scheduleSearch);

// Coming back to the tab refetches the current page so new deals show up.
useCrmRefreshOnFocus(() => fetchDeals({ silent: true }));

onMounted(async () => {
  try {
    await pipelinesStore.ensureLoaded();
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
  }
  await fetchDeals();
});

onBeforeUnmount(() => clearTimeout(searchTimer));
</script>

<template>
  <ModulePageLayout
    :title="t('CRM.DEALS.TITLE')"
    :subtitle="t('CRM.DEALS.SUBTITLE')"
  >
    <template #actions>
      <Button
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CRM.DEALS.NEW_DEAL')"
        @click="handleCreate"
      />
    </template>

    <div class="flex flex-col h-full min-h-0">
      <div class="px-6 py-4 border-b border-n-weak">
        <SavedViews
          :key="accountId"
          class="mb-3"
          :filters="filters"
          :keys="VIEW_KEYS"
          :columns="columnKeys"
          @apply="applySavedView"
        />
        <DealFilters
          :filters="filters"
          :pipelines="pipelines"
          :stages="stageOptions"
          show-contact
          show-period
          @update:filters="handleFiltersUpdate"
          @clear="handleClear"
        />
        <RecordAttributeFilter
          :definitions="attributeDefinitions"
          :field-id="filters.customFieldId"
          :value="filters.customFieldValue"
          @apply="handleFiltersUpdate"
        />
        <RecordColumnPicker
          :catalog="columnCatalog"
          :columns="columnKeys"
          :defaults="defaultColumns"
          @save="savePersonalColumns"
        />
      </div>

      <DealBulkActions
        ref="bulkEditRef"
        :selection="selection"
        :pipelines="pipelines"
        @complete="finishBulkEdit"
        @clear="selectedDeals = {}"
      />

      <ListLoadError
        v-if="loadError && !isLoading"
        :error="loadError"
        class="flex-1"
        @retry="fetchDeals"
      />
      <div v-else-if="!isLoading && !deals.length" class="flex-1 min-h-0">
        <EmptyStateLayout
          :title="
            hasFilters
              ? t('GENERAL.EMPTY_FILTERED.TITLE')
              : t('CRM.DEALS.EMPTY')
          "
          :subtitle="
            hasFilters
              ? t('GENERAL.EMPTY_FILTERED.SUBTITLE')
              : t('CRM.DEALS.EMPTY_SUBTITLE')
          "
          :show-backdrop="false"
          :icon="hasFilters ? 'i-lucide-search-x' : 'i-lucide-handshake'"
          :steps="hasFilters ? [] : emptySteps"
        >
          <template #actions>
            <Button
              v-if="hasFilters"
              variant="faded"
              color="slate"
              icon="i-lucide-filter-x"
              :label="t('GENERAL.EMPTY_FILTERED.CLEAR')"
              @click="handleClear"
            />
            <template v-else>
              <Button
                color="blue"
                :label="t('CRM.DEALS.NEW_DEAL')"
                @click="handleCreate"
              />
            </template>
          </template>
        </EmptyStateLayout>
      </div>

      <DealsTable
        v-else
        class="flex-1 min-h-0"
        :deals="deals"
        :columns="tableColumns"
        :selected-ids="selectedIds"
        :is-loading="isLoading"
        :is-deleting="isDeleting"
        :can-delete="isAdmin"
        @row-click="handleRowClick"
        @preview="handlePreview"
        @edit="handleEdit"
        @delete="handleDelete"
        @select="selectDeal"
        @select-all="selectPage"
      />

      <PaginationFooter
        v-if="!isLoading && !loadError && meta.totalCount > CRM_DEALS_PER_PAGE"
        :current-page="page"
        :total-items="meta.totalCount"
        :items-per-page="CRM_DEALS_PER_PAGE"
        @update:current-page="handlePageChange"
      />
    </div>

    <DealFormDialog
      ref="formRef"
      :pipelines="pipelines"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
    <DealPreviewPanel ref="previewRef" />
  </ModulePageLayout>
</template>
