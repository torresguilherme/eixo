<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useStore } from 'dashboard/composables/store';
import { useCrmAutomationFlowsStore } from 'dashboard/stores/crm/automationFlows';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import Label from 'dashboard/components-next/label/Label.vue';

import CrmPageLayout from '../components/CrmPageLayout.vue';
import FlowFormDialog from '../components/automations/FlowFormDialog.vue';

const { t } = useI18n();
const store = useStore();
const flowsStore = useCrmAutomationFlowsStore();
// The flow dialog offers the move-stage action, whose options come from the pipelines.
const pipelinesStore = useCrmPipelinesStore();

const dialogRef = ref(null);

const flows = computed(() => flowsStore.getFlows);
const uiFlags = computed(() => flowsStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !flows.value.length
);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const eventLabel = eventName => {
  switch (eventName) {
    case 'deal_created':
      return t('CRM.AUTOMATIONS.EVENTS.DEAL_CREATED');
    case 'deal_stage_changed':
      return t('CRM.AUTOMATIONS.EVENTS.DEAL_STAGE_CHANGED');
    case 'deal_closed':
      return t('CRM.AUTOMATIONS.EVENTS.DEAL_CLOSED');
    case 'conversation_created':
      return t('CRM.AUTOMATIONS.EVENTS.CONVERSATION_CREATED');
    case 'conversation_resolved':
      return t('CRM.AUTOMATIONS.EVENTS.CONVERSATION_RESOLVED');
    case 'first_message_of_day':
      return t('CRM.AUTOMATIONS.EVENTS.FIRST_MESSAGE_OF_DAY');
    default:
      return '';
  }
};

const initialize = async () => {
  try {
    await Promise.all([
      flowsStore.get(),
      pipelinesStore.get().catch(() => {}),
      // The channel binding selector lists the account inboxes.
      store.dispatch('inboxes/get').catch(() => {}),
    ]);
  } catch (error) {
    useAlert(error.message || t('CRM.AUTOMATIONS.LOAD_ERROR'));
  }
};

const openCreate = () => dialogRef.value?.open();

const openEdit = flow => dialogRef.value?.open(flow);

const handleSubmit = async payload => {
  try {
    if (payload.id) {
      await flowsStore.update(payload.id, payload);
      useAlert(t('CRM.AUTOMATIONS.UPDATED'));
    } else {
      await flowsStore.create(payload);
      useAlert(t('CRM.AUTOMATIONS.CREATED'));
    }
    dialogRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('CRM.AUTOMATIONS.SAVE_ERROR'));
  }
};

const handleToggle = async flow => {
  try {
    await flowsStore.toggle(flow);
  } catch (error) {
    useAlert(error.message || t('CRM.AUTOMATIONS.SAVE_ERROR'));
  }
};

const handleDelete = async flow => {
  try {
    await flowsStore.delete(flow.id);
    useAlert(t('CRM.AUTOMATIONS.DELETED'));
  } catch (error) {
    useAlert(error.message || t('CRM.AUTOMATIONS.DELETE_ERROR'));
  }
};

onMounted(initialize);
</script>

<template>
  <CrmPageLayout
    :title="t('CRM.AUTOMATIONS.TITLE')"
    :subtitle="t('CRM.AUTOMATIONS.SUBTITLE')"
  >
    <template #actions>
      <Button
        color="blue"
        icon="i-lucide-plus"
        :label="t('CRM.AUTOMATIONS.NEW_FLOW')"
        @click="openCreate"
      />
    </template>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <EmptyStateLayout
      v-else-if="!flows.length"
      :title="t('CRM.AUTOMATIONS.EMPTY')"
      :subtitle="t('CRM.AUTOMATIONS.EMPTY_SUBTITLE')"
      :show-backdrop="false"
    >
      <template #actions>
        <Button
          color="blue"
          :label="t('CRM.AUTOMATIONS.NEW_FLOW')"
          @click="openCreate"
        />
      </template>
    </EmptyStateLayout>

    <div v-else class="flex flex-col gap-3 p-6">
      <article
        v-for="flow in flows"
        :key="flow.id"
        class="flex items-start gap-4 p-4 border rounded-xl border-n-weak"
      >
        <div class="flex-1 min-w-0">
          <div class="flex items-center gap-2">
            <h2 class="mb-0 text-base font-medium truncate text-n-slate-12">
              {{ flow.name }}
            </h2>
            <Label
              :label="eventLabel(flow.eventName)"
              :color="flow.active ? 'teal' : 'slate'"
              compact
            />
          </div>
          <p v-if="flow.description" class="mt-1 mb-0 text-sm text-n-slate-11">
            {{ flow.description }}
          </p>
          <p class="mt-1 mb-0 text-xs text-n-slate-10">
            {{ t('CRM.AUTOMATIONS.STEP_COUNT', { count: flow.steps.length }) }}
          </p>
        </div>

        <div class="flex items-center gap-1">
          <Button
            :icon="
              flow.active ? 'i-lucide-toggle-right' : 'i-lucide-toggle-left'
            "
            :color="flow.active ? 'teal' : 'slate'"
            variant="ghost"
            size="xs"
            :aria-label="
              flow.active
                ? t('CRM.AUTOMATIONS.DEACTIVATE')
                : t('CRM.AUTOMATIONS.ACTIVATE')
            "
            @click="handleToggle(flow)"
          />
          <Button
            icon="i-lucide-pencil"
            color="slate"
            variant="ghost"
            size="xs"
            :aria-label="t('CRM.COMMON.EDIT')"
            @click="openEdit(flow)"
          />
          <ConfirmButton
            variant="ghost"
            color="slate"
            confirm-color="ruby"
            size="xs"
            icon="i-lucide-trash-2"
            :aria-label="t('CRM.COMMON.DELETE')"
            @click="handleDelete(flow)"
          />
        </div>
      </article>
    </div>

    <FlowFormDialog
      ref="dialogRef"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </CrmPageLayout>
</template>
