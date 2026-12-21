<script setup>
import { ref, computed, reactive, watch } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { useI18n } from 'vue-i18n';
import { usePageCommands } from 'dashboard/modules/command-bar/composables/usePageCommands';
import { useUISettings } from 'dashboard/composables/useUISettings';
import { useListLoad } from 'dashboard/composables/useListLoad';
import { useMapGetter } from 'dashboard/composables/store';
import { useRecordTableColumns } from 'dashboard/composables/crm/useRecordTableColumns';
import {
  customFieldColumns,
  formatFieldValue,
} from 'dashboard/helper/crm/tableColumns';
import { dynamicTime } from 'shared/helpers/timeHelper';
import { useAlert } from 'dashboard/composables';
import { debounce } from '@chatwoot/utils';
import { useCompaniesStore } from 'dashboard/stores/companies';
import { useCompaniesPaywall } from 'dashboard/composables/useCompaniesPaywall';
import Paywall from 'dashboard/components-next/captain/pageComponents/Paywall.vue';

import CompaniesListLayout from 'dashboard/components-next/Companies/CompaniesListLayout.vue';
import CompaniesCard from 'dashboard/components-next/Companies/CompaniesCard/CompaniesCard.vue';
import CompanyCreateDialog from 'dashboard/components-next/Companies/CompanyCreateDialog.vue';
import RecordAttributeFilter from 'dashboard/components-next/CustomAttributes/RecordAttributeFilter.vue';
import RecordColumnPicker from 'dashboard/components-next/table/RecordColumnPicker.vue';
import RecordTable from 'dashboard/components-next/table/RecordTable.vue';
import RecordTableLink from 'dashboard/components-next/table/RecordTableLink.vue';
import SavedViews from 'dashboard/components-next/table/SavedViews.vue';
import ListLoadError from 'dashboard/components-next/page/ListLoadError.vue';

const DEFAULT_SORT_FIELD = 'name';
const DEBOUNCE_DELAY = 300;

const companiesStore = useCompaniesStore();

const route = useRoute();
const router = useRouter();
const { t } = useI18n();

const { updateUISettings, uiSettings } = useUISettings();
const { load, isPending: isFetchingList, loadError } = useListLoad();
const definitions = useMapGetter('attributes/getCompanyAttributes');
const attributeFilter = ref({ customFieldId: '', customFieldValue: '' });
const defaultColumns = ['name', 'domain', 'contactsCount', 'lastActivityAt'];
const columnCatalog = computed(() => [
  { key: 'name', label: t('COMPANIES.SORT_BY.OPTIONS.NAME') },
  { key: 'domain', label: t('COMPANIES.SORT_BY.OPTIONS.DOMAIN') },
  {
    key: 'contactsCount',
    label: t('COMPANIES.SORT_BY.OPTIONS.CONTACTS_COUNT'),
  },
  {
    key: 'lastActivityAt',
    label: t('COMPANIES.SORT_BY.OPTIONS.LAST_ACTIVITY_AT'),
  },
  { key: 'description', label: t('COMPANIES.DETAIL.EDIT.DESCRIPTION') },
  ...customFieldColumns(definitions.value),
]);
const {
  keys: columnKeys,
  columns,
  isDefault: hasDefaultColumns,
  applyViewColumns,
  savePersonalColumns,
} = useRecordTableColumns('companies', columnCatalog, defaultColumns);

const companies = computed(() => companiesStore.getCompaniesList);
const meta = computed(() => companiesStore.getMeta);
const uiFlags = computed(() => companiesStore.getUIFlags);

const searchQuery = computed(() => route.query?.search || '');
const searchValue = ref(searchQuery.value);
const createCompanyDialogRef = ref(null);
const pageNumber = computed(() => Number(route.query?.page) || 1);

const parseSortSettings = (sortString = '') => {
  const hasDescending = sortString.startsWith('-');
  const sortField = hasDescending ? sortString.slice(1) : sortString;
  return {
    sort: sortField || DEFAULT_SORT_FIELD,
    order: hasDescending ? '-' : '',
  };
};

const { companies_sort_by: companySortBy = DEFAULT_SORT_FIELD } =
  uiSettings.value ?? {};
const { sort: initialSort, order: initialOrder } =
  parseSortSettings(companySortBy);

