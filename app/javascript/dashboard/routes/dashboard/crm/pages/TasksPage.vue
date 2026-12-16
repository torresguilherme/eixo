<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useCrmTasksStore } from 'dashboard/stores/crm/tasks';
import Button from 'dashboard/components-next/button/Button.vue';
import TabBar from 'dashboard/components-next/tabbar/TabBar.vue';
import CrmPageLayout from '../components/CrmPageLayout.vue';
import TaskList from '../components/tasks/TaskList.vue';
import TaskFormDialog from '../components/tasks/TaskFormDialog.vue';

const TAB_FILTERS = {
  overdue: { status: 'open', due: 'overdue' },
  today: { status: 'open', due: 'today' },
  upcoming: { status: 'open', due: 'upcoming' },
  completed: { status: 'completed' },
};

const { t } = useI18n();
const store = useCrmTasksStore();

const formRef = ref(null);
const activeTab = ref('overdue');
const onlyMine = ref(true);

const tasks = computed(() => store.getTasks);
const isLoading = computed(() => store.getUIFlags.fetchingList);
const isSaving = computed(() => store.getUIFlags.savingItem);

const tabs = computed(() => [
  { key: 'overdue', label: t('CRM.TASKS.TABS.OVERDUE') },
  { key: 'today', label: t('CRM.TASKS.TABS.TODAY') },
  { key: 'upcoming', label: t('CRM.TASKS.TABS.UPCOMING') },
  { key: 'completed', label: t('CRM.TASKS.TABS.COMPLETED') },
]);
const activeTabIndex = computed(() =>
  Object.keys(TAB_FILTERS).indexOf(activeTab.value)
);

const load = async () => {
  try {
    await store.get({
      ...TAB_FILTERS[activeTab.value],
      ...(onlyMine.value ? { mine: true } : {}),
    });
  } catch (error) {
    useAlert(error.message || t('CRM.TASKS.SAVE_ERROR'));
  }
};

const handleSubmit = async payload => {
  try {
    await store.save(payload);
    useAlert(t('CRM.TASKS.SAVED'));
    formRef.value?.close();
    await load();
  } catch (error) {
    useAlert(error.message || t('CRM.TASKS.SAVE_ERROR'));
  }
};

const handleToggle = async task => {
  try {
    await store.setCompleted(task.id, !task.completedAt);
    await load();
  } catch (error) {
    useAlert(error.message || t('CRM.TASKS.SAVE_ERROR'));
  }
};

const handleDelete = async task => {
  try {
    await store.delete(task.id);
    useAlert(t('CRM.TASKS.DELETED'));
  } catch (error) {
    useAlert(error.message || t('CRM.TASKS.SAVE_ERROR'));
  }
};

watch([activeTab, onlyMine], load);
onMounted(load);
</script>

<template>
  <CrmPageLayout
    icon="i-lucide-list-checks"
    :title="t('CRM.TASKS.TITLE')"
    :subtitle="t('CRM.TASKS.SUBTITLE')"
  >
    <template #actions>
      <div class="flex items-center gap-1 p-0.5 rounded-lg bg-n-alpha-2">
        <Button
          size="sm"
          :variant="onlyMine ? 'solid' : 'ghost'"
          :color="onlyMine ? 'blue' : 'slate'"
          :label="t('CRM.TASKS.MINE')"
          @click="onlyMine = true"
        />
        <Button
          size="sm"
          :variant="onlyMine ? 'ghost' : 'solid'"
          :color="onlyMine ? 'slate' : 'blue'"
          :label="t('CRM.TASKS.ALL')"
          @click="onlyMine = false"
        />
      </div>
      <Button
        size="sm"
        icon="i-lucide-plus"
        :label="t('CRM.TASKS.ADD')"
        @click="formRef?.open()"
      />
    </template>

    <div class="flex flex-col w-full max-w-4xl gap-4 px-6 py-4 mx-auto">
      <TabBar
        :tabs="tabs"
        :initial-active-tab="activeTabIndex"
        @tab-changed="tab => (activeTab = tab.key)"
      />

      <TaskList
        v-if="tasks.length"
        :tasks="tasks"
        @toggle="handleToggle"
        @edit="task => formRef?.open({ task })"
        @delete="handleDelete"
      />
      <div
        v-else-if="!isLoading"
        class="flex flex-col items-center gap-1 py-16 text-center"
      >
        <p class="mb-0 text-sm font-medium text-n-slate-12">
          {{ t('CRM.TASKS.EMPTY') }}
        </p>
        <p class="mb-0 text-sm text-n-slate-11">
          {{ t('CRM.TASKS.EMPTY_SUBTITLE') }}
        </p>
      </div>
    </div>

    <TaskFormDialog
      ref="formRef"
      :is-submitting="isSaving"
      @submit="handleSubmit"
    />
  </CrmPageLayout>
</template>
