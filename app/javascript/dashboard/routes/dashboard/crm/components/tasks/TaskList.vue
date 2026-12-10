<script setup>
import { useI18n } from 'vue-i18n';
import { useAccount } from 'dashboard/composables/useAccount';
import { messageStamp } from 'shared/helpers/timeHelper';
import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';

defineProps({
  tasks: { type: Array, default: () => [] },
  showDeal: { type: Boolean, default: true },
});

const emit = defineEmits(['toggle', 'edit', 'delete']);

const { t } = useI18n();
const { accountScopedRoute } = useAccount();

const stamp = time => messageStamp(time, 'LLL d, h:mm a');

const dueLabel = task => {
  if (task.completedAt) {
    return t('CRM.TASKS.COMPLETED_AT', { time: stamp(task.completedAt) });
  }
  return t('CRM.TASKS.DUE', { time: stamp(task.dueAt) });
};

const dealRoute = task =>
  accountScopedRoute('crm_deal_detail_index', { dealId: task.dealId });
</script>

<template>
  <ul class="flex flex-col m-0 list-none divide-y divide-n-weak">
    <li
      v-for="task in tasks"
      :key="task.id"
      class="flex items-start gap-3 py-3"
      data-test="crm-task"
    >
      <Button
        :icon="task.completedAt ? 'i-lucide-circle-check' : 'i-lucide-circle'"
        variant="ghost"
        :color="task.completedAt ? 'teal' : 'slate'"
        size="sm"
        :aria-label="
          task.completedAt ? t('CRM.TASKS.REOPEN') : t('CRM.TASKS.MARK_DONE')
        "
        data-test="crm-task-toggle"
        @click="emit('toggle', task)"
      />
      <div class="flex flex-col flex-1 min-w-0 gap-0.5">
        <span
          class="text-sm font-medium truncate text-n-slate-12"
          :class="{ 'line-through text-n-slate-10': task.completedAt }"
        >
          {{ task.title }}
        </span>
        <p
          v-if="task.description"
          class="mb-0 text-sm text-n-slate-11 line-clamp-2"
        >
          {{ task.description }}
        </p>
        <div
          class="flex flex-wrap items-center text-xs gap-x-3 gap-y-1 text-n-slate-11"
        >
          <span
            :class="{ 'text-n-ruby-11 font-medium': task.overdue }"
            data-test="crm-task-due"
          >
            {{ task.overdue ? `${t('CRM.TASKS.OVERDUE')} · ` : ''
            }}{{ dueLabel(task) }}
          </span>
          <router-link
            v-if="showDeal && task.deal"
            :to="dealRoute(task)"
            class="truncate text-n-blue-11 hover:underline"
          >
            {{ task.deal.name }}
          </router-link>
          <span v-if="task.contact" class="truncate">
            {{ task.contact.name }}
          </span>
          <span v-if="task.assignee" class="truncate">
            {{ task.assignee.name }}
          </span>
        </div>
      </div>
      <div class="flex items-center gap-1">
        <Button
          icon="i-lucide-pencil"
          variant="ghost"
          color="slate"
          size="xs"
          :aria-label="t('CRM.TASKS.EDIT')"
          @click="emit('edit', task)"
        />
        <ConfirmButton
          variant="ghost"
          color="slate"
          confirm-color="ruby"
          size="xs"
          icon="i-lucide-trash-2"
          :aria-label="t('CRM.TASKS.DELETE')"
          @click="emit('delete', task)"
        />
      </div>
    </li>
  </ul>
</template>
