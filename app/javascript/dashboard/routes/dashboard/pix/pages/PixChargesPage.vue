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
import { usePixChargesStore } from 'dashboard/stores/pix/charges';
import {
  PIX_STATUS_OPTIONS,
  formatPixCurrency,
  formatPixDateTime,
} from 'dashboard/helper/pix/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import PixStatusBadge from '../components/PixStatusBadge.vue';
import PixChargeFormDialog from '../components/PixChargeFormDialog.vue';
import PixReceiverSettingsDialog from '../components/PixReceiverSettingsDialog.vue';

const SEARCH_DEBOUNCE_MS = 300;
const CHARGES_PER_PAGE = 25;

const router = useRouter();
const { t } = useI18n();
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
const emptySteps = computed(() => [
  t('PIX.LIST.EMPTY_STEP_1'),
  t('PIX.LIST.EMPTY_STEP_2'),
  t('PIX.LIST.EMPTY_STEP_3'),
]);

const charges = computed(() => chargesStore.getCharges);
const meta = computed(() => chargesStore.getMeta);
const uiFlags = computed(() => chargesStore.getUIFlags);
const receiver = computed(() => chargesStore.getReceiver);
// No Pix key yet: the first step is the receiver, not a charge.
const needsReceiver = computed(() => !receiver.value?.pixKey);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !charges.value.length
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
const fetchCharges = async () => {
  try {
    await chargesStore.get({
      q: filters.search.trim() || undefined,
      status: filters.status || undefined,
      page: page.value,
    });
  } catch (error) {
    useAlert(error.message || t('PIX.COMMON.GENERIC_ERROR'));
  }
};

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
      <div class="px-6 py-4 border-b border-n-weak">
        <div class="flex flex-wrap items-end gap-3">
          <div class="flex flex-col gap-1 min-w-[14rem]">
            <Input
              v-model="filters.search"
              type="search"
              size="sm"
              :placeholder="t('PIX.LIST.SEARCH_PLACEHOLDER')"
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
            :aria-label="t('PIX.LIST.COLUMNS.STATUS')"
            @update:model-value="handleStatusChange"
          />
        </div>
      </div>

      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <EmptyStateLayout
        v-else-if="!charges.length"
        :title="
          hasFilters ? t('GENERAL.EMPTY_FILTERED.TITLE') : t('PIX.LIST.EMPTY')
        "
        :subtitle="
          hasFilters
            ? t('GENERAL.EMPTY_FILTERED.SUBTITLE')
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
          <template v-else>
            <Button
              color="blue"
              :label="t('PIX.LIST.NEW')"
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
                {{ t('PIX.LIST.COLUMNS.DESCRIPTION') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('PIX.LIST.COLUMNS.CONTACT') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('PIX.LIST.COLUMNS.STATUS') }}
              </th>
              <th class="px-4 py-3 font-medium text-end">
                {{ t('PIX.LIST.COLUMNS.AMOUNT') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
                {{ t('PIX.LIST.COLUMNS.EXPIRES_AT') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
                {{ t('PIX.LIST.COLUMNS.CREATED_AT') }}
              </th>
              <th class="w-24 px-4 py-3">
                {{ t('PIX.LIST.COLUMNS.ACTIONS') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="charge in charges"
              :key="charge.id"
              class="cursor-pointer group hover:bg-n-alpha-1"
              @click="handleRowClick(charge)"
            >
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12 line-clamp-1">
                  {{ charge.description || `#${charge.id}` }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{ charge.contact?.name || '—' }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <PixStatusBadge :status="charge.status" />
              </td>
              <td
                class="px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums text-n-slate-12"
              >
                {{ formatPixCurrency(charge.amount) }}
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
                <span class="text-n-slate-11">
                  {{
                    charge.expiresAt ? formatPixDateTime(charge.expiresAt) : '—'
                  }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
                <span class="text-n-slate-11">
                  {{ formatPixDateTime(charge.createdAt) }}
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
                    :aria-label="t('PIX.COMMON.EDIT')"
                    @click="handleEdit(charge)"
                  />
                  <ConfirmButton
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    confirm-color="ruby"
                    size="xs"
                    icon="i-lucide-trash-2"
                    :is-loading="isDeleting"
                    :aria-label="t('PIX.COMMON.DELETE')"
                    @click="handleDelete(charge)"
                  />
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <PaginationFooter
        v-if="meta.count > CHARGES_PER_PAGE"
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
