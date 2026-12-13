<script setup>
import { useI18n } from 'vue-i18n';
import { normalizeDealDate } from 'dashboard/helper/crm/dealFormatters';
import { toBrowserLocale } from '../useHomeSummary';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import HomeCard from './HomeCard.vue';
import HomeEmptyState from './HomeEmptyState.vue';

defineProps({
  tasks: { type: Array, default: () => [] },
  accountId: { type: [Number, String], required: true },
});

const { t, locale } = useI18n();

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
    :title="t('HOME.TASKS.TITLE')"
    icon="i-lucide-list-checks"
    :action-label="tasks.length ? t('HOME.TASKS.SEE_ALL') : ''"
    :action-to="{ name: 'crm_tasks_index', params: { accountId } }"
  >
    <ul v-if="tasks.length" class="list-none flex flex-col gap-1 -mx-2">
      <li v-for="task in tasks" :key="task.id">
        <router-link
          :to="{ name: 'crm_tasks_index', params: { accountId } }"
          class="flex items-start gap-3 px-2 py-2 rounded-xl hover:bg-n-alpha-1"
        >
          <Icon
            :icon="task.overdue ? 'i-lucide-alarm-clock' : 'i-lucide-circle'"
            class="mt-0.5 size-4 shrink-0"
            :class="task.overdue ? 'text-n-ruby-11' : 'text-n-slate-10'"
          />
          <span class="flex flex-col min-w-0">
            <span class="text-sm truncate text-n-slate-12">{{
              task.title
            }}</span>
            <span
              class="text-xs truncate"
              :class="task.overdue ? 'text-n-ruby-11' : 'text-n-slate-11'"
            >
              {{ dueLabel(task) }}
              <template v-if="task.contact?.name || task.deal?.name">
                · {{ task.contact?.name || task.deal?.name }}
              </template>
            </span>
          </span>
        </router-link>
      </li>
    </ul>
    <HomeEmptyState
      v-else
      icon="i-lucide-calendar-check"
      :title="t('HOME.TASKS.EMPTY_TITLE')"
      :description="t('HOME.TASKS.EMPTY_DESCRIPTION')"
      :action-label="t('HOME.TASKS.CREATE')"
      :action-to="{ name: 'crm_tasks_index', params: { accountId } }"
    />
  </HomeCard>
</template>
