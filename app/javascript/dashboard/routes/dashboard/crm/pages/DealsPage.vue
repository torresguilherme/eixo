<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useAlert } from 'dashboard/composables';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { CRM_DEALS_PER_PAGE } from 'dashboard/helper/crm/constants';
import { filterDealsByPeriod } from 'dashboard/helper/crm/dealPeriodFilter';

import Button from 'dashboard/components-next/button/Button.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import CrmPageLayout from '../components/CrmPageLayout.vue';
import DealFilters from '../components/DealFilters.vue';
import DealsTable from '../components/DealsTable.vue';
import DealFormDialog from '../components/DealFormDialog.vue';

const router = useRouter();
const { t } = useI18n();
const { accountScopedRoute } = useAccount();
const { isAdmin } = useAdmin();

const pipelinesStore = useCrmPipelinesStore();
const dealsStore = useCrmDealsStore();

const formRef = ref(null);
const page = ref(1);

const filters = reactive({
  search: '',
  pipelineId: '',
  pipelineStageId: '',
  status: '',
  assigneeId: '',
  contactId: '',
  from: '',
  to: '',
});

const pipelines = computed(() => pipelinesStore.getPipelines);
const deals = computed(() => dealsStore.getDeals);
const meta = computed(() => dealsStore.getMeta);
const isLoading = computed(() => dealsStore.getUIFlags.fetchingList);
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

// The deals index has no `q` or date-range params, so name search and the
// period filter are applied to the currently loaded page.
const visibleDeals = computed(() => {
  const term = filters.search.trim().toLowerCase();
  const scoped = term
    ? deals.value.filter(deal =>
        [deal.name, deal.contact?.name, deal.contact?.email, deal.company?.name]
          .filter(Boolean)
          .join(' ')
          .toLowerCase()
          .includes(term)
      )
    : deals.value;

  return filterDealsByPeriod(scoped, { from: filters.from, to: filters.to });
});

const fetchDeals = async () => {
  try {
    await dealsStore.get({
      page: page.value,
      pipelineId: filters.pipelineId || undefined,
      pipelineStageId: filters.pipelineStageId || undefined,
      status: filters.status || undefined,
      assigneeId: filters.assigneeId || undefined,
      contactId: filters.contactId || undefined,
    });
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
  }
};

const handleFiltersUpdate = next => Object.assign(filters, next);

const handleClear = () => {
  Object.assign(filters, {
    search: '',
    pipelineId: '',
    pipelineStageId: '',
    status: '',
    assigneeId: '',
    contactId: '',
    from: '',
    to: '',
  });
  page.value = 1;
  fetchDeals();
};

const handlePageChange = newPage => {
  page.value = newPage;
  fetchDeals();
};

const handleCreate = () =>
  formRef.value?.open({
    pipelineId: activePipeline.value?.id,
    stageId: stageOptions.value[0]?.id,
  });

const handleEdit = deal => formRef.value?.open({ deal });

const handleDelete = async deal => {
  try {
    await dealsStore.delete(deal.id);
    useAlert(t('CRM.DEALS.DELETE_SUCCESS'));
    if (visibleDeals.value.length === 0 && page.value > 1) {
      page.value -= 1;
      fetchDeals();
    }
  } catch (error) {
    useAlert(error.message || t('CRM.DEALS.DELETE_ERROR'));
  }
};

const handleRowClick = deal =>
  router.push(accountScopedRoute('crm_deal_detail_index', { dealId: deal.id }));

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
  ],
  () => {
    page.value = 1;
    fetchDeals();
  }
);

onMounted(async () => {
  try {
    await pipelinesStore.ensureLoaded();
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
  }
  await fetchDeals();
});
</script>

<template>
  <CrmPageLayout
    :title="t('CRM.DEALS.TITLE')"
    :subtitle="t('CRM.DEALS.SUBTITLE')"
  >
    <template #actions>
      <Button
        color="blue"
        icon="i-lucide-plus"
        :label="t('CRM.DEALS.NEW_DEAL')"
        @click="handleCreate"
      />
    </template>

    <div class="flex flex-col h-full min-h-0">
      <div class="px-6 py-4 border-b border-n-weak">
        <DealFilters
          :filters="filters"
          :pipelines="pipelines"
          :stages="stageOptions"
          show-contact
          show-period
          @update:filters="handleFiltersUpdate"
          @clear="handleClear"
        />
      </div>

      <div v-if="!isLoading && !visibleDeals.length" class="flex-1 min-h-0">
        <EmptyStateLayout
          :title="t('CRM.DEALS.EMPTY')"
          :subtitle="t('CRM.DEALS.EMPTY_SUBTITLE')"
          :show-backdrop="false"
        >
          <template #actions>
            <Button
              color="blue"
              :label="t('CRM.DEALS.NEW_DEAL')"
              @click="handleCreate"
            />
          </template>
        </EmptyStateLayout>
      </div>

      <DealsTable
        v-else
        class="flex-1 min-h-0"
        :deals="visibleDeals"
        :is-loading="isLoading"
        :is-deleting="isDeleting"
        :can-delete="isAdmin"
        @row-click="handleRowClick"
        @edit="handleEdit"
        @delete="handleDelete"
      />

      <PaginationFooter
        v-if="meta.totalCount > CRM_DEALS_PER_PAGE"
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
  </CrmPageLayout>
</template>
