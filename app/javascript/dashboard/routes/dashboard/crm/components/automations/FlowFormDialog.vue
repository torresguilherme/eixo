<script setup>
import { reactive, ref, watch, computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import useAutomationValues from 'dashboard/composables/useAutomationValues';
import { useCrmPipelinesStore } from 'dashboard/stores/crm/pipelines';
import { AUTOMATION_ACTION_TYPES } from 'dashboard/routes/dashboard/settings/automation/constants';
import FlowStepsEditor from './FlowStepsEditor.vue';
import FlowCanvas from './FlowCanvas.vue';
import FlowActiveHoursEditor from './FlowActiveHoursEditor.vue';
import FlowInboxSelector from './FlowInboxSelector.vue';
import {
  nextStepKey,
  normalizeActiveHours,
  defaultAddStepOptions,
} from 'dashboard/helper/crm/automationFlowPayload';

// Create/edit a Salesbot flow: a trigger event plus an ordered list of steps. Deal events
// and their actions are the focus; conversation events reuse the same step vocabulary.
defineProps({
  isSubmitting: { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);
const { t } = useI18n();

// Stage options for the move-stage action come from the CRM pipelines already loaded by
// the page; the composable reads them reactively.
const pipelinesStore = useCrmPipelinesStore();
const stages = computed(
  () =>
    pipelinesStore.getPipelines.flatMap(pipeline =>
      (pipeline.pipelineStages || []).map(stage => ({
        id: stage.id,
        name: `${pipeline.name} · ${stage.name}`,
      }))
    ) || []
);
const { getActionDropdownValues, getConditionDropdownValues } =
  useAutomationValues({ stages });

const dialogRef = ref(null);
const flow = ref(null);
const showErrors = ref(false);
// The builder has two views of the same steps: the canvas graph and a compact list. The
// graph is the default so a new flow opens as a visual workflow, the way Salesbot is meant
// to be read; the list stays one click away for quick text edits.
const viewMode = ref('graph');

const form = reactive({
  name: '',
  description: '',
  eventName: 'deal_created',
  active: true,
  activeHours: normalizeActiveHours(),
  inboxIds: [],
  steps: [],
});

// The conversational triggers sit alongside the deal ones; a flow may start when a
// conversation is created or resolved, or on the contact's first message of the day.
const eventOptions = computed(() => [
  { value: 'deal_created', label: t('CRM.AUTOMATIONS.EVENTS.DEAL_CREATED') },
  {
    value: 'deal_stage_changed',
    label: t('CRM.AUTOMATIONS.EVENTS.DEAL_STAGE_CHANGED'),
  },
  { value: 'deal_closed', label: t('CRM.AUTOMATIONS.EVENTS.DEAL_CLOSED') },
  {
    value: 'conversation_created',
    label: t('CRM.AUTOMATIONS.EVENTS.CONVERSATION_CREATED'),
  },
  {
    value: 'conversation_resolved',
    label: t('CRM.AUTOMATIONS.EVENTS.CONVERSATION_RESOLVED'),
  },
  {
    value: 'first_message_of_day',
    label: t('CRM.AUTOMATIONS.EVENTS.FIRST_MESSAGE_OF_DAY'),
  },
]);

// Action definitions are translated once; the action input consumes them per step.
const actionTypes = computed(() =>
  AUTOMATION_ACTION_TYPES.map(action => ({
    ...action,
    label: t(`AUTOMATION.ACTIONS.${action.label}`),
  }))
);

// The trigger's human label, shown as the trigger card at the top of the graph.
const currentEventLabel = computed(
  () =>
    eventOptions.value.find(option => option.value === form.eventName)?.label ||
    ''
);

const nameError = computed(() =>
  showErrors.value && !form.name.trim() ? t('CRM.COMMON.REQUIRED') : ''
);

const stepsError = computed(() =>
  showErrors.value && form.steps.length === 0
    ? t('CRM.AUTOMATIONS.FORM.NO_STEPS')
    : ''
);

watch(
  () => flow.value,
  value => {
    form.name = value?.name || '';
    form.description = value?.description || '';
    form.eventName = value?.eventName || 'deal_created';
    form.active = value?.active !== false;
    form.activeHours = normalizeActiveHours(value?.activeHours);
    form.inboxIds = [...(value?.inboxIds || [])];
    form.steps = (value?.steps || []).map(step => ({
      stepKey: step.stepKey || nextStepKey(),
      kind: step.kind,
      label: step.label || '',
      positionX: step.positionX ?? null,
      positionY: step.positionY ?? null,
      payload: { ...step.payload },
    }));
    showErrors.value = false;
  }
);

const open = flowToEdit => {
  flow.value = flowToEdit || null;
  // Always open on the graph; a previous session's list view should not leak into the next
  // edit, and a new flow should start as the visual workflow it is.
  viewMode.value = 'graph';
  dialogRef.value?.open();
};

const close = () => dialogRef.value?.close();

const handleConfirm = () => {
  showErrors.value = true;
  if (!form.name.trim() || form.steps.length === 0) return;

  emit('submit', {
    id: flow.value?.id,
    name: form.name.trim(),
    description: form.description,
    eventName: form.eventName,
    active: form.active,
    activeHours: form.activeHours,
    inboxIds: form.inboxIds,
    steps: form.steps,
  });
};

defineExpose({ open, close });

// The graph editor needs real room, so it takes over a near-fullscreen dialog and lays the
// settings beside a large canvas. The list stays in the compact dialog it always used.
const dialogWidth = computed(() =>
  viewMode.value === 'graph' ? 'full' : '2xl'
);
</script>

<template>
  <Dialog
    ref="dialogRef"
    :width="dialogWidth"
    :title="
      flow?.id
        ? t('CRM.AUTOMATIONS.FORM.EDIT_TITLE')
        : t('CRM.AUTOMATIONS.FORM.CREATE_TITLE')
    "
    :confirm-button-label="t('CRM.AUTOMATIONS.FORM.SUBMIT')"
    :is-loading="isSubmitting"
    show-close-button
    @confirm="handleConfirm"
  >
    <!-- Graph mode: settings in a narrow scrolling column, the canvas filling the rest. -->
    <div
      v-if="viewMode === 'graph'"
      class="flex flex-col min-h-0 gap-5 grow lg:flex-row"
    >
      <div class="flex flex-col gap-5 overflow-y-auto lg:w-80 shrink-0 lg:pe-4">
        <Input
          v-model="form.name"
          :label="t('CRM.AUTOMATIONS.FORM.NAME')"
          :placeholder="t('CRM.AUTOMATIONS.FORM.NAME_PLACEHOLDER')"
          :message="nameError"
          :message-type="nameError ? 'error' : 'info'"
        />

        <TextArea
          v-model="form.description"
          :label="t('CRM.AUTOMATIONS.FORM.DESCRIPTION')"
          :placeholder="t('CRM.AUTOMATIONS.FORM.DESCRIPTION_PLACEHOLDER')"
        />

        <div class="flex flex-col gap-1">
          <label class="text-sm font-medium text-n-slate-12">
            {{ t('CRM.AUTOMATIONS.FORM.EVENT') }}
          </label>
          <Select v-model="form.eventName" :options="eventOptions" />
          <p class="mb-0 text-xs text-n-slate-11">
            {{ t('CRM.AUTOMATIONS.FORM.EVENT_HINT') }}
          </p>
        </div>

        <FlowActiveHoursEditor v-model="form.activeHours" />

        <FlowInboxSelector v-model="form.inboxIds" />

        <div class="flex items-center gap-2">
          <Button
            :label="
              form.active
                ? t('CRM.AUTOMATIONS.FORM.ACTIVE')
                : t('CRM.AUTOMATIONS.FORM.INACTIVE')
            "
            :icon="
              form.active ? 'i-lucide-toggle-right' : 'i-lucide-toggle-left'
            "
            :color="form.active ? 'teal' : 'slate'"
            faded
            sm
            @click="form.active = !form.active"
          />
        </div>
      </div>

      <div class="flex flex-col min-h-0 gap-2 grow">
        <div class="flex items-center justify-between gap-2">
          <label class="text-sm font-medium text-n-slate-12">
            {{ t('CRM.AUTOMATIONS.FORM.STEPS') }}
          </label>
          <div class="flex items-center gap-1">
            <Button
              type="button"
              :label="t('CRM.AUTOMATIONS.CANVAS.VIEW_LIST')"
              :color="viewMode === 'list' ? 'blue' : 'slate'"
              faded
              xs
              @click="viewMode = 'list'"
            />
            <Button
              type="button"
              :label="t('CRM.AUTOMATIONS.CANVAS.VIEW_GRAPH')"
              :color="viewMode === 'graph' ? 'blue' : 'slate'"
              faded
              xs
              @click="viewMode = 'graph'"
            />
          </div>
        </div>
        <p class="mb-0 text-xs text-n-slate-11">
          {{ t('CRM.AUTOMATIONS.CANVAS.HINT') }}
        </p>

        <FlowCanvas
          v-model="form.steps"
          class="grow"
          :action-types="actionTypes"
          :action-dropdown-values="getActionDropdownValues"
          :get-condition-dropdown-values="getConditionDropdownValues"
          :add-options="defaultAddStepOptions"
          :trigger-label="currentEventLabel"
        />
        <p v-if="stepsError" class="mb-0 text-xs text-n-ruby-11">
          {{ stepsError }}
        </p>
      </div>
    </div>

    <!-- List mode: the original single-column builder. -->
    <div v-else class="flex flex-col gap-5">
      <Input
        v-model="form.name"
        :label="t('CRM.AUTOMATIONS.FORM.NAME')"
        :placeholder="t('CRM.AUTOMATIONS.FORM.NAME_PLACEHOLDER')"
        :message="nameError"
        :message-type="nameError ? 'error' : 'info'"
      />

      <TextArea
        v-model="form.description"
        :label="t('CRM.AUTOMATIONS.FORM.DESCRIPTION')"
        :placeholder="t('CRM.AUTOMATIONS.FORM.DESCRIPTION_PLACEHOLDER')"
      />

      <div class="flex flex-col gap-1">
        <label class="text-sm font-medium text-n-slate-12">
          {{ t('CRM.AUTOMATIONS.FORM.EVENT') }}
        </label>
        <Select v-model="form.eventName" :options="eventOptions" />
        <p class="mb-0 text-xs text-n-slate-11">
          {{ t('CRM.AUTOMATIONS.FORM.EVENT_HINT') }}
        </p>
      </div>

      <FlowActiveHoursEditor v-model="form.activeHours" />

      <FlowInboxSelector v-model="form.inboxIds" />

      <div class="flex flex-col gap-2">
        <div class="flex items-center justify-between gap-2">
          <label class="text-sm font-medium text-n-slate-12">
            {{ t('CRM.AUTOMATIONS.FORM.STEPS') }}
          </label>
          <div class="flex items-center gap-1">
            <Button
              type="button"
              :label="t('CRM.AUTOMATIONS.CANVAS.VIEW_LIST')"
              :color="viewMode === 'list' ? 'blue' : 'slate'"
              faded
              xs
              @click="viewMode = 'list'"
            />
            <Button
              type="button"
              :label="t('CRM.AUTOMATIONS.CANVAS.VIEW_GRAPH')"
              :color="viewMode === 'graph' ? 'blue' : 'slate'"
              faded
              xs
              @click="viewMode = 'graph'"
            />
          </div>
        </div>
        <p class="mb-0 text-xs text-n-slate-11">
          {{ t('CRM.AUTOMATIONS.FORM.STEPS_HINT') }}
        </p>

        <FlowStepsEditor
          v-model="form.steps"
          :action-types="actionTypes"
          :action-dropdown-values="getActionDropdownValues"
          :get-condition-dropdown-values="getConditionDropdownValues"
        />
        <p v-if="stepsError" class="mb-0 text-xs text-n-ruby-11">
          {{ stepsError }}
        </p>
      </div>

      <div class="flex items-center gap-2">
        <Button
          :label="
            form.active
              ? t('CRM.AUTOMATIONS.FORM.ACTIVE')
              : t('CRM.AUTOMATIONS.FORM.INACTIVE')
          "
          :icon="form.active ? 'i-lucide-toggle-right' : 'i-lucide-toggle-left'"
          :color="form.active ? 'teal' : 'slate'"
          faded
          sm
          @click="form.active = !form.active"
        />
      </div>
    </div>
  </Dialog>
</template>
