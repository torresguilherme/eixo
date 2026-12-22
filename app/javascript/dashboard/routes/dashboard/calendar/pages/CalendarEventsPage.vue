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
import { useOpenNewFromQuery } from 'dashboard/composables/useOpenNewFromQuery';
import { useAdmin } from 'dashboard/composables/useAdmin';
import AgentsAPI from 'dashboard/api/agents';
import { useCalendarEventsStore } from 'dashboard/stores/calendar/events';
import {
  CALENDAR_EVENT_KINDS,
  CALENDAR_EVENT_STATUSES,
  formatCalendarDateTime,
  formatCalendarDuration,
} from 'dashboard/helper/calendar/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';

import CalendarPageLayout from '../components/CalendarPageLayout.vue';
import CalendarEventKindBadge from '../components/CalendarEventKindBadge.vue';
import CalendarEventStatusBadge from '../components/CalendarEventStatusBadge.vue';
import CalendarSyncBadge from '../components/CalendarSyncBadge.vue';
import CalendarEventFormDialog from '../components/CalendarEventFormDialog.vue';

const SEARCH_DEBOUNCE_MS = 300;
const EVENTS_PER_PAGE = 25;

const { t } = useI18n();
const { isAdmin } = useAdmin();

const eventsStore = useCalendarEventsStore();

const formRef = ref(null);
const agentOptions = ref([]);
let searchTimer = null;
const page = ref(1);

const filters = reactive({
  search: '',
  kind: '',
  status: '',
  assignedToId: '',
  startDate: '',
  endDate: '',
});

const events = computed(() => eventsStore.getEvents);
const meta = computed(() => eventsStore.getMeta);
const uiFlags = computed(() => eventsStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !events.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSyncing = computed(() => uiFlags.value.syncingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const kindOptions = computed(() => [
  { value: '', label: t('CALENDAR.EVENTS.KIND_ALL') },
  ...CALENDAR_EVENT_KINDS.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  })),
]);

const statusOptions = computed(() => [
  { value: '', label: t('CALENDAR.EVENTS.STATUS_ALL') },
  ...CALENDAR_EVENT_STATUSES.map(option => ({
    value: option.value,
    label: t(option.labelKey),
  })),
]);

const agentFilterOptions = computed(() => [
  { value: '', label: t('CALENDAR.EVENTS.AGENT_ALL') },
  ...agentOptions.value,
]);

const toAgentOption = agent => ({
  value: agent.id,
  label: agent.name || agent.available_name || agent.email,
});

const fetchAgents = async () => {
  try {
    const { data } = await AgentsAPI.get();
    agentOptions.value = (data.payload || data || []).map(toAgentOption);
  } catch {
    agentOptions.value = [];
  }
};

const filterParams = () => ({
  q: filters.search.trim() || undefined,
  kind: filters.kind || undefined,
  status: filters.status || undefined,
  assigned_to_id: filters.assignedToId || undefined,
  start_date: filters.startDate || undefined,
  end_date: filters.endDate || undefined,
});

const fetchEvents = async () => {
  try {
    await eventsStore.get({ ...filterParams(), page: page.value });
  } catch (error) {
    useAlert(error.message || t('CALENDAR.COMMON.GENERIC_ERROR'));
  }
};

const scheduleSearch = () => {
  clearTimeout(searchTimer);
  page.value = 1;
  searchTimer = setTimeout(fetchEvents, SEARCH_DEBOUNCE_MS);
};

const handleFilterChange = () => {
  page.value = 1;
  fetchEvents();
};

const handlePageChange = newPage => {
  page.value = newPage;
  fetchEvents();
};

const handleCreate = () => formRef.value?.open();
const handleEdit = event => formRef.value?.open({ event });

useOpenNewFromQuery(handleCreate);

const handleSubmit = async ({ payload, id }) => {
  try {
    if (id) {
      await eventsStore.update(id, { calendar_event: payload });
      useAlert(t('CALENDAR.EVENTS.UPDATE_SUCCESS'));
    } else {
      await eventsStore.create({ calendar_event: payload });
      useAlert(t('CALENDAR.EVENTS.CREATE_SUCCESS'));
    }
    formRef.value?.close();
    fetchEvents();
  } catch (error) {
    useAlert(error.message || t('CALENDAR.EVENTS.SAVE_ERROR'));
  }
};

const handleDelete = async event => {
  try {
    await eventsStore.delete(event.id);
    useAlert(t('CALENDAR.EVENTS.DELETE_SUCCESS'));
    fetchEvents();
  } catch (error) {
    useAlert(error.message || t('CALENDAR.EVENTS.DELETE_ERROR'));
  }
};

