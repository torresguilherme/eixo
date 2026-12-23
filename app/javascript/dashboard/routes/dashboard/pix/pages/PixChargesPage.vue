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
import { usePixChargesStore } from 'dashboard/stores/pix/charges';
import {
  PIX_STATUS_OPTIONS,
  formatPixCurrency,
  formatPixDateTime,
} from 'dashboard/helper/pix/constants';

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
import PixStatusBadge from '../components/PixStatusBadge.vue';
import PixChargeFormDialog from '../components/PixChargeFormDialog.vue';
import PixReceiverSettingsDialog from '../components/PixReceiverSettingsDialog.vue';

const SEARCH_DEBOUNCE_MS = 300;
const CHARGES_PER_PAGE = 25;

const router = useRouter();
const { t } = useI18n();
const { isPending: isLoading, loadError, load } = useListLoad();
const { accountScopedRoute } = useAccount();
const { isAdmin } = useAdmin();

const chargesStore = usePixChargesStore();

const formRef = ref(null);
const receiverSettingsRef = ref(null);
let searchTimer = null;
const page = ref(1);

const filters = reactive({ search: '', status: '' });

// With a filter on, an empty list means "nothing matches", not "nothing yet".
const hasFilters = computed(() => Object.values(filters).some(Boolean));

const charges = computed(() => chargesStore.getCharges);
const meta = computed(() => chargesStore.getMeta);
const uiFlags = computed(() => chargesStore.getUIFlags);
const receiver = computed(() => chargesStore.getReceiver);
// No Pix key yet: the first step is the receiver, not a charge.
const needsReceiver = computed(() => !receiver.value?.pixKey);
// A member cannot set up the receiver, so the "add your key" step and the
// create button are for administrators; members get who to ask instead.
const memberWithoutReceiver = computed(
  () => !isAdmin.value && needsReceiver.value
);
const emptySteps = computed(() =>
  memberWithoutReceiver.value
    ? []
    : [
        t('PIX.LIST.EMPTY_STEP_1'),
        t('PIX.LIST.EMPTY_STEP_2'),
        t('PIX.LIST.EMPTY_STEP_3'),
      ]
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const statusOptions = computed(() => [
  { value: '', label: t('PIX.LIST.STATUS_ALL') },
  ...PIX_STATUS_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  })),
]);