const sortState = reactive({
  activeSort: initialSort,
  activeOrdering: initialOrder,
});

const activeSort = computed(() => sortState.activeSort);
const activeOrdering = computed(() => sortState.activeOrdering);

const isCreatingCompany = computed(() => uiFlags.value.creatingItem);

const buildSortAttr = () =>
  `${sortState.activeOrdering}${sortState.activeSort}`;

const sortParam = computed(() => buildSortAttr());
const viewKeys = ['search', 'sort', 'customFieldId', 'customFieldValue'];
const viewFilters = computed(() => ({
  search: searchValue.value,
  sort: sortParam.value,
  ...attributeFilter.value,
}));

const updateURLParams = (page, search = '', sort = '') => {
  const query = {
    ...route.query,
    page: page.toString(),
  };

  if (search) {
    query.search = search;
  } else {
    delete query.search;
  }

  if (sort) {
    query.sort = sort;
  } else {
    delete query.sort;
  }

  router.replace({ query });
};

const fetchCompanies = async (page, search, sort) => {
  const currentPage = page ?? pageNumber.value;
  const currentSearch = search ?? searchQuery.value;
  const currentSort = sort ?? sortParam.value;

  // Only update URL if arguments were explicitly provided
  if (page !== undefined || search !== undefined || sort !== undefined) {
    updateURLParams(currentPage, currentSearch, currentSort);
  }

  const { customFieldId, customFieldValue } = attributeFilter.value;
  const params = {
    page: currentPage,
    sort: currentSort,
    ...(customFieldId && {
      custom_field_id: customFieldId,
      custom_field_value: customFieldValue,
    }),
  };
  await load(signal =>
    currentSearch
      ? companiesStore.search({ ...params, search: currentSearch }, { signal })
      : companiesStore.get(params, { signal })
  );
};

const applyAttributeFilter = filter => {
  attributeFilter.value = filter;
  fetchCompanies(1, searchValue.value);
};

const onSearch = debounce(query => {
  searchValue.value = query;
  fetchCompanies(1, query, sortParam.value);
}, DEBOUNCE_DELAY);

const onPageChange = page => {
  fetchCompanies(page, searchValue.value, sortParam.value);
};

const companyRoute = companyId => ({
  name: 'companies_dashboard_show',
  params: {
    accountId: route.params.accountId,
    companyId,
  },
});
const showCompany = companyId => router.push(companyRoute(companyId));

const companyColumn = (company, column) => {
  if (column.key === 'lastActivityAt' && company.lastActivityAt)
    return dynamicTime(company.lastActivityAt);
  return formatFieldValue(
    column.attributeKey
      ? company.customAttributes?.[column.attributeKey]
      : company[column.key]
  );
};

const applyView = (view, viewColumns) => {
  const { search, sort: sortBy, customFieldId, customFieldValue } = view;
  const { sort, order } = parseSortSettings(sortBy);
  Object.assign(sortState, { activeSort: sort, activeOrdering: order });
  searchValue.value = search;
  attributeFilter.value = { customFieldId, customFieldValue };
  applyViewColumns(viewColumns);
  fetchCompanies(1, search, buildSortAttr());
};

const openCreateCompanyDialog = () => {
  createCompanyDialogRef.value?.open();
};

const createCompany = async company => {
  try {
    const newCompany = await companiesStore.create(company);
    createCompanyDialogRef.value?.onSuccess();
    useAlert(t('COMPANIES.CREATE.MESSAGES.SUCCESS'));
    showCompany(newCompany.id);
  } catch {
    useAlert(t('COMPANIES.CREATE.MESSAGES.ERROR'));
  }
};

const handleSort = async ({ sort, order }) => {
  Object.assign(sortState, { activeSort: sort, activeOrdering: order });

  await updateUISettings({
    companies_sort_by: buildSortAttr(),
  });

  fetchCompanies(1, searchValue.value, buildSortAttr());
};

const { isReady, showPaywall } = useCompaniesPaywall();

usePageCommands(() =>
  isReady.value && !showPaywall.value
    ? [
        {
          id: 'new_company',
          title: t('COMPANIES.ACTIONS.CREATE'),
          run: openCreateCompanyDialog,
        },
      ]
    : []
);

