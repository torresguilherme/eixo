<script setup>
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import RelationSelect from '../RelationSelect.vue';
import {
  defaultDueInput,
  fromLocalInput,
  toLocalInput,
} from 'dashboard/helper/crm/taskDates';

const props = defineProps({
  task: { type: Object, default: null },
  dealId: { type: [Number, String], default: '' },
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();

const form = reactive({
  title: '',
  description: '',
  dueAt: '',
  assigneeId: '',
});

const reset = () => {
  form.title = props.task?.title || '';
  form.description = props.task?.description || '';
  form.dueAt = props.task ? toLocalInput(props.task.dueAt) : defaultDueInput();
  form.assigneeId = props.task?.assigneeId || '';
};

watch(() => props.task, reset, { immediate: true });

const assigneeLabel = computed(() => props.task?.assignee?.name || '');
const titleError = computed(() =>
  form.title.trim() ? '' : t('CRM.TASKS.FORM.REQUIRED')
);
const dueError = computed(() =>
  form.dueAt ? '' : t('CRM.TASKS.FORM.REQUIRED')
);

const handleSubmit = () => {
  if (titleError.value || dueError.value) return;

  const payload = {
    id: props.task?.id,
    title: form.title.trim(),
    description: form.description,
    dueAt: fromLocalInput(form.dueAt),
  };
  // Leaving the assignee empty on a new task makes it the creator's.
  if (form.assigneeId) payload.assigneeId = form.assigneeId;
  if (!props.task && props.dealId) payload.dealId = props.dealId;
  emit('submit', payload);
};
</script>

<template>
  <form class="flex flex-col gap-4" @submit.prevent="handleSubmit">
    <Input
      v-model="form.title"
      :label="t('CRM.TASKS.FORM.TITLE')"
      :placeholder="t('CRM.TASKS.FORM.TITLE_PLACEHOLDER')"
      :message="titleError"
      :message-type="titleError ? 'error' : 'info'"
      autofocus
    />

    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
      <Input
        v-model="form.dueAt"
        type="datetime-local"
        :label="t('CRM.TASKS.FORM.DUE_AT')"
        :message="dueError"
        :message-type="dueError ? 'error' : 'info'"
      />
      <label class="flex flex-col gap-1">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.TASKS.FORM.ASSIGNEE') }}
        </span>
        <RelationSelect
          v-model="form.assigneeId"
          kind="assignee"
          :label="assigneeLabel"
          :placeholder="t('CRM.TASKS.FORM.ASSIGNEE')"
        />
      </label>
    </div>

    <TextArea
      v-model="form.description"
      :label="t('CRM.TASKS.FORM.DESCRIPTION')"
      :max-length="5000"
    />

    <div class="flex items-center justify-end gap-2">
      <Button
        type="button"
        variant="outline"
        color="slate"
        :label="t('CRM.TASKS.FORM.CANCEL')"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        color="blue"
        :label="t('CRM.TASKS.FORM.SAVE')"
        :is-loading="isSubmitting"
        :disabled="Boolean(titleError || dueError)"
      />
    </div>
  </form>
</template>