// Search and filters are applied server side by the pix charges endpoint.
const fetchCharges = () =>
  load(signal =>
    chargesStore.get(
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
  searchTimer = setTimeout(fetchCharges, SEARCH_DEBOUNCE_MS);
};

const handleStatusChange = () => {
  page.value = 1;
  fetchCharges();
};

const handlePageChange = newPage => {
  page.value = newPage;
  fetchCharges();
};

const handleCreate = () => formRef.value?.open();
const handleEdit = charge => formRef.value?.open({ charge });

const handleRowClick = charge =>
  router.push(accountScopedRoute('pix_detail_index', { chargeId: charge.id }));

const handleSubmit = async ({ payload, isEdit, id }) => {
  try {
    if (isEdit) {
      await chargesStore.update(id, { pix_charge: payload });
      useAlert(t('PIX.LIST.UPDATE_SUCCESS'));
    } else {
      await chargesStore.create({ pix_charge: payload });
      useAlert(t('PIX.LIST.CREATE_SUCCESS'));
    }
    formRef.value?.close();
    fetchCharges();
  } catch (error) {
    useAlert(error.message || t('PIX.LIST.SAVE_ERROR'));
  }
};

const handleDelete = async charge => {
  try {
    await chargesStore.delete(charge.id);
    useAlert(t('PIX.LIST.DELETE_SUCCESS'));
    fetchCharges();
  } catch (error) {
    useAlert(error.message || t('PIX.LIST.DELETE_ERROR'));
  }
};

const openReceiverSettings = () => receiverSettingsRef.value?.open();

watch(() => filters.search, scheduleSearch);

onBeforeUnmount(() => clearTimeout(searchTimer));

onMounted(() => {
  fetchCharges();
  chargesStore.fetchReceiver();
});

const clearFilters = () => {
  Object.assign(filters, { search: '', status: '' });
  fetchCharges();
};
</script>

<template>
  <ModulePageLayout
    :title="t('PIX.LIST.TITLE')"
    :subtitle="t('PIX.LIST.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        size="sm"
        variant="outline"
        color="slate"
        icon="i-lucide-settings"
        :label="t('PIX.SETTINGS.OPEN')"
        @click="openReceiverSettings"
      />
      <Button
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('PIX.LIST.NEW')"
        @click="handleCreate"
      />
    </template>

    <div class="flex flex-col h-full min-h-0">
      <ModuleToolbar>
        <ModuleSearchField
          v-model="filters.search"
          :label="t('PIX.LIST.SEARCH_PLACEHOLDER')"
          :placeholder="t('PIX.LIST.SEARCH_PLACEHOLDER')"
          class="w-full sm:w-64"
        />
        <Select
          v-model="filters.status"
          size="sm"
          :options="statusOptions"
          :aria-label="t('PIX.LIST.COLUMNS.STATUS')"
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
        @retry="fetchCharges"
      />
      <EmptyStateLayout
        v-else-if="!charges.length"
        :title="
          hasFilters ? t('GENERAL.EMPTY_FILTERED.TITLE') : t('PIX.LIST.EMPTY')
        "
        :subtitle="
          hasFilters
            ? t('GENERAL.EMPTY_FILTERED.SUBTITLE')
            : memberWithoutReceiver
              ? t('PIX.LIST.EMPTY_MEMBER_NO_RECEIVER')
              : needsReceiver && isAdmin
                ? t('PIX.LIST.EMPTY_NO_RECEIVER')
                : t('PIX.LIST.EMPTY_SUBTITLE')
        "
        :show-backdrop="false"
        :icon="hasFilters ? 'i-lucide-search-x' : 'i-lucide-qr-code'"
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
          <template v-else-if="needsReceiver && isAdmin">
            <Button
              color="blue"
              icon="i-lucide-settings-2"
              :label="t('PIX.LIST.SETUP_RECEIVER')"
              @click="openReceiverSettings"
            />
          </template>
          <template v-else-if="!memberWithoutReceiver">
            <Button
              color="blue"
              :label="t('PIX.LIST.NEW')"
              @click="handleCreate"
            />
          </template>
        </template>
      </EmptyStateLayout>

      <RecordTable v-else :label="t('PIX.LIST.TITLE')" class="flex-1 min-h-0">
        <thead>
          <tr>
            <th class="text-start">
              {{ t('PIX.LIST.COLUMNS.DESCRIPTION') }}
            </th>
            <th class="hidden text-start lg:table-cell">
              {{ t('PIX.LIST.COLUMNS.CONTACT') }}
            </th>
            <th class="text-start">
              {{ t('PIX.LIST.COLUMNS.STATUS') }}
            </th>
            <th class="text-end">
              {{ t('PIX.LIST.COLUMNS.AMOUNT') }}
            </th>
            <th class="hidden text-start xl:table-cell">
              {{ t('PIX.LIST.COLUMNS.EXPIRES_AT') }}
            </th>
            <th class="hidden text-start xl:table-cell">
              {{ t('PIX.LIST.COLUMNS.CREATED_AT') }}
            </th>
            <th class="w-24">
              {{ t('PIX.LIST.COLUMNS.ACTIONS') }}
            </th>
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="charge in charges"
            :key="charge.id"
            class="cursor-pointer"
            @click="handleRowClick(charge)"
          >
            <td class="min-w-28">
              <RecordTableLink
                :to="
                  accountScopedRoute('pix_detail_index', {
                    chargeId: charge.id,
                  })
                "
              >
                {{ charge.description || `#${charge.id}` }}
              </RecordTableLink>
            </td>
            <td class="hidden lg:table-cell">
              <span class="text-n-slate-11">
                {{ charge.contact?.name || '—' }}
              </span>
            </td>
            <td>
              <PixStatusBadge :status="charge.status" />
            </td>
            <td class="text-end whitespace-nowrap tabular-nums text-n-slate-12">
              {{ formatPixCurrency(charge.amount) }}
            </td>
            <td class="hidden xl:table-cell">
              <span class="text-n-slate-11">
                {{
                  charge.expiresAt ? formatPixDateTime(charge.expiresAt) : '—'
                }}
              </span>
            </td>
            <td class="hidden xl:table-cell">
              <span class="text-n-slate-11">
                {{ formatPixDateTime(charge.createdAt) }}
              </span>
            </td>
            <td>
              <RecordTableActions>
                <Button
                  variant="ghost"
                  color="slate"
                  size="xs"
                  icon="i-lucide-pencil"
                  :aria-label="t('PIX.COMMON.EDIT')"
                  @click="handleEdit(charge)"
                />
                <ConfirmButton
                  v-if="isAdmin && charge.status !== 'paid'"
                  variant="ghost"
                  color="slate"
                  confirm-color="ruby"
                  size="xs"
                  icon="i-lucide-trash-2"
                  :is-loading="isDeleting"
                  :aria-label="t('PIX.COMMON.DELETE')"
                  @click="handleDelete(charge)"
                />
              </RecordTableActions>
            </td>
          </tr>
        </tbody>
      </RecordTable>

      <PaginationFooter
        v-if="!isLoading && !loadError && meta.count > CHARGES_PER_PAGE"
        :current-page="page"
        :total-items="meta.count"
        :items-per-page="CHARGES_PER_PAGE"
        @update:current-page="handlePageChange"
      />
    </div>

    <PixChargeFormDialog
      ref="formRef"
      :is-submitting="isSubmitting"
      :receiver="receiver"
      @submit="handleSubmit"
    />

    <PixReceiverSettingsDialog ref="receiverSettingsRef" />
  </ModulePageLayout>
</template>
