<script setup>
import { flowEventLabel } from 'dashboard/helper/crm/flowEvents';
import { computed, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useCrmAutomationFlowsStore } from 'dashboard/stores/crm/automationFlows';
import { useRoute, useRouter } from 'vue-router';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';

import ModulePageLayout from 'dashboard/components-next/page/ModulePageLayout.vue';

const { t } = useI18n();
const route = useRoute();
const router = useRouter();
const flowsStore = useCrmAutomationFlowsStore();

const flows = computed(() => flowsStore.getFlows);
const uiFlags = computed(() => flowsStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !flows.value.length
);
const eventLabel = eventName => flowEventLabel(t, eventName);

const initialize = async () => {
  try {
    await flowsStore.get();
  } catch (error) {
    useAlert(error.message || t('CRM.AUTOMATIONS.LOAD_ERROR'));
  }
};

// The editor has its own page, so the drawing gets the whole screen.
const openCreate = () =>
  router.push({
    name: 'crm_automations_new',
    params: { accountId: route.params.accountId },
  });

const openEdit = flow =>
  router.push({
    name: 'crm_automations_edit',
    params: { accountId: route.params.accountId, flowId: flow.id },
  });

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
  <ModulePageLayout
    :title="t('CRM.AUTOMATIONS.TITLE')"
    :subtitle="t('CRM.AUTOMATIONS.SUBTITLE')"
  >
    <template #actions>
      <Button
        size="sm"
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

    <div v-else class="flex flex-col gap-3 p-4 sm:p-6">
      <article
        v-for="flow in flows"
        :key="flow.id"
        class="flex items-start gap-4 p-4 border rounded-lg border-n-weak"
      >
        <div class="flex-1 min-w-0">
          <h2 class="mb-0 text-base font-medium break-words text-n-slate-12">
            {{ flow.name }}
          </h2>
          <p v-if="flow.description" class="mt-1 mb-0 text-sm text-n-slate-11">
            {{ flow.description }}
          </p>
          <div
            class="flex flex-wrap items-center gap-x-2 mt-1 text-xs text-n-slate-11"
          >
            <span>{{ eventLabel(flow.eventName) }}</span>
            <span class="w-px h-3 bg-n-strong" />
            <span>
              {{
                t('CRM.AUTOMATIONS.STEP_COUNT', { count: flow.steps.length })
              }}
            </span>
          </div>
        </div>

        <div class="flex items-center gap-1">
          <span class="text-xs text-n-slate-11">
            {{
              flow.active
                ? t('CRM.AUTOMATIONS.FORM.ACTIVE')
                : t('CRM.AUTOMATIONS.FORM.INACTIVE')
            }}
          </span>
          <Switch
            class="mx-1"
            :model-value="flow.active"
            :aria-label="
              flow.active
                ? t('CRM.AUTOMATIONS.DEACTIVATE')
                : t('CRM.AUTOMATIONS.ACTIVATE')
            "
            @update:model-value="handleToggle(flow)"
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
  </ModulePageLayout>
</template>
