<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useCrmTasksStore } from 'dashboard/stores/crm/tasks';
import Button from 'dashboard/components-next/button/Button.vue';
import TaskList from '../tasks/TaskList.vue';
import TaskFormDialog from '../tasks/TaskFormDialog.vue';

const props = defineProps({
  dealId: { type: Number, required: true },
});

const { t } = useI18n();
const store = useCrmTasksStore();

const formRef = ref(null);
const tasks = computed(() =>
  store.getTasks.filter(task => task.dealId === props.dealId)
);
const isLoading = computed(() => store.getUIFlags.fetchingList);
const isSaving = computed(() => store.getUIFlags.savingItem);

const load = async () => {
  try {
    await store.get({ deal_id: props.dealId, status: 'all' });
  } catch (error) {
    useAlert(error.message || t('CRM.TASKS.SAVE_ERROR'));
  }
};

const run = async (action, successMessage) => {
  try {
    await action();
    if (successMessage) useAlert(successMessage);
  } catch (error) {
    useAlert(error.message || t('CRM.TASKS.SAVE_ERROR'));
  }
};

const handleSubmit = payload =>
  run(async () => {
    await store.save(payload);
    formRef.value?.close();
  }, t('CRM.TASKS.SAVED'));

const handleToggle = task =>
  run(() => store.setCompleted(task.id, !task.completedAt));

const handleDelete = task =>
  run(() => store.delete(task.id), t('CRM.TASKS.DELETED'));

watch(() => props.dealId, load);
onMounted(load);
</script>

<template>
  <section class="flex flex-col gap-3">
    <div class="flex items-center justify-end">
      <Button
        size="sm"
        icon="i-lucide-plus"
        :label="t('CRM.TASKS.ADD')"
        @click="formRef?.open({ dealId })"
      />
    </div>
    <TaskList
      v-if="tasks.length"
      :tasks="tasks"
      :show-deal="false"
      @toggle="handleToggle"
      @edit="task => formRef?.open({ task })"
      @delete="handleDelete"
    />
    <p v-else-if="!isLoading" class="mb-0 text-sm text-n-slate-11">
      {{ t('CRM.TASKS.EMPTY_SUBTITLE') }}
    </p>
    <TaskFormDialog
      ref="formRef"
      :is-submitting="isSaving"
      @submit="handleSubmit"
    />
  </section>
</template>
