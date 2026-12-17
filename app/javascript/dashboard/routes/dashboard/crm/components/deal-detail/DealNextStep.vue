<script setup>
import { ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import camelcaseKeys from 'camelcase-keys';
import CrmTasksAPI from 'dashboard/api/crm/tasks';
import { useAlert } from 'dashboard/composables';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import { formatDealDateTime } from 'dashboard/helper/crm/dealFormatters';
import { useCrmDealsStore } from 'dashboard/stores/crm/deals';
import { useCrmTasksStore } from 'dashboard/stores/crm/tasks';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import TaskForm from '../tasks/TaskForm.vue';

const props = defineProps({
  dealId: { type: Number, required: true },
});

const { t } = useI18n();
const dealsStore = useCrmDealsStore();
const tasksStore = useCrmTasksStore();
const { run, isPending } = useAbortableRequest();
const nextTask = ref(null);
const editing = ref(false);
const saving = ref(false);
const loadFailed = ref(false);

const load = async () => {
  const dealId = props.dealId;
  loadFailed.value = false;
  try {
    const response = await run(signal =>
      CrmTasksAPI.get({ deal_id: dealId, status: 'open' }, { signal })
    );
    if (!response || dealId !== props.dealId) return;

    const { payload = [], meta = {} } = response.data;
    nextTask.value = payload.length
      ? camelcaseKeys(payload[0], { deep: true })
      : null;

    // Refresh the card as well, using the same task order as the board.
    const deal = dealsStore.getDealById(dealId);
    if (deal?.boardInsights) {
      dealsStore.upsertDeal({
        ...deal,
        boardInsights: {
          ...deal.boardInsights,
          nextTaskTitle: nextTask.value?.title,
          nextTaskDueAt: nextTask.value?.dueAt,
          openTasksCount: meta.count ?? payload.length,
        },
      });
    }
  } catch {
    if (dealId === props.dealId) loadFailed.value = true;
  }
};

const save = async changes => {
  const dealId = props.dealId;
  saving.value = true;
  try {
    await tasksStore.save(changes);
    if (dealId === props.dealId) {
      editing.value = false;
      await load();
    }
  } catch (error) {
    useAlert(error.message || t('CRM.TASKS.SAVE_ERROR'));
  } finally {
    saving.value = false;
  }
};

watch(
  () => props.dealId,
  () => {
    nextTask.value = null;
    editing.value = false;
    load();
  },
  { immediate: true }
);
</script>

<template>
  <section
    class="flex flex-col gap-3 p-4 border rounded-lg border-n-weak bg-n-surface-1"
  >
    <h3 class="mb-0 text-sm font-medium text-n-slate-12">
      {{ t('CRM.PREVIEW.NEXT_STEP') }}
    </h3>
    <div v-if="isPending" class="py-2">
      <Spinner />
    </div>
    <div v-else-if="loadFailed" class="flex flex-wrap items-center gap-2">
      <p class="mb-0 text-sm text-n-ruby-11" role="alert">
        {{ t('CRM.PREVIEW.TASK_LOAD_ERROR') }}
      </p>
      <Button
        size="sm"
        variant="ghost"
        :label="t('CRM.DEAL_DETAIL.COMMERCIAL.RETRY')"
        @click="load"
      />
    </div>
    <TaskForm
      v-else-if="editing"
      :task="nextTask"
      :deal-id="dealId"
      :is-submitting="saving"
      @submit="save"
      @cancel="editing = false"
    />
    <template v-else>
      <div v-if="nextTask" class="min-w-0">
        <p class="mb-1 text-sm font-medium break-words text-n-slate-12">
          {{ nextTask.title }}
        </p>
        <p
          class="mb-0 text-xs"
          :class="nextTask.overdue ? 'text-n-ruby-11' : 'text-n-slate-11'"
        >
          {{
            t(nextTask.overdue ? 'CRM.PREVIEW.OVERDUE' : 'CRM.TASKS.DUE', {
              time: formatDealDateTime(nextTask.dueAt),
            })
          }}
        </p>
      </div>
      <p v-else class="mb-0 text-sm text-n-slate-11">
        {{ t('CRM.PREVIEW.NO_NEXT_STEP') }}
      </p>
      <div class="flex flex-wrap gap-2">
        <Button
          v-if="nextTask"
          size="sm"
          variant="faded"
          icon="i-lucide-check"
          :label="t('CRM.TASKS.MARK_DONE')"
          :is-loading="saving"
          @click="save({ id: nextTask.id, completed: true })"
        />
        <Button
          size="sm"
          :variant="nextTask ? 'ghost' : 'faded'"
          :icon="nextTask ? 'i-lucide-calendar-clock' : 'i-lucide-plus'"
          :label="
            nextTask ? t('CRM.PREVIEW.EDIT_NEXT_STEP') : t('CRM.TASKS.ADD')
          "
          :disabled="saving"
          @click="editing = true"
        />
      </div>
    </template>
  </section>
</template>
