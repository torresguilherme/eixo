<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { normalizeDealDate } from 'dashboard/helper/crm/dealFormatters';
import { fromLocalInput, toLocalInput } from 'dashboard/helper/crm/taskDates';
import { useCrmTasksStore } from 'dashboard/stores/crm/tasks';
import { useAlert } from 'dashboard/composables';
import { toBrowserLocale } from '../useHomeSummary';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import HomeCard from './HomeCard.vue';
import HomeEmptyState from './HomeEmptyState.vue';

const props = defineProps({
  tasks: { type: Array, default: () => [] },
  accountId: { type: [Number, String], required: true },
  unattendedCount: { type: Number, default: 0 },
  loadFailed: { type: Boolean, default: false },
});

const emit = defineEmits(['changed', 'retry']);
const { t, locale } = useI18n();
const store = useCrmTasksStore();
const editingId = ref(null);
const savingId = ref(null);
const dueAt = ref('');

const taskRoute = task => {
  const { accountId } = props;
  if (task.dealId) {
    return {
      name: 'crm_deal_detail_index',
      params: { accountId, dealId: task.dealId },
      query: { tab: 'tasks' },
    };
  }
  if (task.conversation?.displayId) {
    return {
      name: 'inbox_conversation',
      params: { accountId, conversation_id: task.conversation.displayId },
    };
  }
  return { name: 'crm_tasks_index', params: { accountId } };
};

const edit = task => {
  editingId.value = task.id;
  dueAt.value = toLocalInput(task.dueAt);
};

const save = async (task, changes) => {
  if (savingId.value) return;
  const currentAccount = props.accountId;
  savingId.value = task.id;
  try {
    await store.save({ id: task.id, ...changes });
    if (currentAccount === props.accountId) {
      editingId.value = null;
      emit('changed', task.id);
      useAlert(t('CRM.TASKS.SAVED'));
    }
  } catch (error) {
    useAlert(error.message || t('CRM.TASKS.SAVE_ERROR'));
  } finally {
    savingId.value = null;
  }
};

const dueLabel = task => {
  const due = normalizeDealDate(task.dueAt);
  if (!due) return '';
  const today = new Date();
  const sameDay = due.toDateString() === today.toDateString();
  const time = due.toLocaleTimeString(toBrowserLocale(locale.value), {
    hour: '2-digit',
    minute: '2-digit',
  });
  if (task.overdue)
    return t('HOME.TASKS.OVERDUE_SINCE', {
      date: due.toLocaleDateString(toBrowserLocale(locale.value)),
    });
  if (sameDay) return t('HOME.TASKS.TODAY_AT', { time });
  return due.toLocaleDateString(toBrowserLocale(locale.value), {
    weekday: 'short',
    day: '2-digit',
    month: 'short',
  });
};
</script>

<template>
  <HomeCard
    :title="t('HOME.TASKS.QUEUE_TITLE')"
    icon="i-lucide-list-checks"
    :action-label="t('HOME.TASKS.SEE_ALL')"
    :action-to="{ name: 'crm_tasks_index', params: { accountId } }"
  >
    <div v-if="loadFailed" class="flex flex-wrap items-center gap-2">
      <p class="mb-0 text-sm text-n-ruby-11" role="alert">
        {{ t('HOME.TASKS.LOAD_ERROR') }}
      </p>
      <Button
        size="sm"
        variant="ghost"
        :label="t('CRM.DEAL_DETAIL.COMMERCIAL.RETRY')"
        @click="emit('retry')"
      />
    </div>
    <ul
      v-if="tasks.length || unattendedCount"
      class="flex flex-col p-0 m-0 list-none divide-y divide-n-weak"
    >
      <li
        v-if="unattendedCount"
        class="flex flex-wrap items-center justify-between gap-2 py-2"
      >
        <div class="flex items-center gap-2 min-w-0">
          <Icon
            icon="i-lucide-message-circle-warning"
            class="size-4 shrink-0 text-n-amber-11"
          />
          <span class="text-sm text-n-slate-12">{{
            t(
              'HOME.INSIGHTS.UNATTENDED',
              { count: unattendedCount },
              unattendedCount
            )
          }}</span>
        </div>
        <router-link
          :to="{ name: 'conversation_unattended', params: { accountId } }"
          class="inline-flex items-center min-h-8 px-2 text-sm font-medium text-n-blue-11 hover:underline"
        >
          {{ t('HOME.ACTIONS.CONVERSATIONS') }}
        </router-link>
      </li>
      <li v-for="task in tasks" :key="task.id" class="flex flex-col py-2">
        <div class="flex flex-wrap items-center gap-2 sm:gap-3">
          <router-link
            :to="taskRoute(task)"
            class="flex flex-1 items-start min-w-0 gap-2 py-1 hover:underline"
          >
            <Icon
              :icon="task.overdue ? 'i-lucide-alarm-clock' : 'i-lucide-circle'"
              class="mt-0.5 size-4 shrink-0"
              :class="task.overdue ? 'text-n-ruby-11' : 'text-n-slate-10'"
            />
            <span class="flex flex-col min-w-0">
              <span class="text-sm font-medium break-words text-n-slate-12">{{
                task.title
              }}</span>
              <span
                class="text-xs"
                :class="task.overdue ? 'text-n-ruby-11' : 'text-n-slate-11'"
                >{{ dueLabel(task) }}</span
              >
              <span
                v-if="task.deal?.name || task.contact?.name"
                class="text-xs truncate text-n-slate-11"
                >{{ task.deal?.name || task.contact?.name }}</span
              >
            </span>
          </router-link>
          <div class="flex items-center gap-1 shrink-0">
            <Button
              size="sm"
              variant="ghost"
              color="slate"
              icon="i-lucide-calendar-clock"
              :aria-label="t('HOME.TASKS.RESCHEDULE_FOR', { task: task.title })"
              :title="t('HOME.TASKS.RESCHEDULE')"
              :disabled="!!savingId"
              @click="edit(task)"
            />
            <Button
              size="sm"
              variant="faded"
              color="teal"
              icon="i-lucide-check"
              :aria-label="t('HOME.TASKS.COMPLETE_FOR', { task: task.title })"
              :title="t('CRM.TASKS.MARK_DONE')"
              :is-loading="savingId === task.id"
              :disabled="!!savingId"
              @click="save(task, { completed: true })"
            />
          </div>
        </div>
        <form
          v-if="editingId === task.id"
          class="flex flex-wrap items-end gap-2 py-2 ps-6"
          @submit.prevent="save(task, { dueAt: fromLocalInput(dueAt) })"
        >
          <Input
            v-model="dueAt"
            type="datetime-local"
            required
            :label="t('CRM.TASKS.FORM.DUE_AT')"
          />
          <Button
            type="submit"
            size="sm"
            :label="t('HOME.TASKS.RESCHEDULE')"
            :is-loading="savingId === task.id"
            :disabled="!dueAt || !!savingId"
          />
          <Button
            type="button"
            size="sm"
            variant="ghost"
            color="slate"
            :label="t('CRM.TASKS.FORM.CANCEL')"
            @click="editingId = null"
          />
        </form>
      </li>
    </ul>
    <HomeEmptyState
      v-else-if="!loadFailed"
      icon="i-lucide-calendar-check"
      :title="t('HOME.TASKS.QUEUE_EMPTY')"
      :action-label="t('HOME.TASKS.CREATE')"
      :action-to="{ name: 'crm_tasks_index', params: { accountId } }"
    />
  </HomeCard>
</template>
