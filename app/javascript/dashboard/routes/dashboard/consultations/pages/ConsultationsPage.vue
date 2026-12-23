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
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import AgentsAPI from 'dashboard/api/agents';
import { useConsultationsStore } from 'dashboard/stores/consultations';
import {
  CONSULTATION_STATUS_OPTIONS,
  formatConsultationDateTime,
} from 'dashboard/helper/consultations/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';
import ConsultationStatusBadge from '../components/ConsultationStatusBadge.vue';
import ConsultationFormDialog from '../components/ConsultationFormDialog.vue';

const SEARCH_DEBOUNCE_MS = 300;
const CONSULTATIONS_PER_PAGE = 25;

const { t } = useI18n();
const { isAdmin } = useAdmin();

const consultationsStore = useConsultationsStore();

const formRef = ref(null);
const professionalOptions = ref([]);
let searchTimer = null;
const page = ref(1);

const filters = reactive({
  search: '',
  status: '',
  professionalId: '',
  startDate: '',
  endDate: '',
});

const consultations = computed(() => consultationsStore.getConsultations);
const meta = computed(() => consultationsStore.getMeta);
const uiFlags = computed(() => consultationsStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !consultations.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const statusOptions = computed(() => [
  { value: '', label: t('CONSULTATIONS.PAGE.STATUS_ALL') },
  ...CONSULTATION_STATUS_OPTIONS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  })),
]);

const professionalFilterOptions = computed(() => [
  { value: '', label: t('CONSULTATIONS.PAGE.PROFESSIONAL_ALL') },
  ...professionalOptions.value,
]);

const toProfessionalOption = agent => ({
  value: agent.id,
  label: agent.name || agent.available_name || agent.email,
});

const fetchProfessionals = async () => {
  try {
    const { data } = await AgentsAPI.get();
    professionalOptions.value = (data.payload || data || []).map(
      toProfessionalOption
    );
  } catch {
    professionalOptions.value = [];
  }
};

const filterParams = () => ({
  q: filters.search.trim() || undefined,
  status: filters.status || undefined,
  professional_id: filters.professionalId || undefined,
  start_date: filters.startDate || undefined,
  end_date: filters.endDate || undefined,
});

const fetchConsultations = async () => {
  try {
    await consultationsStore.get({ ...filterParams(), page: page.value });
  } catch (error) {
    useAlert(error.message || t('CONSULTATIONS.COMMON.GENERIC_ERROR'));
  }
};

const scheduleSearch = () => {
  clearTimeout(searchTimer);
  page.value = 1;
  searchTimer = setTimeout(fetchConsultations, SEARCH_DEBOUNCE_MS);
};

const handleFilterChange = () => {
  page.value = 1;
  fetchConsultations();
};

const handlePageChange = newPage => {
  page.value = newPage;
  fetchConsultations();
};

const handleCreate = () => formRef.value?.open();
const handleEdit = consultation => formRef.value?.open({ consultation });

const handleSubmit = async ({ payload, id }) => {
  try {
    if (id) {
      await consultationsStore.update(id, { consultation: payload });
      useAlert(t('CONSULTATIONS.PAGE.UPDATE_SUCCESS'));
    } else {
      await consultationsStore.create({ consultation: payload });
      useAlert(t('CONSULTATIONS.PAGE.CREATE_SUCCESS'));
    }
    formRef.value?.close();
    fetchConsultations();
  } catch (error) {
    useAlert(error.message || t('CONSULTATIONS.PAGE.SAVE_ERROR'));
  }
};

const handleDelete = async consultation => {
  try {
    await consultationsStore.delete(consultation.id);
    useAlert(t('CONSULTATIONS.PAGE.DELETE_SUCCESS'));
    fetchConsultations();
  } catch (error) {
    useAlert(error.message || t('CONSULTATIONS.PAGE.DELETE_ERROR'));
  }
};

watch(() => filters.search, scheduleSearch);
watch(() => [filters.startDate, filters.endDate], handleFilterChange);

onBeforeUnmount(() => clearTimeout(searchTimer));

onMounted(() => {
  fetchProfessionals();
  fetchConsultations();
});
</script>