const handleSync = async event => {
  try {
    await eventsStore.sync(event.id);
    useAlert(t('CALENDAR.EVENTS.SYNC.SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('CALENDAR.EVENTS.SYNC.ERROR'));
  }
};

watch(() => filters.search, scheduleSearch);
watch(() => [filters.startDate, filters.endDate], handleFilterChange);

onBeforeUnmount(() => clearTimeout(searchTimer));

onMounted(() => {
  fetchAgents();
  fetchEvents();
});
</script>

<template>
  <CalendarPageLayout
    :overline="t('CALENDAR.NAV.TITLE')"
    :title="t('CALENDAR.EVENTS.TITLE')"
    :subtitle="t('CALENDAR.EVENTS.SUBTITLE')"
  >
    <template #actions>
      <Button
        color="blue"
        icon="i-lucide-plus"
        :label="t('CALENDAR.EVENTS.NEW')"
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
              :placeholder="t('CALENDAR.EVENTS.SEARCH_PLACEHOLDER')"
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
            v-model="filters.kind"
            :options="kindOptions"
            :aria-label="t('CALENDAR.EVENTS.FILTER_KIND')"
            @update:model-value="handleFilterChange"
          />
          <Select
            v-model="filters.status"
            :options="statusOptions"
            :aria-label="t('CALENDAR.EVENTS.FILTER_STATUS')"
            @update:model-value="handleFilterChange"
          />
          <Select
            v-model="filters.assignedToId"
            :options="agentFilterOptions"
            :aria-label="t('CALENDAR.EVENTS.FILTER_AGENT')"
            @update:model-value="handleFilterChange"
          />
          <Input
            v-model="filters.startDate"
            type="date"
            size="sm"
            :label="t('CALENDAR.EVENTS.FROM')"
          />
          <Input
            v-model="filters.endDate"
            type="date"
            size="sm"
            :label="t('CALENDAR.EVENTS.TO')"
          />
        </div>
      </div>

      <div v-if="isLoading" class="flex items-center justify-center flex-1">
        <Spinner />
      </div>

      <EmptyStateLayout
        v-else-if="!events.length"
        :title="t('CALENDAR.EVENTS.EMPTY')"
        :subtitle="t('CALENDAR.EVENTS.EMPTY_SUBTITLE')"
        :show-backdrop="false"
      >
        <template #actions>
          <Button
            color="blue"
            :label="t('CALENDAR.EVENTS.NEW')"
            @click="handleCreate"
          />
        </template>
      </EmptyStateLayout>

      <div v-else class="flex-1 min-h-0 overflow-auto">
        <table class="w-full text-sm border-separate border-spacing-0">
          <thead class="sticky top-0 z-[1] bg-n-surface-1">
            <tr class="text-start text-n-slate-11">
              <th class="px-4 py-3 font-medium text-start">
                {{ t('CALENDAR.EVENTS.COLUMNS.TITLE') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('CALENDAR.EVENTS.COLUMNS.KIND') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('CALENDAR.EVENTS.COLUMNS.STATUS') }}
              </th>
              <th class="px-4 py-3 font-medium text-start">
                {{ t('CALENDAR.EVENTS.COLUMNS.STARTS_AT') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('CALENDAR.EVENTS.COLUMNS.DURATION') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
                {{ t('CALENDAR.EVENTS.COLUMNS.ASSIGNED_TO') }}
              </th>
              <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
                {{ t('CALENDAR.EVENTS.COLUMNS.SYNC') }}
              </th>
              <th class="w-28 px-4 py-3">
                {{ t('CALENDAR.EVENTS.COLUMNS.ACTIONS') }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="event in events"
              :key="event.id"
              class="group hover:bg-n-alpha-1"
            >
              <td class="px-4 py-3 border-t border-n-weak">
                <span class="font-medium text-n-slate-12 line-clamp-1">
                  {{ event.title }}
                </span>
                <span
                  v-if="event.contact || event.deal"
                  class="block text-xs text-n-slate-11 line-clamp-1"
                >
                  {{ event.contact?.name || event.deal?.name || '' }}
                </span>
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <CalendarEventKindBadge :kind="event.kind" />
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <CalendarEventStatusBadge :status="event.status" />
              </td>
              <td
                class="px-4 py-3 border-t border-n-weak whitespace-nowrap text-n-slate-12"
              >
                {{ formatCalendarDateTime(event.startsAt) }}
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{ formatCalendarDuration(event.durationMinutes) }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
                <span class="text-n-slate-11">
                  {{ event.assignedTo?.name || '—' }}
                </span>
              </td>
              <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
                <CalendarSyncBadge :event="event" />
              </td>
              <td class="px-4 py-3 border-t border-n-weak">
                <div
                  class="flex items-center justify-end gap-1 [@media(hover:hover)]:opacity-0 [@media(hover:hover)]:group-hover:opacity-100 [@media(hover:hover)]:focus-within:opacity-100"
                >
                  <Button
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-refresh-cw"
                    :is-loading="isSyncing"
                    :aria-label="t('CALENDAR.EVENTS.SYNC.NOW')"
                    @click="handleSync(event)"
                  />
                  <Button
                    variant="ghost"
                    color="slate"
                    size="xs"
                    icon="i-lucide-pencil"
                    :aria-label="t('CALENDAR.COMMON.EDIT')"
                    @click="handleEdit(event)"
                  />
                  <ConfirmButton
                    v-if="isAdmin"
                    variant="ghost"
                    color="slate"
                    confirm-color="ruby"
                    size="xs"
                    icon="i-lucide-trash-2"
                    :is-loading="isDeleting"
                    :aria-label="t('CALENDAR.COMMON.DELETE')"
                    @click="handleDelete(event)"
                  />
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <PaginationFooter
        v-if="meta.count > EVENTS_PER_PAGE"
        :current-page="page"
        :total-items="meta.count"
        :items-per-page="EVENTS_PER_PAGE"
        @update:current-page="handlePageChange"
      />
    </div>

    <CalendarEventFormDialog
      ref="formRef"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </CalendarPageLayout>
</template>
