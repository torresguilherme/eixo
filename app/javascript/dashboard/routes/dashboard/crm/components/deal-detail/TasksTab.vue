<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import camelcaseKeys from 'camelcase-keys';
import { useAlert } from 'dashboard/composables';
import { useCrmRelationOptions } from 'dashboard/composables/crm/useCrmRelationOptions';
import CrmDealTasksAPI from 'dashboard/api/crm/tasks';
import { CRM_TASK_STATUSES } from 'dashboard/helper/crm/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import DurationInput from 'dashboard/components-next/input/DurationInput.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

const props = defineProps({
  dealId: { type: [Number, String], required: true },
});

const { t } = useI18n();
const { loadOptions } = useCrmRelationOptions();

const tasks = ref([]);
const agentOptions = ref([]);
const assigneeId = ref(null);
const dueInMinutes = ref(null);
const uiFlags = ref({ fetching: false, creating: false, updatingId: null });

const draft = ref({ title: '', notes: '' });

const hasTasks = computed(() => tasks.value.length > 0);

const formatDueAt = task =>
  task.dueAt ? new Date(task.dueAt * 1000).toLocaleString() : null;

const fetchTasks = async () => {
  uiFlags.value = { ...uiFlags.value, fetching: true };
  try {
    const { data } = await CrmDealTasksAPI.get(props.dealId);
    tasks.value = camelcaseKeys(data.payload || [], { deep: true });
  } catch {
    useAlert(t('CRM.COMMON.GENERIC_ERROR'));
  } finally {
    uiFlags.value = { ...uiFlags.value, fetching: false };
  }
};

const fetchAgents = async () => {
  agentOptions.value = await loadOptions('assignee');
};

const resetDraft = () => {
  draft.value = { title: '', notes: '' };
  assigneeId.value = null;
  dueInMinutes.value = null;
};

const handleCreate = async () => {
  if (!draft.value.title.trim()) {
    useAlert(t('CRM.DEAL_DETAIL.TASKS.INVALID_TITLE'));
    return;
  }

  uiFlags.value = { ...uiFlags.value, creating: true };
  try {
    await CrmDealTasksAPI.create(props.dealId, {
      task: {
        title: draft.value.title,
        notes: draft.value.notes,
        assignee_id: assigneeId.value,
        due_at: dueInMinutes.value
          ? new Date(Date.now() + dueInMinutes.value * 60000).toISOString()
          : null,
      },
    });
    resetDraft();
    await fetchTasks();
  } catch (error) {
    useAlert(
      error?.response?.data?.message || t('CRM.DEAL_DETAIL.TASKS.CREATE_ERROR')
    );
  } finally {
    uiFlags.value = { ...uiFlags.value, creating: false };
  }
};

const toggleStatus = async task => {
  uiFlags.value = { ...uiFlags.value, updatingId: task.id };
  try {
    if (task.status === CRM_TASK_STATUSES.DONE) {
      await CrmDealTasksAPI.reopen(props.dealId, task.id);
    } else {
      await CrmDealTasksAPI.complete(props.dealId, task.id);
    }
    await fetchTasks();
  } catch (error) {
    useAlert(
      error?.response?.data?.message || t('CRM.DEAL_DETAIL.TASKS.UPDATE_ERROR')
    );
  } finally {
    uiFlags.value = { ...uiFlags.value, updatingId: null };
  }
};

onMounted(() => {
  fetchTasks();
  fetchAgents();
});
</script>

<template>
  <section class="p-6 border rounded-xl border-n-weak bg-n-solid-1">
    <div class="flex flex-col gap-4">
      <h3 class="mb-0 text-base font-medium text-n-slate-12">
        {{ t('CRM.DEAL_DETAIL.TASKS.TITLE') }}
      </h3>

      <div class="flex flex-col gap-3 p-4 border rounded-lg border-n-weak">
        <Input
          v-model="draft.title"
          size="sm"
          :label="t('CRM.DEAL_DETAIL.TASKS.TASK_TITLE')"
          :placeholder="t('CRM.DEAL_DETAIL.TASKS.TASK_TITLE_PLACEHOLDER')"
        />
        <TextArea
          v-model="draft.notes"
          :label="t('CRM.DEAL_DETAIL.TASKS.NOTES')"
          :placeholder="t('CRM.DEAL_DETAIL.TASKS.NOTES_PLACEHOLDER')"
        />
        <div class="flex flex-wrap items-end gap-3">
          <div class="flex flex-col gap-1">
            <span class="text-sm text-n-slate-11">
              {{ t('CRM.DEAL_DETAIL.TASKS.DUE_IN') }}
            </span>
            <DurationInput v-model="dueInMinutes" />
          </div>
          <div class="flex flex-col gap-1 min-w-48">
            <span class="text-sm text-n-slate-11">
              {{ t('CRM.DEAL_DETAIL.TASKS.ASSIGNEE') }}
            </span>
            <Select
              v-model="assigneeId"
              :options="agentOptions"
              :placeholder="t('CRM.DEAL_DETAIL.TASKS.ASSIGNEE_PLACEHOLDER')"
            />
          </div>
          <Button
            color="blue"
            size="sm"
            icon="i-lucide-plus"
            :label="t('CRM.DEAL_DETAIL.TASKS.ADD')"
            :is-loading="uiFlags.creating"
            @click="handleCreate"
          />
        </div>
      </div>

      <div v-if="uiFlags.fetching" class="flex justify-center py-8">
        <Spinner />
      </div>

      <p
        v-else-if="!hasTasks"
        class="py-8 mb-0 text-sm text-center text-n-slate-11"
      >
        {{ t('CRM.DEAL_DETAIL.TASKS.EMPTY') }}
      </p>

      <ul v-else class="flex flex-col gap-2 m-0 list-none">
        <li
          v-for="task in tasks"
          :key="task.id"
          class="flex items-center justify-between gap-3 px-3 py-2 border rounded-lg border-n-weak"
        >
          <div class="flex flex-col min-w-0">
            <span
              class="text-sm truncate text-n-slate-12"
              :class="{
                'line-through text-n-slate-10': task.status === 'done',
              }"
            >
              {{ task.title }}
            </span>
            <span class="text-xs text-n-slate-11">
              <template v-if="task.assignee">
                {{ task.assignee.name }}
              </template>
              <template v-if="task.dueAt">
                {{ t('CRM.DEAL_DETAIL.TASKS.DUE_AT') }} {{ formatDueAt(task) }}
              </template>
            </span>
          </div>
          <Button
            :color="task.status === 'done' ? 'slate' : 'teal'"
            variant="faded"
            size="xs"
            :icon="
              task.status === 'done' ? 'i-lucide-rotate-ccw' : 'i-lucide-check'
            "
            :label="
              task.status === 'done'
                ? t('CRM.DEAL_DETAIL.TASKS.REOPEN')
                : t('CRM.DEAL_DETAIL.TASKS.COMPLETE')
            "
            :is-loading="uiFlags.updatingId === task.id"
            @click="toggleStatus(task)"
          />
        </li>
      </ul>
    </div>
  </section>
</template>