<template>
  <ModulePageLayout
    :title="t('CONSULTATIONS.PAGE.TITLE')"
    :subtitle="t('CONSULTATIONS.PAGE.SUBTITLE')"
  >
    <template #actions>
      <Button
        size="sm"
        color="blue"
        icon="i-lucide-plus"
        :label="t('CONSULTATIONS.PAGE.NEW')"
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
              :placeholder="t('CONSULTATIONS.PAGE.SEARCH_PLACEHOLDER')"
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
            :aria-label="t('CONSULTATIONS.FORM.STATUS')"
            @update:model-value="handleFilterChange"
          />
          <Select
            v-model="filters.professionalId"
            size="sm"
            :options="professionalFilterOptions"
            :aria-label="t('CONSULTATIONS.FORM.PROFESSIONAL')"
            @update:model-value="handleFilterChange"
          />
          <Input
            v-model="filters.startDate"
            type="date"
            size="sm"
            :label="t('CONSULTATIONS.PAGE.FROM')"
          />
          <Input
            v-model="filters.endDate"
            type="date"
            size="sm"
            :label="t('CONSULTATIONS.PAGE.TO')"
          />
        </div>
      </div>

      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <EmptyStateLayout
        v-else-if="!consultations.length"
        :title="t('CONSULTATIONS.PAGE.EMPTY')"
        :subtitle="t('CONSULTATIONS.PAGE.EMPTY_SUBTITLE')"
        :show-backdrop="false"
      >
        <template #actions>
          <Button
            color="blue"
            :label="t('CONSULTATIONS.PAGE.NEW')"
            @click="handleCreate"
          />
        </template>
      </EmptyStateLayout>

      <div v-else class="flex-1 min-h-0 overflow-auto">
        <table class="w-full text-sm border-separate border-spacing-0">
          <thead class="sticky top-0 z-[1] bg-n-surface-1">
            <tr class="text-start text-n-slate-11">
              <th class="px-4 py-3 font-medium text-start">
                {{ t('CONSULTATIONS.COLUMNS.CONTACT') }}
              </th>
              <th class="px-4 py-3 font-medium text-start whitespace-nowrap">
                {{ t('CONSULTATIONS.COLUMNS.SCHEDULED_AT') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('CONSULTATIONS.COLUMNS.PROFESSIONAL') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('CONSULTATIONS.COLUMNS.STATUS') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
                {{ t('CONSULTATIONS.COLUMNS.NOTES') }}
              </th>
              <th class="w-24 px-4 py-3">
                {{ t('CONSULTATIONS.COLUMNS.ACTIONS') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="consultation in consultations"
              :key="consultation.id"
              class="group hover:bg-n-alpha-1"
            >
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12 line-clamp-1">
                  {{ consultation.contact?.name || '—' }}
                </span>
              </td>
              <td
                class="px-4 py-3 border-t border-n-weak whitespace-nowrap text-n-slate-12"
              >
                {{ formatConsultationDateTime(consultation.scheduledAt) }}
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{ consultation.professional?.name || '—' }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <ConsultationStatusBadge :status="consultation.status" />
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
                <span class="text-n-slate-11 line-clamp-1">
                  {{ consultation.notes || '—' }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <div
                  class="flex items-center justify-end gap-1 [@media(hover:hover)]:opacity-0 [@media(hover:hover)]:group-hover:opacity-100 [@media(hover:hover)]:focus-within:opacity-100"
                >
                  <Button
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-pencil"
                    :aria-label="t('CONSULTATIONS.COMMON.EDIT')"
                    @click="handleEdit(consultation)"
                  />
                  <ConfirmButton
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    confirm-color="ruby"
                    size="xs"
                    icon="i-lucide-trash-2"
                    :is-loading="isDeleting"
                    :aria-label="t('CONSULTATIONS.COMMON.DELETE')"
                    @click="handleDelete(consultation)"
                  />
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <PaginationFooter
        v-if="meta.count > CONSULTATIONS_PER_PAGE"
        :current-page="page"
        :total-items="meta.count"
        :items-per-page="CONSULTATIONS_PER_PAGE"
        @update:current-page="handlePageChange"
      />
    </div>

    <ConsultationFormDialog
      ref="formRef"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </ModulePageLayout>
</template>