const loadCompanies = () => {
  searchValue.value = searchQuery.value;

  if (!route.query.sort && sortParam.value !== DEFAULT_SORT_FIELD) {
    updateURLParams(pageNumber.value, searchQuery.value, sortParam.value);
  }

  fetchCompanies();
};

watch(
  [isReady, showPaywall, () => route.params.accountId],
  ([ready, paywalled, accountId], [, , previousAccountId]) => {
    if (accountId !== previousAccountId) {
      attributeFilter.value = { customFieldId: '', customFieldValue: '' };
    }
    if (ready && !paywalled) loadCompanies();
  },
  { immediate: true }
);
</script>

<template>
  <section
    v-if="showPaywall"
    class="flex flex-col w-full h-full px-6 overflow-y-auto bg-n-surface-1"
  >
    <h1
      class="w-full max-w-5xl py-6 mx-auto text-xl font-medium text-n-slate-12"
    >
      {{ t('COMPANIES.HEADER') }}
    </h1>
    <Paywall feature-prefix="COMPANIES" />
  </section>
  <CompaniesListLayout
    v-else
    :search-value="searchValue"
    :header-title="t('COMPANIES.HEADER')"
    :current-page="pageNumber"
    :total-items="Number(meta.totalCount || 0)"
    :active-sort="activeSort"
    :active-ordering="activeOrdering"
    :is-fetching-list="isFetchingList"
    :show-pagination-footer="!loadError && !!companies.length"
    @update:current-page="onPageChange"
    @update:sort="handleSort"
    @search="onSearch"
    @create="openCreateCompanyDialog"
  >
    <div v-if="isReady" class="flex flex-wrap items-center gap-2 mb-3">
      <SavedViews
        :key="route.params.accountId"
        type="company"
        :keys="viewKeys"
        :filters="viewFilters"
        :columns="columnKeys"
        @apply="applyView"
      />
      <RecordAttributeFilter
        :definitions="definitions"
        :field-id="attributeFilter.customFieldId"
        :value="attributeFilter.customFieldValue"
        @apply="applyAttributeFilter"
      />
      <RecordColumnPicker
        :catalog="columnCatalog"
        :columns="columnKeys"
        :defaults="defaultColumns"
        @save="savePersonalColumns"
      />
    </div>
    <ListLoadError
      v-if="loadError && !isFetchingList"
      :error="loadError"
      @retry="fetchCompanies()"
    />
    <div
      v-else-if="isFetchingList || !isReady"
      class="flex items-center justify-center p-8"
    >
      <span class="text-n-slate-11 text-base">{{
        t('COMPANIES.LOADING')
      }}</span>
    </div>
    <div
      v-else-if="companies.length === 0"
      class="flex items-center justify-center p-8"
    >
      <span class="text-n-slate-11 text-base">{{
        t('COMPANIES.EMPTY_STATE.TITLE')
      }}</span>
    </div>
    <RecordTable v-else-if="!hasDefaultColumns" :label="t('COMPANIES.HEADER')">
      <thead>
        <tr>
          <th
            v-for="column in columns"
            :key="column.key"
            class="text-start whitespace-nowrap"
          >
            {{ column.label }}
          </th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="company in companies" :key="company.id">
          <td v-for="column in columns" :key="column.key">
            <RecordTableLink
              v-if="column.key === 'name'"
              :to="companyRoute(company.id)"
              class="min-w-24"
            >
              {{ company.name }}
            </RecordTableLink>
            <span
              v-else
              class="block max-w-48 truncate text-n-slate-11"
              :title="companyColumn(company, column)"
            >
              {{ companyColumn(company, column) }}
            </span>
          </td>
        </tr>
      </tbody>
    </RecordTable>
    <div v-else class="divide-y divide-n-weak">
      <CompaniesCard
        v-for="company in companies"
        :id="company.id"
        :key="company.id"
        :name="company.name"
        :domain="company.domain"
        :contacts-count="company.contactsCount || 0"
        :avatar-url="company.avatarUrl"
        :last-activity-at="company.lastActivityAt"
        :description="company.description"
        :additional-attributes="company.additionalAttributes"
        @show-company="showCompany"
      />
    </div>
    <CompanyCreateDialog
      ref="createCompanyDialogRef"
      :is-loading="isCreatingCompany"
      @create="createCompany"
    />
  </CompaniesListLayout>
</template>
